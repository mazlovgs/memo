import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.RectF
import android.graphics.Typeface
import android.graphics.pdf.PdfDocument
import android.graphics.pdf.PdfRenderer
import android.os.ParcelFileDescriptor
import android.text.Layout
import android.text.StaticLayout
import android.text.TextPaint
import com.google.android.gms.tasks.Tasks
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import com.tom_roush.pdfbox.android.PDFBoxResourceLoader
import com.tom_roush.pdfbox.pdmodel.PDDocument
import com.tom_roush.pdfbox.pdmodel.PDPage
import com.tom_roush.pdfbox.pdmodel.PDPageContentStream
import com.tom_roush.pdfbox.pdmodel.common.PDRectangle
import com.tom_roush.pdfbox.pdmodel.common.PDMetadata
import com.tom_roush.pdfbox.pdmodel.encryption.AccessPermission
import com.tom_roush.pdfbox.pdmodel.encryption.StandardProtectionPolicy
import com.tom_roush.pdfbox.pdmodel.font.PDType0Font
import com.tom_roush.pdfbox.pdmodel.graphics.color.PDOutputIntent
import com.tom_roush.pdfbox.pdmodel.graphics.image.JPEGFactory
import com.tom_roush.pdfbox.text.PDFTextStripper
import com.tom_roush.pdfbox.pdmodel.graphics.state.RenderingMode
import com.tom_roush.pdfbox.io.MemoryUsageSetting
import java.io.ByteArrayInputStream
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.FileOutputStream
import java.util.concurrent.TimeUnit
import java.util.zip.ZipFile
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt

