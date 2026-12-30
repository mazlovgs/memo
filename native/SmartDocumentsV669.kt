import android.content.Context
import android.graphics.Bitmap
import android.graphics.Color
import android.graphics.pdf.PdfRenderer
import android.os.ParcelFileDescriptor
import android.util.AtomicFile
import com.tom_roush.pdfbox.android.PDFBoxResourceLoader
import com.tom_roush.pdfbox.io.MemoryUsageSetting
import com.tom_roush.pdfbox.pdmodel.PDDocument
import com.tom_roush.pdfbox.pdmodel.PDPageContentStream
import com.tom_roush.pdfbox.pdmodel.font.PDType0Font
import com.tom_roush.pdfbox.text.PDFTextStripper
import com.tom_roush.pdfbox.util.Matrix
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.math.BigDecimal
import java.security.MessageDigest
import java.util.UUID
import kotlin.math.roundToInt

/** Private durable copies and an atomic stage journal. Originals are never modified.
 * Called from the existing serial document executor, never from the UI thread. */
class SmartDocumentsV669(private val context:Context,private val decode:(String,Int)->Bitmap){
    private val root=File(context.filesDir,"smart_v669").apply{check(isDirectory||mkdirs())}
    private fun exportDir()=File(context.cacheDir,"exports/smart_"+UUID.randomUUID()).apply{check(mkdirs())}
    private fun memory()=MemoryUsageSetting.setupTempFileOnly().setTempDir(context.cacheDir)
    private fun open(path:String,edit:Boolean=false):PDDocument{
        PDFBoxResourceLoader.init(context.applicationContext)
        require(File(path).isFile&&File(path).length() in 1L..209715200L){"PDF: 200 MB sınırı veya dosya okunamadı."}
        val d=PDDocument.load(File(path),memory())
        try{
            require(!d.isEncrypted&&d.numberOfPages in 1..300)
            if(edit)require(d.signatureDictionaries.isEmpty()){"Dijital imzalı belge değiştirilemez."}
            return d
        }catch(e:Exception){d.close();throw e}
    }
    private fun json(file:File):JSONObject{
        if(!file.exists()&&!File(file.path+".bak").exists())return JSONObject()
        return JSONObject(AtomicFile(file).readFully().toString(Charsets.UTF_8))
    }
    private fun write(file:File,j:JSONObject){
        val atom=AtomicFile(file);val stream=atom.startWrite()
        try{stream.write(j.toString().toByteArray(Charsets.UTF_8));atom.finishWrite(stream)}
        catch(e:Exception){atom.failWrite(stream);throw e}
    }
    private fun asMap(j:JSONObject):Map<String,Any> = j.keys().asSequence().associateWith{k->
        when(val v=j.get(k)){is JSONObject->asMap(v);is JSONArray->(0 until v.length()).map{i->val a=v.get(i);if(a is JSONObject)asMap(a)else a};else->v}
    }
    private fun text(d:PDDocument,i:Int):String=PDFTextStripper().apply{setSortByPosition(true);startPage=i+1;endPage=i+1}.getText(d).trim().take(40000)
    fun blankPages(path:String):List<Int>{
        return open(path).use{d->
            ParcelFileDescriptor.open(File(path),ParcelFileDescriptor.MODE_READ_ONLY).use{fd->
                PdfRenderer(fd).use{r->
                    (0 until d.numberOfPages).mapNotNull{i->
                        OperationProgressV64.units(i,d.numberOfPages)
                        // Native text or annotations are never considered blank even if invisible.
                        if(text(d,i).isNotBlank()||d.getPage(i).annotations.isNotEmpty())return@mapNotNull null
                        r.openPage(i).use{p->
                            val scale=1600.0/maxOf(p.width,p.height)
                            val w=(p.width*scale).roundToInt().coerceAtLeast(1);val h=(p.height*scale).roundToInt().coerceAtLeast(1)
                            val b=Bitmap.createBitmap(w,h,Bitmap.Config.ARGB_8888)
                            try{b.eraseColor(Color.WHITE);p.render(b,null,null,PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY)
                                val pixels=IntArray(w*h);b.getPixels(pixels,0,w,0,0,w,h)
                                if(SmartRulesV669.blank(pixels,w,h))i else null
                            }finally{b.recycle()}
                        }
                    }
                }
            }
        }
    }
    fun removeBlank(path:String,requested:List<Int>):String{
        val safe=blankPages(path).toSet()
        require(requested.all{it in safe}){"Seçilen sayfa boş olarak doğrulanamadı."}
        if(requested.isEmpty())return path
        val out=File(exportDir(),"blank-clean.pdf")
        try{open(path,true).use{d->
            val unique=requested.toSet()
            require(unique.size<d.numberOfPages){"En az bir sayfa kalmalı."}
            unique.sortedDescending().forEach{d.removePage(it)}
            val count=d.numberOfPages;d.save(out)
            open(out.absolutePath).use{check(it.numberOfPages==count)}
        };return out.absolutePath}catch(e:Exception){out.parentFile?.deleteRecursively();throw e}
    }
    fun analyze(path:String,ocr:()->String):Map<String,Any>{
        val summary=open(path).use{d->Triple(d.numberOfPages,text(d,0),d.documentCatalog.acroForm!=null)}
        val sample=summary.second.ifBlank{ocr()}
        val category=SmartRulesV669.category(sample)
        val receipt=SmartRulesV669.receipt(sample)
        val proposed=if(category in listOf("receipt","groceries","food","health","transport")&&(receipt["total"] as? String).orEmpty().isNotBlank()) receipt["suggestedName"].toString()
          else SmartRulesV669.cleanName(File(path).nameWithoutExtension)+".pdf"
        val recommendations=mutableListOf<String>()
        if(summary.second.isBlank())recommendations.add("OCR PDF")
        if(category in listOf("receipt","groceries","food","health","transport"))recommendations.add("Fiş ve Fatura Bilgileri")
        if(summary.third||category=="form")recommendations.add("Akıllı Form Doldur")
        if(File(path).length()>1024L*1024L)recommendations.add("PDF Sıkıştır")
        if(summary.first>1)recommendations.add("PDF Organize Et")
        return mapOf("pages" to summary.first,"bytes" to File(path).length(),"category" to category,"name" to proposed,"tools" to recommendations,"nativeText" to summary.second.isNotBlank())
    }
    fun fillDetected(path:String,entries:List<*>):String{
        require(entries.isNotEmpty()&&entries.size<=100)
        val output=File(exportDir(),"form-filled.pdf")
        try{open(path,true).use{d->
            val fontFile=listOf("/system/fonts/Roboto-Regular.ttf","/system/fonts/NotoSans-Regular.ttf","/system/fonts/Roboto-Regular.otf").map(::File).firstOrNull{it.isFile}?:error("Font not found")
            val normal=fontFile.inputStream().use{PDType0Font.load(d,it,true)}
            val boldFile=listOf("/system/fonts/Roboto-Bold.ttf","/system/fonts/NotoSans-Bold.ttf","/system/fonts/Roboto-Bold.otf").map(::File).firstOrNull{it.isFile}
            val bold by lazy {boldFile?.inputStream()?.use{PDType0Font.load(d,it,true)}?:normal}
            for(raw in entries){
                val e=raw as? Map<*,*>?:error("Invalid field")
                val value=(e["value"] as? String).orEmpty().trim()
                require(value.length in 1..250&&!value.contains('\n')&&!value.contains('\r'))
                val index=(e["page"] as? Number)?.toInt()?:error("Invalid page")
                require(index in 0 until d.numberOfPages)
                fun n(k:String)=(e[k] as? Number)?.toDouble()?:error("Invalid region")
                val x=n("x");val y=n("y");val w=n("w");val h=n("h")
                ProRulesV65.maskPixels(x,y,w,h,1000,1000)
                val p=d.getPage(index);val b=p.cropBox;val rot=PdfDisplayGeometry.rotation(p.rotation)
                val pw=if(rot%180==0)b.width else b.height;val ph=if(rot%180==0)b.height else b.width
                if(e["kind"]=="checkCandidate"){
                    if(value=="Off")continue
                    require(value=="On")
                    val matrix=PdfDisplayGeometry.matrix(b.lowerLeftX,b.lowerLeftY,b.width,b.height,rot)
                    PDPageContentStream(d,p,PDPageContentStream.AppendMode.APPEND,true,true).use{cs->
                        cs.saveGraphicsState();cs.transform(Matrix(matrix[0],matrix[1],matrix[2],matrix[3],matrix[4],matrix[5]))
                        cs.setStrokingColor(0f,0f,0f);cs.setLineWidth(1.4f)
                        cs.moveTo(((x+w*.18)*pw).toFloat(),(ph-(y+h*.52)*ph).toFloat())
                        cs.lineTo(((x+w*.42)*pw).toFloat(),(ph-(y+h*.77)*ph).toFloat())
                        cs.lineTo(((x+w*.82)*pw).toFloat(),(ph-(y+h*.2)*ph).toFloat())
                        cs.stroke();cs.restoreGraphicsState()
                    };continue
                }
                val font=if(e["bold"]==true)bold else normal
                val maxWidth=w.toFloat()*pw
                val textWidth=font.getStringWidth(value)/1000f
                val fs=minOf((e["fontSize"] as? Number)?.toFloat()?.coerceIn(5f,36f)?:14f,(h.toFloat()*ph*.78f),maxWidth/textWidth)
                require(fs.isFinite()&&fs>=5f){"Alan çok küçük; metni kısaltın."}
                val matrix=PdfDisplayGeometry.matrix(b.lowerLeftX,b.lowerLeftY,b.width,b.height,rot)
                PDPageContentStream(d,p,PDPageContentStream.AppendMode.APPEND,true,true).use{cs->
                    cs.saveGraphicsState();cs.transform(Matrix(matrix[0],matrix[1],matrix[2],matrix[3],matrix[4],matrix[5]))
                    val rgb=(e["color"] as? Number)?.toInt()?:0
                    cs.beginText();cs.setFont(font,fs);cs.setNonStrokingColor(((rgb shr 16) and 255)/255f,((rgb shr 8) and 255)/255f,(rgb and 255)/255f)
                    cs.newLineAtOffset(x.toFloat()*pw,ph-(y+h*.84).toFloat()*ph);cs.showText(value);cs.endText();cs.restoreGraphicsState()
                }
            }
            d.save(output)
            open(output.absolutePath).use{check(it.numberOfPages==d.numberOfPages)}
        };return output.absolutePath}catch(e:Exception){output.parentFile?.deleteRecursively();throw e}
    }

