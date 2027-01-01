import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.pdf.PdfRenderer
import android.os.ParcelFileDescriptor
import com.tom_roush.pdfbox.android.PDFBoxResourceLoader
import com.tom_roush.pdfbox.cos.COSDictionary
import com.tom_roush.pdfbox.cos.COSName
import com.tom_roush.pdfbox.cos.COSStream
import com.tom_roush.pdfbox.io.MemoryUsageSetting
import com.tom_roush.pdfbox.pdmodel.PDDocument
import com.tom_roush.pdfbox.pdmodel.PDPage
import com.tom_roush.pdfbox.pdmodel.PDPageContentStream
import com.tom_roush.pdfbox.pdmodel.common.PDRectangle
import com.tom_roush.pdfbox.pdmodel.graphics.image.LosslessFactory
import com.tom_roush.pdfbox.pdmodel.PDResources
import com.tom_roush.pdfbox.pdmodel.graphics.form.PDFormXObject
import com.tom_roush.pdfbox.pdmodel.graphics.image.PDImageXObject
import com.tom_roush.pdfbox.pdmodel.interactive.form.PDCheckBox
import com.tom_roush.pdfbox.pdmodel.interactive.form.PDChoice
import com.tom_roush.pdfbox.pdmodel.interactive.form.PDTextField
import com.tom_roush.pdfbox.text.PDFTextStripper
import java.io.File
import java.util.ArrayDeque
import java.util.Collections
import java.util.IdentityHashMap
import java.util.UUID
import kotlin.math.roundToInt