/** All operations are local; source documents are never overwritten. */
class ExtraTools(private val context: Context,
    private val decode: (String, Int) -> Bitmap,
    private val importUri: (String) -> String) {

    private val dir = File(context.cacheDir, "exports").apply { mkdirs() }
    private fun out(name: String, ext: String): File {
        val safe = name.substringBeforeLast('.').replace(Regex("[^\\p{L}\\p{N}_ -]"), "_").take(75).ifBlank { "Tospik" }
        return File(dir, "${safe}_${System.nanoTime()}.$ext")
    }
    private fun Map<*, *>.str(k: String, default: String = "") = this[k] as? String ?: default
    private fun Map<*, *>.num(k: String, default: Int) = (this[k] as? Number)?.toInt() ?: default
    fun run(tool: String, args: Map<*, *>): List<String> {
        PDFBoxResourceLoader.init(context.applicationContext)
        val name = args.str("name", "Tospik")
        if (tool == "Metinden DOCX") {
            val body = args.str("body")
            require(body.isNotBlank()) { "Metin yazın." }
            val file = out(args.str("title","Tospik_Belge").ifBlank { "Tospik_Belge" }, "docx")
            return listOf(writeChecked(file) { OfficeDocuments.docx(it, args.str("title"), body) })
        }
        val path = args.str("path")
        require(path.isNotBlank() && File(path).isFile) { "Dosya seçin." }
        val source = File(path)
        return when(tool) {
            "JPG'e Dönüştür", "JPG'den Dönüştür", "Resmi Boyutlandır" -> images(tool,args)
            "PDF -> PowerPoint" -> listOf(writeChecked(out(name,"pptx")) { pdfToPpt(source,it) })
            "PDF -> Excel" -> listOf(writeChecked(out(name,"xlsx")) { pdfToExcel(source,it) })
            "PowerPoint -> PDF" -> listOf(writeChecked(out(name,"pdf")) { pptToPdf(source,it) })
            "Excel -> PDF" -> listOf(writeChecked(out(name,"pdf")) { excelToPdf(source,it) })
            "PDF -> PDF/A" -> listOf(writeChecked(out(name,"pdf")) { archive(source,it) })
            "OCR PDF" -> listOf(writeChecked(out(name,"pdf")) { searchablePdf(source,it) })
            else -> listOf(writeChecked(out(name,"pdf")) { modifyPdf(tool,source,it,args) })
        }
    }
    private fun writeChecked(file: File, action: (File)->Unit): String {
        try {
            action(file)
            require(file.isFile && file.length() > 0) { "Çıktı dosyası oluşmadı." }
            return file.absolutePath
        } catch(e: Exception) { file.delete(); throw e }
    }
    private fun modifyPdf(tool: String, source: File, target: File, args: Map<*, *>) {
        val password = if(tool == "PDF Kilidini Aç") args.str("password") else ""
        PDDocument.load(source,password).use { doc ->
            require(doc.numberOfPages > 0) { "PDF içinde sayfa yok." }
            when(tool) {
                "PDF Kilidini Aç" -> {
                    require(doc.isEncrypted) { "PDF parola korumalı değil." }
                    require(doc.currentAccessPermission.isOwnerPermission) { "Kilidi kaldırmak için belge sahibi parolası gerekli." }
                    doc.setAllSecurityToBeRemoved(true)
                }
                "PDF'yi Koru" -> {
                    val pass = args.str("password")
                    require(pass.isNotBlank()) { "Parola girin." }
                    val policy = StandardProtectionPolicy(pass,pass,AccessPermission())
                    policy.setEncryptionKeyLength(128)
                    policy.setPreferAES(true)
                    doc.protect(policy)
                }
                "PDF Organize Et" -> {
                    val order = args.str("order").split(Regex("[,;\\s]+")).filter { it.isNotBlank() }.map {
                        it.toIntOrNull() ?: error("Sayfa sırasını 3,1,2 biçiminde girin.")
                    }
                    require(order.isNotEmpty() && order.distinct().size == order.size && order.all { it in 1..doc.numberOfPages }) {
                        "Sayfa numaraları 1-${doc.numberOfPages} aralığında ve benzersiz olmalı."
                    }
                    val keep = order.map { doc.getPage(it-1).apply {
                        // Materialize inherited page properties before removing old tree nodes.
                        resources?.let { resources = it }
                        mediaBox = mediaBox; cropBox = cropBox; rotation = rotation
                    } }
                    while(doc.numberOfPages>0) doc.removePage(doc.numberOfPages-1)
                    keep.forEach { doc.addPage(it) }
                }
                "PDF'yi Kırp" -> {
                    val l=args.num("left",5); val t=args.num("top",5); val r=args.num("right",5); val b=args.num("bottom",5)
                    require(listOf(l,t,r,b).all { it in 0..45 } && l+r<100 && t+b<100) { "Kenar yüzdeleri geçersiz." }
                    for(page in doc.pages) {
                        val box=page.cropBox
                        val margins=when(((page.rotation%360)+360)%360) {
                            90 -> listOf(t,r,b,l)
                            180 -> listOf(r,b,l,t)
                            270 -> listOf(b,l,t,r)
                            else -> listOf(l,t,r,b)
                        }
                        val x=box.lowerLeftX+box.width*margins[0]/100f
                        val y=box.lowerLeftY+box.height*margins[3]/100f
                        page.cropBox=PDRectangle(x,y,box.width*(100-margins[0]-margins[2])/100f,box.height*(100-margins[1]-margins[3])/100f)
                    }
                }
                "PDF'yi Düzenle" -> {
                    val pageIndex=args.num("page",1)-1
                    val text=args.str("text")
                    require(pageIndex in 0 until doc.numberOfPages && text.isNotBlank()) { "Geçerli sayfa ve metin girin." }
                    val page=doc.getPage(pageIndex)
                    require(page.rotation % 360 == 0) { "Düzenleme için önce sayfayı normal yöne döndürün." }
                    val font=unicodeFont(doc)
                    val size=args.num("fontSize",14).coerceIn(8,72).toFloat()
                    val box=page.cropBox
                    val x=box.lowerLeftX+box.width*args.num("x",10).coerceIn(0,95)/100f
                    val y=box.upperRightY-box.height*args.num("y",10).coerceIn(0,95)/100f-size
                    val lines=text.lines()
                    require(y-(lines.size-1)*size*1.25f >= box.lowerLeftY && lines.all { x+font.getStringWidth(it)/1000f*size<=box.upperRightX }) { "Metin sayfaya sığmıyor. Yazıyı kısaltın veya konumu değiştirin." }
                    PDPageContentStream(doc,page,PDPageContentStream.AppendMode.APPEND,true,true).use { cs ->
                        cs.beginText();cs.setFont(font,size);cs.newLineAtOffset(x,y)
                        lines.forEachIndexed { index,line -> if(index>0) cs.newLineAtOffset(0f,-size*1.25f);cs.showText(line) }
                        cs.endText()
                    }
                }
                "PDF'yi Onar" -> { /* lenient parser rebuilds the cross-reference table on save */ }
                else -> error("Bilinmeyen araç: $tool")
            }
            doc.save(target)
        }
        val verifyPassword=if(tool=="PDF'yi Koru")args.str("password")else ""
        PDDocument.load(target,verifyPassword).use { check(it.numberOfPages>0) {"Çıktı yeniden açılamadı."} }
    }
    private fun images(tool:String,args:Map<*,*>):List<String>{
        val uris=(args["uris"] as? List<*>)?.filterIsInstance<String>() ?: emptyList()
        val path=args.str("path")
        val sources=if(uris.size<=1) listOf(path) else listOf(path)+uris.drop(1).map(importUri)
        val outputs=mutableListOf<String>()
        try {
            sources.forEachIndexed { i,p ->
                val jpg=tool=="JPG'e Dönüştür"
                val ext=when {
                    jpg -> "jpg"
                    tool=="JPG'den Dönüştür" -> if(args.str("format")=="WEBP")"webp" else "png"
                    else -> if(p.endsWith(".png",true))"png" else if(p.endsWith(".webp",true))"webp" else "jpg"
                }
                val format=when(ext){"png"->Bitmap.CompressFormat.PNG;"webp"->Bitmap.CompressFormat.WEBP;else->Bitmap.CompressFormat.JPEG}
                val output=out(args.str("name","Gorsel")+"_"+(i+1),ext)
                outputs.add(writeChecked(output) { file ->
                    var bmp=decode(p,4096)
                    try {
                        if(tool=="Resmi Boyutlandır"){
                            val w=args.num("width",1200);val h=args.num("height",1600)
                            require(w in 1..4096 && h in 1..4096){"Boyut 1–4096 piksel olmalı."}
                            val scale=min(w.toFloat()/bmp.width,h.toFloat()/bmp.height)
                            val nw=if(args["keepAspect"]!=false) max(1,(bmp.width*scale).roundToInt()) else w
                            val nh=if(args["keepAspect"]!=false) max(1,(bmp.height*scale).roundToInt()) else h
                            val resized=Bitmap.createScaledBitmap(bmp,nw,nh,true)
                            if(resized!==bmp){bmp.recycle();bmp=resized}
                        }
                        if(ext=="jpg"&&bmp.hasAlpha()){
                            val white=Bitmap.createBitmap(bmp.width,bmp.height,Bitmap.Config.ARGB_8888)
                            Canvas(white).apply{drawColor(Color.WHITE);drawBitmap(bmp,0f,0f,null)}
                            bmp.recycle();bmp=white
                        }
                        FileOutputStream(file).use{check(bmp.compress(format,96,it)){"Görsel yazılamadı."}}
                    }finally{bmp.recycle()}
                })
            }
            return outputs
        } catch(e:Exception){outputs.forEach{File(it).delete()};throw e}
    }
    private fun renderPdf(source:File, maxSide:Int=2200, callback:(Int,Bitmap,Int,Int)->Unit) {
        ParcelFileDescriptor.open(source,ParcelFileDescriptor.MODE_READ_ONLY).use { fd ->
            PdfRenderer(fd).use { renderer ->
                require(renderer.pageCount in 1..200) { "Bu araç 1–200 PDF sayfası destekler." }
                for(i in 0 until renderer.pageCount) renderer.openPage(i).use { page ->
                    val scale=maxSide.toFloat()/max(page.width,page.height)
                    val bmp=Bitmap.createBitmap(max(1,(page.width*scale).roundToInt()),max(1,(page.height*scale).roundToInt()),Bitmap.Config.ARGB_8888)
                    try { bmp.eraseColor(Color.WHITE);page.render(bmp,null,null,PdfRenderer.Page.RENDER_MODE_FOR_PRINT);callback(i,bmp,page.width,page.height) }
                    finally{bmp.recycle()}
                }
            }
        }
    }
    private fun pdfToPpt(source:File,target:File){
        val tmp=File(context.cacheDir,"ppt_${System.nanoTime()}").apply{mkdirs()}
        val files=mutableListOf<File>();val dims=mutableListOf<IntArray>()
        try {
            renderPdf(source){i,bmp,_,_->
                val image=File(tmp,"page_$i.jpg");FileOutputStream(image).use{check(bmp.compress(Bitmap.CompressFormat.JPEG,96,it))}
                files.add(image);dims.add(intArrayOf(bmp.width,bmp.height))
            }
            OfficeDocuments.pptx(target,files,dims)
        }finally{tmp.deleteRecursively()}
    }
    private fun pdfToExcel(source:File,target:File){
        val sheets=mutableListOf<List<List<String>>>()
        PDDocument.load(source).use { doc ->
            require(doc.numberOfPages in 1..200) {"Bu araç 1–200 PDF sayfası destekler."}
            val stripper=PDFTextStripper().apply{setSortByPosition(true)}
            for(i in 1..doc.numberOfPages){
                stripper.startPage=i;stripper.endPage=i
                sheets.add(rows(stripper.getText(doc)))
            }
        }
        val missing=sheets.indices.filter{sheets[it].isEmpty()}.toSet()
        if(missing.isNotEmpty()){
            val recognizer=TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)
            try{
                renderPdf(source){i,bmp,_,_->
                    if(i in missing) {
                        val result=Tasks.await(recognizer.process(InputImage.fromBitmap(bmp,0)),60,TimeUnit.SECONDS)
                        sheets[i]=result.textBlocks.flatMap{block->block.lines.map{line->listOf(line.text)}}
                    }
                }
            }finally{recognizer.close()}
        }
        require(sheets.any{it.isNotEmpty()}){"PDF içinde okunabilir metin bulunamadı."}
        OfficeDocuments.xlsx(target,sheets)
    }
    private fun rows(text:String):List<List<String>> = text.lines().map{it.trim()}.filter{it.isNotEmpty()}.map{it.split(Regex("\\t+| {2,}")).map(String::trim)}
    private fun jpegImage(doc:PDDocument,bmp:Bitmap):com.tom_roush.pdfbox.pdmodel.graphics.image.PDImageXObject {
        val bytes=ByteArrayOutputStream()
        check(bmp.compress(Bitmap.CompressFormat.JPEG,96,bytes)){"JPEG oluşturulamadı."}
        return ByteArrayInputStream(bytes.toByteArray()).use { JPEGFactory.createFromStream(doc,it) }
    }
    private fun unicodeFont(doc:PDDocument):PDType0Font{
        val fontFile=listOf("/system/fonts/Roboto-Regular.ttf","/system/fonts/NotoSans-Regular.ttf","/system/fonts/Roboto-Regular.otf").map(::File).firstOrNull{it.isFile}
            ?:error("Unicode yazı tipi bulunamadı.")
        return PDType0Font.load(doc,fontFile)
    }
    private fun searchablePdf(source:File,target:File){
        val recognizer=TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)
        try {
            PDDocument(MemoryUsageSetting.setupTempFileOnly().setTempDir(context.cacheDir)).use { doc ->
                val font=unicodeFont(doc)
                var wordCount=0
                renderPdf(source,2500){_,bmp,w,h->
                    val vision=Tasks.await(recognizer.process(InputImage.fromBitmap(bmp,0)),60,TimeUnit.SECONDS)
                    val page=PDPage(PDRectangle(w.toFloat(),h.toFloat()));doc.addPage(page)
                    val image=jpegImage(doc,bmp)
                    val sx=w.toFloat()/bmp.width;val sy=h.toFloat()/bmp.height
                    PDPageContentStream(doc,page).use{cs->
                        cs.drawImage(image,0f,0f,w.toFloat(),h.toFloat())
                        for(block in vision.textBlocks) for(line in block.lines) {
                            val box=line.boundingBox?:continue
                            val text=line.text.trim()
                            if(text.isEmpty()||box.width()<=0||box.height()<=0)continue
                            val width=try{font.getStringWidth(text)/1000f}catch(_:Exception){continue}
                            if(width<=0)continue
                            val fs=(box.height()*sy*.80f).coerceAtLeast(2f)
                            cs.beginText()
                            cs.setFont(font,fs);cs.setRenderingMode(RenderingMode.NEITHER)
                            cs.setHorizontalScaling((box.width()*sx/(width*fs)*100f).coerceIn(10f,500f))
                            cs.newLineAtOffset(box.left*sx,h-box.bottom*sy+fs*.15f)
                            cs.showText(text);cs.endText();wordCount++
                        }
                    }
                }
                require(wordCount>0){"OCR okunabilir metin bulamadı."}
                doc.save(target)
            }
        }finally{recognizer.close()}
    }

    private fun archive(source:File,target:File) {
        PDDocument(MemoryUsageSetting.setupTempFileOnly().setTempDir(context.cacheDir)).use{doc->
            doc.setVersion(1.7f)
            context.assets.open("tospik_srgb.icc").use{stream->
                val intent=PDOutputIntent(doc,stream)
                intent.setInfo("sRGB IEC61966-2.1");intent.setOutputCondition("sRGB IEC61966-2.1")
                intent.setOutputConditionIdentifier("sRGB IEC61966-2.1");intent.setRegistryName("http://www.color.org")
                doc.documentCatalog.addOutputIntent(intent)
            }
            val xmp="""<?xpacket begin="﻿" id="W5M0MpCehiHzreSzNTczkc9d"?>
                <x:xmpmeta xmlns:x="adobe:ns:meta/"><rdf:RDF xmlns:rdf="http://www.w3.org/1999/02/22-rdf-syntax-ns#">
                <rdf:Description rdf:about="" xmlns:pdfaid="http://www.aiim.org/pdfa/ns/id/"><pdfaid:part>2</pdfaid:part><pdfaid:conformance>B</pdfaid:conformance></rdf:Description>
                </rdf:RDF></x:xmpmeta>
                <?xpacket end="w"?>""".trimIndent()
            val metadata=PDMetadata(doc);metadata.importXMPMetadata(xmp.toByteArray(Charsets.UTF_8));doc.documentCatalog.metadata=metadata
            renderPdf(source,2500){_,bmp,w,h->
                val page=PDPage(PDRectangle(w.toFloat(),h.toFloat()));doc.addPage(page)
                val image=jpegImage(doc,bmp)
                PDPageContentStream(doc,page).use{it.drawImage(image,0f,0f,w.toFloat(),h.toFloat())}
            }
            doc.save(target)
        }
    }
    private fun layout(text:String,paint:TextPaint,width:Int):StaticLayout =
        StaticLayout.Builder.obtain(text,0,text.length,paint,width.coerceAtLeast(1)).setAlignment(Layout.Alignment.ALIGN_NORMAL).setIncludePad(false).build()
    private fun drawText(c:Canvas,text:String,paint:TextPaint,x:Float,y:Float,w:Int):Int{
        val l=layout(text,paint,w);c.save();c.translate(x,y);l.draw(c);c.restore();return l.height
    }
    private fun excelToPdf(source:File,target:File) {
        val sheets=OfficeDocuments.readXlsx(source)
        val doc=PdfDocument()
        try {
            val pw=842;val ph=595;val margin=28f
            val body=TextPaint(Paint.ANTI_ALIAS_FLAG).apply{color=Color.BLACK;textSize=10f}
            val heading=TextPaint(Paint.ANTI_ALIAS_FLAG).apply{color=Color.BLACK;textSize=15f;typeface=Typeface.DEFAULT_BOLD}
            val line=Paint().apply{color=0xffc7cdd3.toInt();style=Paint.Style.STROKE;strokeWidth=.5f}
            var number=0
            for(sheet in sheets) {
                val rows=sheet.rows
                val maxCols=rows.maxOfOrNull{it.size}?:1
                for(start in 0 until maxCols.coerceAtLeast(1) step 6) {
                    val cols=min(6,maxCols-start).coerceAtLeast(1)
                    val cw=(pw-2*margin)/cols
                    fun newPage():PdfDocument.Page {
                        require(++number<=600){"PDF çıktı sayfa sınırı: 600."}
                        return doc.startPage(PdfDocument.PageInfo.Builder(pw,ph,number).create()).also{
                            it.canvas.drawColor(Color.WHITE)
                            drawText(it.canvas,"${sheet.name} • Sütun ${OfficeDocuments.col(start)}–${OfficeDocuments.col(start+cols-1)}",heading,margin,20f,pw-56)
                            for(c in 0 until cols)it.canvas.drawText(OfficeDocuments.col(start+c),margin+cw*c+4,58f,body)
                        }
                    }
                    var page=newPage();var y=65f
                    try{
                        for(row in rows){
                            val cells=(0 until cols).map{row.getOrElse(start+it){""}}
                            val layouts=cells.map{layout(it,body,(cw-8).toInt())}
                            val rowHeight=max(22f,(layouts.maxOfOrNull{it.height}?:0)+8f)
                            require(rowHeight<=ph-100){"Çok uzun hücre var; Excel'de hücreyi bölün."}
                            if(y+rowHeight>ph-22){doc.finishPage(page);page=newPage();y=65f}
                            for(c in 0 until cols){
                                val x=margin+c*cw
                                page.canvas.drawRect(x,y,x+cw,y+rowHeight,line)
                                page.canvas.save();page.canvas.translate(x+4,y+4);layouts[c].draw(page.canvas);page.canvas.restore()
                            }
                            y+=rowHeight
                        }
                    }finally{doc.finishPage(page)}
                }
            }
            FileOutputStream(target).use{doc.writeTo(it)}
        }finally{doc.close()}
    }
    private fun pptToPdf(source:File,target:File){
        val doc=PdfDocument()
        try{
            ZipFile(source).use{zip->
                val pres=OfficeDocuments.xml(zip,"ppt/presentation.xml")
                val dim=OfficeDocuments.first(pres,"sldSz")
                val sw=dim?.getAttribute("cx")?.toDoubleOrNull()?.takeIf{it>0}?:9144000.0
                val sh=dim?.getAttribute("cy")?.toDoubleOrNull()?.takeIf{it>0}?:6858000.0
                val scale=842.0/max(sw,sh);val pw=max(1,(sw*scale).roundToInt());val ph=max(1,(sh*scale).roundToInt())
                val rels=OfficeDocuments.relationships(zip,"ppt/presentation.xml")
                val slides=OfficeDocuments.elements(pres,"sldId")
                require(slides.size in 1..200){"Bu araç 1–200 slayt destekler."}
                slides.forEachIndexed{index,id->
                    val part=rels[OfficeDocuments.rid(id,"id")]?:error("Slayt ilişkisi eksik.")
                    val slide=OfficeDocuments.xml(zip,part);val links=OfficeDocuments.relationships(zip,part)
                    val page=doc.startPage(PdfDocument.PageInfo.Builder(pw,ph,index+1).create())
                    try{
                        val canvas=page.canvas;canvas.drawColor(Color.WHITE)
                        val tree=OfficeDocuments.first(slide,"spTree")?:error("Slayt içeriği yok.")
                        var fallbackY=30f
                        val nodes=tree.childNodes
                        for(j in 0 until nodes.length){
                            val node=nodes.item(j) as? org.w3c.dom.Element?:continue
                            val tag=node.localName
                            if(tag!="sp"&&tag!="pic"&&tag!="graphicFrame"&&tag!="grpSp")continue
                            val xf=OfficeDocuments.first(node,"xfrm")
                            val off=xf?.let{OfficeDocuments.first(it,"off")};val ext=xf?.let{OfficeDocuments.first(it,"ext")}
                            val x=(off?.getAttribute("x")?.toDoubleOrNull()?.times(scale))?.toFloat()?:24f
                            val y=(off?.getAttribute("y")?.toDoubleOrNull()?.times(scale))?.toFloat()?:fallbackY
                            val w=(ext?.getAttribute("cx")?.toDoubleOrNull()?.times(scale))?.toFloat()?.coerceAtLeast(1f)?: (pw-48f).coerceAtLeast(1f)
                            val h=(ext?.getAttribute("cy")?.toDoubleOrNull()?.times(scale))?.toFloat()?.coerceAtLeast(1f)?:80f
                            if(tag=="pic"){
                                val blip=OfficeDocuments.first(node,"blip")?:continue
                                val imagePath=links[OfficeDocuments.rid(blip,"embed")]?:continue
                                val bytes=OfficeDocuments.entry(zip,imagePath)
                                val options=BitmapFactory.Options().apply{inJustDecodeBounds=true}
                                BitmapFactory.decodeByteArray(bytes,0,bytes.size,options)
                                var sample=1
                                while(max(options.outWidth,options.outHeight)/sample>3000)sample*=2
                                val bitmap=BitmapFactory.decodeByteArray(bytes,0,bytes.size,BitmapFactory.Options().apply{inSampleSize=sample})?:error("Desteklenmeyen slayt resmi.")
                                try{canvas.drawBitmap(bitmap,null,RectF(x,y,x+w,y+h),Paint(Paint.FILTER_BITMAP_FLAG))}finally{bitmap.recycle()}
                            }else{
                                val text=OfficeDocuments.elements(node,"p").map{OfficeDocuments.allText(it,"t")}.filter{it.isNotEmpty()}.joinToString("\n")
                                if(text.isEmpty())continue
                                val props=OfficeDocuments.first(node,"rPr")
                                val size=((props?.getAttribute("sz")?.toFloatOrNull()?:1800f)/100f*12700f*scale.toFloat()).coerceIn(8f,44f)
                                val paint=TextPaint(Paint.ANTI_ALIAS_FLAG).apply{color=Color.BLACK;textSize=size; if(props?.getAttribute("b")=="1")typeface=Typeface.DEFAULT_BOLD}
                                val actual=drawText(canvas,text,paint,x,y,w.roundToInt().coerceIn(1,pw))
                                fallbackY=y+actual+8f
                            }
                        }
                    }finally{doc.finishPage(page)}
                }
            }
            FileOutputStream(target).use{doc.writeTo(it)}
        }finally{doc.close()}
    }
}