    private fun hash(file:File):String{
        val digest=MessageDigest.getInstance("SHA-256")
        file.inputStream().buffered().use{input->val buf=ByteArray(65536);while(true){val n=input.read(buf);if(n<0)break;digest.update(buf,0,n)}}
        return digest.digest().joinToString(""){"%02x".format(it.toInt() and 255)}
    }
    private val receipts get()=File(root,"receipts.json")
    private fun receiptRows(j:JSONObject)=j.optJSONArray("rows")?:JSONArray()
    fun saveReceipt(path:String,values:Map<*,*>,items:List<*>,page:Int=0):Map<String,Any>{
        val j=json(receipts);val rows=receiptRows(j);val source=File(path);require(source.isFile)
        val digest=hash(source)+":"+page.coerceAtLeast(0)
        val keys=listOf("seller","date","total","time","tax","currency","number","category","payment","net")
        val item=JSONObject();for(k in keys)item.put(k,(values[k] as? String).orEmpty().take(250))
        val r=JSONArray()
        for(raw in items.take(200)){
            val m=raw as? Map<*,*>?:continue
            val obj=JSONObject()
            for(k in listOf("name","quantity","unitPrice","amount"))obj.put(k,(m[k] as? String).orEmpty().take(200))
            if(obj.optString("name").isNotBlank())r.put(obj)
        }
        item.put("items",r);item.put("hash",digest);item.put("id",UUID.randomUUID().toString());item.put("saved",System.currentTimeMillis())
        val currency=SmartRulesV669.currency(item.optString("currency"))
        val total=SmartRulesV669.amount(item.optString("total"))
        // Exact file match can be corrected; matching invoice IDs are reported, not silently merged.
        var existing=-1
        var possibleDuplicate=false
        for(i in 0 until rows.length()){
            val old=rows.getJSONObject(i)
            if(old.optString("hash")==digest){existing=i;possibleDuplicate=possibleDuplicate||old.optBoolean("possibleDuplicate");continue}
            if(item.optString("number").isNotBlank()&&old.optString("number")==item.optString("number")&&item.optString("seller").isNotBlank()&&old.optString("seller").equals(item.optString("seller"),true))possibleDuplicate=true
            if(total!=null&&currency.isNotBlank()&&item.optString("date").isNotBlank()&&item.optString("seller").isNotBlank()&&old.optString("seller").equals(item.optString("seller"),true)&&old.optString("date")==item.optString("date")&&SmartRulesV669.currency(old.optString("currency"))==currency&&SmartRulesV669.amount(old.optString("total"))==total)possibleDuplicate=true
        }
        val duplicate=existing>=0||possibleDuplicate
        if(existing>=0){item.put("id",rows.getJSONObject(existing).getString("id"));rows.put(existing,item)}
        else{
            require(rows.length()<2000){"Receipt archive full (2000). Export and remove records."}
            rows.put(item)
        }
        item.put("possibleDuplicate",possibleDuplicate)
        j.put("rows",rows);write(receipts,j)
        return mapOf("duplicate" to duplicate,"id" to item.getString("id"))
    }
    fun receipts():List<Map<String,Any>>{
        val r=receiptRows(json(receipts));return (0 until r.length()).map{asMap(r.getJSONObject(it)).filterKeys{k->k!="hash"}}.reversed()
    }
    fun deleteReceipt(id:String){
        val r=receiptRows(json(receipts));val out=JSONArray()
        for(i in 0 until r.length())if(r.getJSONObject(i).optString("id")!=id)out.put(r.getJSONObject(i))
        write(receipts,JSONObject().put("rows",out))
    }
    fun receiptReport(format:String,language:String):String{
        val rows=receiptRows(json(receipts));val header=when(language){
            "de"->listOf("Händler","Datum","Summe","Währung","Steuer","Netto","Kategorie","Rechnungsnummer","Prüfen")
            "en"->listOf("Merchant","Date","Total","Currency","Tax","Net","Category","Invoice number","Review")
            else->listOf("Satıcı","Tarih","Toplam","Para birimi","Vergi","Net","Kategori","Fatura numarası","Kontrol")
        }
        val table=mutableListOf<List<String>>(header)
        val products=mutableListOf<List<String>>(listOf("Receipt ID","Item","Quantity","Unit price","Amount","Currency"))
        for(i in 0 until rows.length()){
            val e=rows.getJSONObject(i)
            table.add(listOf("seller","date","total","currency","tax","net","category","number").map{e.optString(it)}+(if(e.optBoolean("possibleDuplicate"))"?" else ""))
            val items=e.optJSONArray("items")?:JSONArray()
            for(k in 0 until items.length()){val q=items.getJSONObject(k);products.add(listOf(e.optString("id"),q.optString("name"),q.optString("quantity"),q.optString("unitPrice"),q.optString("amount"),e.optString("currency")))}
        }
        if(format=="pdf"){
            val title=when(language){"de"->"Belegarchiv";"en"->"Receipt archive";else->"Fiş arşivi"}
            val body=table.drop(1).joinToString("\n\n"){row->header.zip(row).joinToString("\n"){(h,v)->"$h: $v"}}
            return PdfToolsV45(context,decode).run(mapOf("operation" to "create","title" to title,"body" to body,"size" to 10,"numbers" to true))["path"] as String
        }
        val dir=exportDir()
        val out=File(dir,if(format=="xlsx")"receipt-archive.xlsx" else "receipt-archive.csv")
        if(format=="xlsx")OfficeDocuments.xlsx(out,listOf(table,products),false)
        else out.writeText("\uFEFF"+table.joinToString("\r\n"){line->line.joinToString(";"){ProRulesV65.csv(it)}}+"\r\n",Charsets.UTF_8)
        return out.absolutePath
    }