/** Local-only document operations. Inputs are never overwritten. */
class ProfessionalV65(private val context: Context) {
    private fun directory() = File(context.cacheDir, "exports/pro65_"+UUID.randomUUID()).apply { check(mkdirs()) }
    private fun open(path: String, edit: Boolean = false): PDDocument {
        PDFBoxResourceLoader.init(context.applicationContext)
        val f=File(path); require(f.isFile && f.length() in 1L..209715200L) { "PDF: 200 MB sınırı veya dosya okunamadı." }
        val doc=PDDocument.load(f,MemoryUsageSetting.setupTempFileOnly().setTempDir(context.cacheDir))
        try {
            require(!doc.isEncrypted) { "Önce belge kilidini açın." }
            require(doc.numberOfPages in 1..300) { "Bu araç 1–300 sayfa destekler." }
            if(edit) require(doc.signatureDictionaries.isEmpty()) { "Dijital imzalı belge değiştirilemez." }
            return doc
        } catch(e: Exception) { doc.close(); throw e }
    }
    fun fields(path:String): List<Map<String,Any>> = open(path).use { doc ->
        val form=doc.documentCatalog.acroForm ?: return@use emptyList()
        form.fieldTree.mapNotNull { f ->
            val kind=when(f){is PDTextField->"text";is PDCheckBox->"check";is PDChoice->if(f.isMultiSelect) null else "choice";else->null}
            if(kind==null || f.isReadOnly) null else {
                val row=mutableMapOf<String,Any>("name" to f.fullyQualifiedName,"value" to f.valueAsString,
                    "kind" to kind,"options" to (if(f is PDChoice) f.options else if(f is PDCheckBox) listOf("Off",f.onValue) else emptyList<String>()))
                // Overlay native widgets only when the page and rectangle can be
                // located. Native form semantics and save path remain unchanged.
                try{
                    for(widget in f.widgets){
                        val rect=widget.rectangle?:continue
                        val pageIndex=widget.page?.let{doc.pages.indexOf(it)}?.takeIf{it>=0}
                            ?: (0 until doc.numberOfPages).firstOrNull{idx->doc.getPage(idx).annotations.any{it.cosObject==widget.cosObject}}
                            ?:continue
                        val pg=doc.getPage(pageIndex);val crop=pg.cropBox
                        val box=PdfDisplayGeometry.normalizedWidgetV683(crop.lowerLeftX,crop.lowerLeftY,crop.width,crop.height,pg.rotation,rect.lowerLeftX,rect.lowerLeftY,rect.upperRightX,rect.upperRightY)
                        if(box!=null){row.putAll(mapOf("page" to pageIndex,"x" to box[0],"y" to box[1],"w" to box[2],"h" to box[3]));break}
                    }
                }catch(_:Exception){/* Native field remains editable using the list. */}
                row
            }
        }.take(200).toList()
    }
    fun fill(path:String,values:Map<*,*>): String {
        require(values.isNotEmpty())
        val dir=directory(); val out=File(dir,"form-dolduruldu.pdf")
        try {
            open(path,true).use { doc ->
                val form=doc.documentCatalog.acroForm ?: error("Doldurulabilir form bulunamadı.")
                for((key,value) in values){
                    val f=form.getField(key as? String ?: error("Alan adı geçersiz.")) ?: error("Alan bulunamadı.")
                    require(!f.isReadOnly)
                    val v=value as? String ?: error("Alan değeri geçersiz.")
                    require(v.length<=4000)
                    when(f){
                        is PDTextField -> f.value=v
                        is PDCheckBox -> if(v=="Off") f.unCheck() else {require(v==f.onValue);f.check()}
                        is PDChoice -> {require(!f.isMultiSelect && v in f.options);f.setValue(v)}
                        else -> error("Alan türü desteklenmiyor.")
                    }
                }
                doc.save(out)
            }
            return out.absolutePath
        }catch(e:Exception){dir.deleteRecursively();throw e}
    }
    fun text(path:String,index:Int):String=open(path).use { doc ->
        require(index in 0 until doc.numberOfPages)
        PDFTextStripper().apply{setSortByPosition(true);startPage=index+1;endPage=index+1}.getText(doc).trim().take(40000)
    }
    fun receipt(values:Map<*,*>):String{
        val out=File(directory(),"fis-fatura.csv")
        val keys=listOf("seller","date","total","time","tax","currency","number","category","payment","net")
        val data=keys.map{values[it] as? String ?: ""}
        require(data.all{it.length<=250}&&data.any{it.isNotBlank()})
        val header=when(values["language"]){
            "de"->"Händler;Datum;Summe;Uhrzeit;Steuer;Währung;Rechnungsnummer;Kategorie;Zahlungsmethode;Nettobetrag"
            "en"->"Merchant;Date;Total;Time;Tax;Currency;Invoice number;Category;Payment method;Net amount"
            else->"Satıcı;Tarih;Toplam;Saat;Vergi;Para birimi;Fatura numarası;Kategori;Ödeme yöntemi;Net tutar"
        }
        out.writeText("\uFEFF"+header+"\r\n"+data.joinToString(";"){ProRulesV65.csv(it)}+"\r\n",Charsets.UTF_8)
        return out.absolutePath
    }
    fun bookmark(path:String,page:Int?):Int{
        val prefs=context.getSharedPreferences("pro_bookmarks_v65",Context.MODE_PRIVATE)
        val key=java.security.MessageDigest.getInstance("SHA-256").digest((path+":"+File(path).length()+":"+File(path).lastModified()).toByteArray()).joinToString(""){ "%02x".format(it.toInt() and 255) }
        if(page!=null){open(path).use{require(page in 0 until it.numberOfPages)};prefs.edit().putInt(key,page).apply()}
        return prefs.getInt(key,0)
    }
    fun note(path:String,page:Int,text:String):String{
        require(text.isNotBlank()&&text.length<=20000)
        open(path).use{require(page in 0 until it.numberOfPages)}
        val out=File(directory(),"sayfa-${page+1}-not.txt")
        out.writeText("Belge: "+File(path).name+"\nSayfa: "+(page+1)+"\n\n"+text,Charsets.UTF_8)
        return out.absolutePath
    }
    fun rotateBookV696(path:String,quarter:Int):String {
        require(quarter==1||quarter==-1)
        val bmp=android.graphics.BitmapFactory.decodeFile(path)?:error("Kitap görüntüsü açılamadı.")
        val dir=directory()
        try{
            val matrix=android.graphics.Matrix().apply{postRotate(quarter*90f)}
            val rotated=Bitmap.createBitmap(bmp,0,0,bmp.width,bmp.height,matrix,true)
            try{val output=File(dir,"book-oriented.png");output.outputStream().use{check(rotated.compress(Bitmap.CompressFormat.PNG,100,it))};return output.absolutePath}
            finally{if(rotated!==bmp)rotated.recycle()}
        }catch(e:Exception){dir.deleteRecursively();throw e}finally{bmp.recycle()}
    }
    fun bookSidewaysV696(path:String):Boolean {
        val options=android.graphics.BitmapFactory.Options().apply{inJustDecodeBounds=true}
        android.graphics.BitmapFactory.decodeFile(path,options)
        if(options.outWidth<40||options.outHeight<=options.outWidth)return false
        var sample=1
        while(maxOf(options.outWidth,options.outHeight)/sample>720)sample*=2
        val bmp=android.graphics.BitmapFactory.decodeFile(path,android.graphics.BitmapFactory.Options().apply{inSampleSize=sample})?:return false
        try{val pixels=IntArray(bmp.width*bmp.height);bmp.getPixels(pixels,0,bmp.width,0,0,bmp.width,bmp.height);return SmartRulesV669.sidewaysBookV696(pixels,bmp.width,bmp.height)}finally{bmp.recycle()}
    }
    fun bookGutterLineV671(path:String):List<Double> {
        val bmp=android.graphics.BitmapFactory.decodeFile(path) ?: error("Kitap görüntüsü açılamadı.")
        try {
            val scale=minOf(1.0,720.0/maxOf(bmp.width,bmp.height))
            val tiny=Bitmap.createScaledBitmap(bmp,(bmp.width*scale).roundToInt().coerceAtLeast(1),(bmp.height*scale).roundToInt().coerceAtLeast(1),true)
            try {
                val pixels=IntArray(tiny.width*tiny.height)
                tiny.getPixels(pixels,0,tiny.width,0,0,tiny.width,tiny.height)
                return SmartRulesV669.gutterLineV671(pixels,tiny.width,tiny.height).toList()
            }finally{if(tiny!==bmp)tiny.recycle()}
        }finally{bmp.recycle()}
    }
    fun bookGutterV670(path:String):Double=bookGutterLineV671(path).average()
    fun splitBook(path:String,ratio:Double?=null,bottomRatio:Double?=null,dewarp:Boolean=false):List<String>{
        val bmp=android.graphics.BitmapFactory.decodeFile(path) ?: error("Kitap görüntüsü açılamadı.")
        val dir=directory()
        try{
            require(bmp.width>=2&&bmp.height>0)
            val chosen=ratio?:bookGutterV670(path)
            require(chosen.isFinite()&&chosen in 0.15..0.85)
            val lower=bottomRatio?:chosen
            require(lower.isFinite()&&lower in 0.15..0.85)
            val top=chosen.toFloat()*bmp.width;val bottom=lower.toFloat()*bmp.width
            return listOf(true,false).mapIndexed{i,left->
                val ww=((if(left)(top+bottom)/2 else bmp.width-(top+bottom)/2)).roundToInt().coerceAtLeast(1)
                val half=if(kotlin.math.abs(chosen-lower)<.0001){
                    val split=top.roundToInt().coerceIn(1,bmp.width-1)
                    Bitmap.createBitmap(bmp,if(left)0 else split,0,if(left)split else bmp.width-split,bmp.height)
                }else{
                    val h=bmp.height.toFloat();val w=bmp.width.toFloat()
                    val src=if(left)floatArrayOf(0f,0f,top,0f,bottom,h,0f,h)else floatArrayOf(top,0f,w,0f,w,h,bottom,h)
                    val dst=floatArrayOf(0f,0f,ww.toFloat(),0f,ww.toFloat(),h,0f,h)
                    val matrix=android.graphics.Matrix();check(matrix.setPolyToPoly(src,0,dst,0,4))
                    Bitmap.createBitmap(ww,bmp.height,Bitmap.Config.ARGB_8888).also{out->
                        val canvas=android.graphics.Canvas(out);canvas.drawColor(android.graphics.Color.WHITE)
                        canvas.drawBitmap(bmp,matrix,android.graphics.Paint(android.graphics.Paint.FILTER_BITMAP_FLAG))
                    }
                }
                try{
                    val out=File(dir,"kitap-"+(i+1)+".png")
                    val flattened=if(dewarp)ScanStudioV675.dewarp(half)else null
                    try{
                        val cleaned=ScanStudioV675.trimBookMarginsV677(flattened?:half)
                        try{out.outputStream().use{check((cleaned?:flattened?:half).compress(Bitmap.CompressFormat.PNG,100,it))}}
                        finally{cleaned?.recycle()}
                    }finally{flattened?.recycle()}
                    out.absolutePath
                }finally{if(half!==bmp)half.recycle()}
            }
        }catch(e:Exception){dir.deleteRecursively();throw e}finally{bmp.recycle()}
    }
    fun target(path:String,bytes:Long):Map<String,Any>{
        require(bytes in 1024L..209715200L)
        val source=File(path);open(path,true).close()
        val dir=directory();val out=File(dir,"hedef-sikistirma.pdf")
        try{
            source.copyTo(out)
            for((step,level) in listOf("low","medium","high","v65_very_high","v65_max").withIndex()){
                if(out.length()<=bytes)break
                val result=PdfToolsV42(context).compress(path,"hedef.pdf",level)
                val candidate=File(result["path"] as String)
                try{if(candidate.length()<out.length())candidate.copyTo(out,overwrite=true)}finally{candidate.delete();candidate.parentFile?.delete()}
                OperationProgressV64.units(step+1,5)
            }
            return mapOf("path" to out.absolutePath,"bytes" to out.length(),"original" to source.length(),"met" to (out.length()<=bytes))
        }catch(e:Exception){dir.deleteRecursively();throw e}
    }
    private data class Mask(val page:Int,val x:Double,val y:Double,val w:Double,val h:Double,val color:Int)
    fun redact(path:String,raw:List<*>):String{
        val masks=raw.map { item ->
            val m=item as? Map<*,*> ?: error("Alan geçersiz.")
            fun n(k:String)=(m[k] as? Number)?.toDouble() ?: error("Koordinat eksik.")
            val a=Mask(n("page").toInt(),n("x"),n("y"),n("w"),n("h"),0xff000000.toInt() or ((m["color"] as? Number)?.toInt()?:0))
            require(listOf(a.x,a.y,a.w,a.h).all{it.isFinite()}&&a.x>=0&&a.y>=0&&a.w>0&&a.h>0&&a.x+a.w<=1.000001&&a.y+a.h<=1.000001)
            a
        }
        require(masks.isNotEmpty()&&masks.size<=1000)
        open(path,true).use{d->require(masks.all{it.page in 0 until d.numberOfPages})}
        val dir=directory();val out=File(dir,"kalici-gizlenmis.pdf")
        // A completely new document: no input streams, OCR, annotations, layers,
        // attachments, metadata, revisions or source objects are copied.
        try{
            ParcelFileDescriptor.open(File(path),ParcelFileDescriptor.MODE_READ_ONLY).use{fd->
                PdfRenderer(fd).use{renderer->
                    PDDocument(MemoryUsageSetting.setupTempFileOnly().setTempDir(context.cacheDir)).use{output->
                        for(i in 0 until renderer.pageCount){
                            OperationProgressV64.check()
                            renderer.openPage(i).use{page->
                                val scale=2200.0/maxOf(page.width,page.height)
                                val w=(page.width*scale).roundToInt().coerceAtLeast(1)
                                val h=(page.height*scale).roundToInt().coerceAtLeast(1)
                                val bitmap=Bitmap.createBitmap(w,h,Bitmap.Config.ARGB_8888)
                                val leaseV706=EngineRuntimeV699.begin("redaction_page",bitmap.allocationByteCount.toLong())
                                try{
                                    bitmap.eraseColor(Color.WHITE)
                                    page.render(bitmap,null,null,PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY)
                                    val canvas=Canvas(bitmap);val black=Paint().apply{color=Color.BLACK;isAntiAlias=false}
                                    for(m in masks.filter{it.page==i}){
                                        black.color=m.color
                                        val bounds=ProRulesV65.maskPixels(m.x,m.y,m.w,m.h,w,h)
                                        canvas.drawRect((bounds[0]-2).coerceAtLeast(0).toFloat(),(bounds[1]-2).coerceAtLeast(0).toFloat(),(bounds[2]+2).coerceAtMost(w).toFloat(),(bounds[3]+2).coerceAtMost(h).toFloat(),black)
                                    }
                                    val dst=PDPage(PDRectangle(page.width.toFloat(),page.height.toFloat()))
                                    output.addPage(dst)
                                    // Only the already-painted bitmap is embedded.
                                    val embedded=LosslessFactory.createFromImage(output,bitmap)
                                    PDPageContentStream(output,dst).use{it.drawImage(embedded,0f,0f,page.width.toFloat(),page.height.toFloat())}
                                }finally{bitmap.recycle();leaseV706.close()}
                                OperationProgressV64.units(i+1,renderer.pageCount)
                            }
                        }
                        OperationProgressV64.check()
                        java.io.FileOutputStream(out).use{stream->output.save(stream);stream.fd.sync()}
                    }
                }
            }
            OperationProgressV64.check()
            open(out.absolutePath).use{
                require(PDFTextStripper().getText(it).isBlank())
                require(it.documentCatalog.acroForm==null && it.signatureDictionaries.isEmpty())
                val catalog=it.documentCatalog.cosObject
                for(key in listOf("Names","OpenAction","AA","Metadata","OCProperties","AF","Outlines"))require(!catalog.containsKey(COSName.getPDFName(key)))
                for(page in it.pages){
                    OperationProgressV64.check()
                    require(page.annotations.isEmpty())
                    val r=page.resources?:error("Redacted page has no image")
                    val names=r.xObjectNames.toList()
                    require(names.size==1 && r.getXObject(names[0]) is PDImageXObject)
                    require(!r.fontNames.iterator().hasNext())
                }
            }
            return out.absolutePath
        }catch(e:Exception){dir.deleteRecursively();throw e}
    }
    fun images(path:String):List<String>{
        val dir=directory();val output=mutableListOf<String>()
        try{
            open(path).use{doc->
                val resources=ArrayDeque<PDResources>()
                val seen=Collections.newSetFromMap(IdentityHashMap<COSDictionary,Boolean>())
                val images=Collections.newSetFromMap(IdentityHashMap<COSStream,Boolean>())
                doc.pages.forEach{it.resources?.let{r->resources.add(r)}}
                while(resources.isNotEmpty()){
                    val r=resources.removeFirst();if(!seen.add(r.cosObject))continue
                    for(name in r.xObjectNames){
                        when(val obj=r.getXObject(name)){
                            is PDFormXObject->obj.resources?.let{resources.add(it)}
                            is PDImageXObject->{
                                if(!images.add(obj.cosObject))continue
                                require(output.size<300){"En fazla 300 gömülü resim."}
                                val filters=obj.cosObject.getDictionaryObject(COSName.FILTER)
                                val jpeg=filters==COSName.DCT_DECODE && !obj.cosObject.containsKey(COSName.SMASK) && !obj.cosObject.containsKey(COSName.MASK)
                                val out=File(dir,"resim-${output.size+1}."+if(jpeg)"jpg" else "png")
                                if(jpeg){obj.cosObject.createRawInputStream().use{input->out.outputStream().use{input.copyTo(it)}}}
                                else{
                                    require(obj.width.toLong()*obj.height<=16000000){"Gömülü resim çözünürlüğü çok yüksek."}
                                    val bmp=obj.image
                                    try{out.outputStream().use{check(bmp.compress(Bitmap.CompressFormat.PNG,100,it))}}finally{bmp.recycle()}
                                }
                                require(out.length()>0);output.add(out.absolutePath)
                            }
                        }
                    }
                }
            }
            if(output.isEmpty())dir.deleteRecursively()
            return output
        }catch(e:Exception){dir.deleteRecursively();throw e}
    }
    private fun fingerprints(path:String,offset:Int):List<String>{
        open(path).close()
        return ParcelFileDescriptor.open(File(path),ParcelFileDescriptor.MODE_READ_ONLY).use{fd->
            PdfRenderer(fd).use{r->(0 until r.pageCount).map{i->
                r.openPage(i).use{p->
                    val scale=1000.0/maxOf(p.width,p.height)
                    val w=(p.width*scale).roundToInt().coerceAtLeast(1);val h=(p.height*scale).roundToInt().coerceAtLeast(1)
                    val b=Bitmap.createBitmap(w,h,Bitmap.Config.ARGB_8888)
                    try{
                        b.eraseColor(Color.WHITE);p.render(b,null,null,PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY)
                        val digest=java.security.MessageDigest.getInstance("SHA-256")
                        digest.update("${p.width}x${p.height}:".toByteArray())
                        val row=IntArray(w);val buf=java.nio.ByteBuffer.allocate(w*4)
                        for(y in 0 until h){b.getPixels(row,0,w,0,y,w,1);buf.clear();row.forEach{buf.putInt(it)};digest.update(buf.array())}
                        android.util.Base64.encodeToString(digest.digest(),android.util.Base64.NO_WRAP)
                    }finally{b.recycle()}
                }.also{OperationProgressV64.units(offset+(i+1)*50/r.pageCount,100)}
            }}
        }
    }
    fun compareReport(a:String,b:String):String{
        val result=compare(a,b)
        val out=File(directory(),"pdf-karsilastirma.txt")
        val changes=(result["changed"] as List<*>).joinToString(", ")
        out.writeText("TospikPDF — Görsel karşılaştırma\nA: "+File(a).name+" ("+result["a"]+" sayfa)\nB: "+File(b).name+" ("+result["b"]+" sayfa)\nFarklı / eksik sayfalar: "+changes.ifBlank{"Yok"}+"\n1000 piksel sayfa önizleme karşılaştırması; PDF iç yapısının eşitliğini kanıtlamaz.",Charsets.UTF_8)
        // Native text differences for corresponding changed pages; scanned pages
        // are explicitly identified rather than described as textually equal.
        open(a).use{da->open(b).use{db->
            out.appendText("\n\nText differences (native text, up to 40 pages):\n")
            val both=minOf(da.numberOfPages,db.numberOfPages)
            val pages=(result["changed"] as List<*>).mapNotNull{(it as? Number)?.toInt()}.filter{it in 1..both}.take(40)
            for(i in pages){
                val stripper=PDFTextStripper().apply{setSortByPosition(true);startPage=i;endPage=i}
                val ta=stripper.getText(da).trim().take(40000);val tb=stripper.getText(db).trim().take(40000)
                out.appendText("\nPage $i\n")
                if(ta.isBlank()||tb.isBlank()){out.appendText("OCR required for at least one page.\n");continue}
                val diff=SmartRulesV669.diff(ta,tb)
                for(v in diff["removed"] as List<*>)out.appendText("- $v\n")
                for(v in diff["added"] as List<*>)out.appendText("+ $v\n")
                if(diff["truncated"]==true)out.appendText("Line limit reached.\n")
            }
        }}
        return out.absolutePath
    }
    fun compare(a:String,b:String):Map<String,Any>{
        val fa=fingerprints(a,0);val fb=fingerprints(b,50)
        return mapOf("a" to fa.size,"b" to fb.size,"changed" to (0 until maxOf(fa.size,fb.size)).filter{fa.getOrNull(it)!=fb.getOrNull(it)}.map{it+1})
    }
}