    private val templates get()=File(root,"templates.json")
    private val validStages=setOf("blank","ocr","compress","pdfa","txt")
    private fun stages(raw:List<*>):List<String>{
        val s=raw.map{it as? String?:error("Invalid stage")}
        require(s.isNotEmpty()&&s.size<=5&&s.distinct().size==s.size&&s.all{it in validStages}&&("txt" !in s||s.last()=="txt"))
        return s
    }
    fun templates():List<Map<String,Any>> {
        val a=json(templates).optJSONArray("rows")?:JSONArray();return (0 until a.length()).map{asMap(a.getJSONObject(it))}
    }
    fun saveTemplate(name:String,raw:List<*>):Boolean{
        val s=stages(raw);val clean=SmartRulesV669.cleanName(name)
        val a=JSONArray();for(t in templates())if(t["name"]!=clean)a.put(JSONObject(t))
        require(a.length()<30);a.put(JSONObject().put("name",clean).put("stages",JSONArray(s)))
        write(templates,JSONObject().put("rows",a));return true
    }
    private fun jobDir(id:String):File{
        require(id.matches(Regex("[a-f0-9-]{36}")))
        val d=File(root,"jobs/$id");require(d.isDirectory);return d
    }
    fun jobs():List<Map<String,Any>> = File(root,"jobs").listFiles()?.filter{it.isDirectory}?.mapNotNull{d->
        val f=File(d,"state.json");if(!f.exists()&&!File(f.path+".bak").exists())null else asMap(json(f))
    }?.sortedByDescending{(it["created"] as? Number)?.toLong()?:0L}?:emptyList()
    fun prepare(path:String,raw:List<*>,name:String):Map<String,Any>{
        val list=stages(raw);open(path,true).close()
        require(jobs().size<30){"Archive full. Remove old workflow copies."}
        val id=UUID.randomUUID().toString()
        val dir=File(root,"jobs/$id").apply{check(mkdirs())}
        try{
            val src=File(dir,"00-original.pdf");PdfEditorV50Rules.copyVerified(File(path),src)
            val state=JSONObject().put("id",id).put("name",SmartRulesV669.cleanName(name.removeSuffix(".pdf"))).put("created",System.currentTimeMillis()).put("stages",JSONArray(list)).put("next",0).put("versions",JSONArray().put(src.name)).put("complete",false)
            write(File(dir,"state.json"),state)
            return asMap(state)
        }catch(e:Exception){dir.deleteRecursively();throw e}
    }
    fun resume(id:String):Map<String,Any>{
        val dir=jobDir(id);val journal=File(dir,"state.json");val j=json(journal)
        val list=stages((0 until j.getJSONArray("stages").length()).map{j.getJSONArray("stages").getString(it)})
        val versions=j.getJSONArray("versions")
        var next=j.getInt("next")
        require(next in 0..list.size&&versions.length()==next+1)
        while(next<list.size){
            OperationProgressV64.units(next,list.size)
            val stage=list[next];val input=File(dir,versions.getString(next))
            require(input.isFile&&input.length()>0)
            val path=when(stage){
                "blank"->{val pages=blankPages(input.absolutePath);if(pages.isEmpty())input.absolutePath else removeBlank(input.absolutePath,pages)}
                "compress"->PdfToolsV42(context).compress(input.absolutePath,"workflow.pdf","medium")["path"] as String
                else->PdfToolsV45(context,decode).run(mapOf("operation" to stage,"path" to input.absolutePath,"name" to "workflow","mode" to "auto","searchable" to false))["path"] as String
            }
            val file=File(dir,"%02d-%s.%s".format(next+1,stage,if(stage=="txt")"txt" else "pdf"))
            val partial=File(dir,"stage.part");partial.delete()
            try{
                require(File(path).isFile&&File(path).length()>0)
                PdfEditorV50Rules.copyVerified(File(path),partial)
                if(stage!="txt")open(partial.absolutePath).close()
                if(file.exists())check(file.delete())
                check(partial.renameTo(file))
                versions.put(file.name);next++
                j.put("next",next).put("versions",versions).put("complete",next==list.size);write(journal,j)
            }finally{partial.delete();if(path!=input.absolutePath)File(path).delete()}
        }
        return asMap(j)
    }
    fun version(id:String,index:Int):String{
        val dir=jobDir(id);val j=json(File(dir,"state.json"));val list=j.getJSONArray("versions");require(index in 0 until list.length())
        val source=File(dir,list.getString(index));require(source.canonicalFile.parentFile==dir.canonicalFile&&source.isFile)
        val out=File(exportDir(),SmartRulesV669.cleanName(j.optString("name"))+"-"+source.name)
        PdfEditorV50Rules.copyVerified(source,out);return out.absolutePath
    }
    fun deleteJob(id:String):Boolean=jobDir(id).deleteRecursively()
}
