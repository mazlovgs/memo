import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Matrix as AndroidMatrix
import android.graphics.pdf.PdfRenderer
import android.os.ParcelFileDescriptor
import com.google.android.gms.tasks.Tasks
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.TextRecognizer
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import com.google.mlkit.vision.text.chinese.ChineseTextRecognizerOptions
import com.google.mlkit.vision.text.devanagari.DevanagariTextRecognizerOptions
import com.google.mlkit.vision.text.japanese.JapaneseTextRecognizerOptions
import com.google.mlkit.vision.text.korean.KoreanTextRecognizerOptions
import com.tom_roush.pdfbox.android.PDFBoxResourceLoader
import com.tom_roush.pdfbox.io.MemoryUsageSetting
import com.tom_roush.pdfbox.pdmodel.PDDocument
import com.tom_roush.pdfbox.pdmodel.PDPage
import com.tom_roush.pdfbox.pdmodel.PDPageContentStream
import com.tom_roush.pdfbox.pdmodel.common.PDRectangle
import com.tom_roush.pdfbox.pdmodel.common.PDMetadata
import com.tom_roush.pdfbox.pdmodel.font.PDType0Font
import com.tom_roush.pdfbox.pdmodel.graphics.color.PDOutputIntent
import com.tom_roush.pdfbox.pdmodel.graphics.image.JPEGFactory
import com.tom_roush.pdfbox.pdmodel.graphics.state.RenderingMode
import com.tom_roush.pdfbox.text.PDFTextStripper
import com.tom_roush.pdfbox.util.Matrix
import java.io.ByteArrayInputStream
import java.io.ByteArrayOutputStream
import java.io.File
import java.util.UUID
import java.util.concurrent.TimeUnit
import java.util.zip.ZipFile
import kotlin.math.*

class PdfToolsV45(private val context:Context,private val decode:(String,Int)->Bitmap){
    private fun Map<*,*>.str(k:String,d:String="")=this[k] as? String?:d
    private fun Map<*,*>.num(k:String,d:Int)=(this[k] as? Number)?.toInt()?:d
    private fun memory()=MemoryUsageSetting.setupTempFileOnly().setTempDir(context.cacheDir)
    private fun out(name:String,suffix:String,ext:String):File{
        val stem=name.substringBeforeLast('.').replace(Regex("[^\\p{L}\\p{N}_ -]"),"_").take(60).ifBlank{"Tospik"}
        return File(File(context.cacheDir,"exports").apply{mkdirs()},"${stem}_${suffix}_${UUID.randomUUID()}.$ext")
    }
    private fun font(doc:PDDocument,bold:Boolean=false):PDType0Font{
        val candidates=if(bold)listOf("/system/fonts/Roboto-Bold.ttf","/system/fonts/NotoSans-Bold.ttf","/system/fonts/Roboto-Regular.ttf","/system/fonts/NotoSans-Regular.ttf")
            else listOf("/system/fonts/Roboto-Regular.ttf","/system/fonts/NotoSans-Regular.ttf","/system/fonts/Roboto-Regular.otf")
        val file=candidates.map(::File).firstOrNull{it.isFile}?:error("Unicode yazı tipi bulunamadı.")
        return PDType0Font.load(doc,file)
    }
    private fun recognizer(script:String):TextRecognizer=when(script){
        "latin"->TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)
        "zh"->TextRecognition.getClient(ChineseTextRecognizerOptions.Builder().build())
        "hi"->TextRecognition.getClient(DevanagariTextRecognizerOptions.Builder().build())
        "ja"->TextRecognition.getClient(JapaneseTextRecognizerOptions.Builder().build())
        "ko"->TextRecognition.getClient(KoreanTextRecognizerOptions.Builder().build())
        else->error("Bu alfabe yerel OCR tarafından desteklenmiyor.")
    }
    private fun render(renderer:PdfRenderer,index:Int,maxSide:Int,action:(Bitmap,Int,Int)->Unit){
        renderer.openPage(index).use{page->
            val scale=maxSide.toFloat()/maxOf(page.width,page.height).coerceAtLeast(1)
            val w=(page.width*scale).roundToInt().coerceAtLeast(1);val h=(page.height*scale).roundToInt().coerceAtLeast(1)
            val bitmap=Bitmap.createBitmap(w,h,Bitmap.Config.ARGB_8888)
            try{bitmap.eraseColor(Color.WHITE);page.render(bitmap,null,AndroidMatrix().apply{setScale(w.toFloat()/page.width,h.toFloat()/page.height)},PdfRenderer.Page.RENDER_MODE_FOR_PRINT)
                action(bitmap,page.width,page.height)}finally{bitmap.recycle()}
        }
    }
    private fun jpeg(doc:PDDocument,bmp:Bitmap,quality:Int):com.tom_roush.pdfbox.pdmodel.graphics.image.PDImageXObject{
        val bytes=ByteArrayOutputStream()
        check(bmp.compress(Bitmap.CompressFormat.JPEG,quality,bytes)){"Görsel kodlanamadı."}
        return ByteArrayInputStream(bytes.toByteArray()).use{JPEGFactory.createFromStream(doc,it)}
    }
    private fun existing(doc:PDDocument,index:Int):String{
        val stripper=PDFTextStripper().apply{startPage=index+1;endPage=index+1;sortByPosition=true}
        return stripper.getText(doc).trim()
    }
    private fun pages(doc:PDDocument,args:Map<*,*>):Set<Int>{
        require(doc.numberOfPages>0){"PDF içinde sayfa yok."}
        val range=args.str("range").trim()
        return if(range.isEmpty())(0 until doc.numberOfPages).toSet()
        else PdfPagePlan.plan(doc.numberOfPages,"ranges",range,1,true,emptyList()).flatten().toSet()
    }
    private data class Layer(val lines:Int,val skipped:Int)
    private fun layer(doc:PDDocument,page:PDPage,f:PDType0Font,bmp:Bitmap,regions:List<OfficeDocuments.PositionedText>):Layer{
        val box=page.cropBox;val rot=PdfDisplayGeometry.rotation(page.rotation)
        val w=if(rot%180==0)box.width else box.height;val h=if(rot%180==0)box.height else box.width
        val sx=w/bmp.width;val sy=h/bmp.height
        val m=PdfDisplayGeometry.matrix(box.lowerLeftX,box.lowerLeftY,box.width,box.height,rot)
        var lines=0;var skipped=0
        PDPageContentStream(doc,page,PDPageContentStream.AppendMode.APPEND,true,true).use{cs->
            cs.saveGraphicsState();cs.transform(Matrix(m[0],m[1],m[2],m[3],m[4],m[5]))
            for(line in regions){
                val rect=DocumentOcrV680.rect(line)
                val text=line.text.trim()
                if(text.isEmpty()||rect.width()<=0||rect.height()<=0)continue
                val width=try{f.getStringWidth(text)/1000f}catch(_:Exception){skipped++;continue}
                if(width<=0){skipped++;continue}
                val size=(rect.height()*sy*.8f).coerceAtLeast(2f)
                cs.beginText();cs.setFont(f,size);cs.setRenderingMode(RenderingMode.NEITHER)
                cs.setHorizontalScaling((rect.width()*sx/(width*size)*100).coerceIn(5f,1000f))
                cs.newLineAtOffset(rect.left*sx,h-rect.bottom*sy+size*.15f);cs.showText(text);cs.endText();lines++
            }
            cs.restoreGraphicsState()
        }
        return Layer(lines,skipped)
    }
    private fun pdfOrTxt(args:Map<*,*>):Map<String,Any>{
        val op=args.str("operation");val source=File(args.str("path"))
        require(source.isFile&&source.length()>0){"PDF dosyası okunamadı."}
        val pdf=op=="ocr";val archive=op=="pdfa";val txt=op=="txt"
        val script=args.str("script","latin")
        val profile=args.str("profile","2b")
        require(!archive||profile in setOf("1b","2b","3b")){"Unsupported PDF/A profile"}
        require(!pdf||script=="latin"){"Aranabilir PDF için Latin modeli kullanılabilir. Diğer alfabeleri TXT aracında kullanın."}
        val target=out(args.str("name","Tospik"),if(pdf)"ocr" else if(archive)"pdfa_aday" else "metin",if(txt)"txt" else "pdf")
        var nativePages=0;var recognizedPages=0;var emptyPages=0;var skipped=0
        try{
            PDDocument.load(source,memory()).use{src->
                require(!src.isEncrypted){"Önce belge sahibi parolasıyla PDF kilidini açın."}
                if(!txt)require(src.signatureDictionaries.isEmpty()){"Dijital imzalı PDF'yi değiştirmek imzayı geçersiz kılabilir."}
                val selected=if(archive)(0 until src.numberOfPages).toSet() else pages(src,args)
                require(selected.isNotEmpty()){"PDF içinde sayfa yok."}
                val mode=args.str("mode","auto");val archiveText=archive&&args["searchable"]==true
                val model=if(archiveText)recognizer("latin") else if(!archive&&mode!="native")recognizer(script) else null
                val arch=if(archive)PDDocument(memory())else null
                try{
                    if(arch!=null){
                        arch.setVersion(if(profile=="1b")1.4f else 1.7f)
                        context.assets.open("tospik_srgb.icc").use{stream->
                            val intent=PDOutputIntent(arch,stream)
                            intent.setInfo("sRGB IEC61966-2.1");intent.setOutputCondition("sRGB IEC61966-2.1")
                            intent.setOutputConditionIdentifier("sRGB IEC61966-2.1");intent.setRegistryName("http://www.color.org")
                            arch.documentCatalog.addOutputIntent(intent)
                        }
                        val xmp="""<?xpacket begin="﻿" id="W5M0MpCehiHzreSzNTczkc9d"?>
                            <x:xmpmeta xmlns:x="adobe:ns:meta/"><rdf:RDF xmlns:rdf="http://www.w3.org/1999/02/22-rdf-syntax-ns#">
                            <rdf:Description rdf:about="" xmlns:pdfaid="http://www.aiim.org/pdfa/ns/id/"><pdfaid:part>${profile.first()}</pdfaid:part><pdfaid:conformance>B</pdfaid:conformance></rdf:Description>
                            </rdf:RDF></x:xmpmeta><?xpacket end="w"?>""".trimIndent()
                        val metadata=PDMetadata(arch);metadata.importXMPMetadata(xmp.toByteArray(Charsets.UTF_8));arch.documentCatalog.metadata=metadata
                    }
                    val f=if(pdf)font(src)else if(archiveText)font(arch!!)else null
                    val writer=if(txt)target.bufferedWriter(Charsets.UTF_8)else null
                    try{
                        ParcelFileDescriptor.open(source,ParcelFileDescriptor.MODE_READ_ONLY).use{pfd->
                            PdfRenderer(pfd).use{renderer->
                                require(renderer.pageCount==src.numberOfPages){"Sayfa sayısı doğrulanamadı."}
                                val maxSide=when(args.num("dpi",220)){150->1800;300->3500;else->2600}
                                for((completed,index) in selected.sorted().withIndex()){
                                    OperationProgressV64.units(completed,selected.size)
                                    if(archive){
                                        render(renderer,index,maxSide){bmp,w,h->
                                            val outputDoc=arch?:error("Arşiv PDF oluşturulamadı.")
                                            val page=PDPage(PDRectangle(w.toFloat(),h.toFloat()));outputDoc.addPage(page)
                                            val pic=jpeg(outputDoc,bmp,if(maxSide==1800)88 else 94)
                                            PDPageContentStream(outputDoc,page).use{it.drawImage(pic,0f,0f,w.toFloat(),h.toFloat())}
                                            if(archiveText){
                                                val vision=OcrRetryV678.read(model!!,bmp,90)
                                                val result=layer(outputDoc,page,f!!,bmp,DocumentOcrV680.fromVision(context,bmp,vision).lines)
                                                skipped+=result.skipped;if(result.lines>0)recognizedPages++ else emptyPages++
                                            }
                                        }
                                        continue
                                    }
                                    var text=if(mode=="force"&&txt)"" else existing(src,index)
                                    if(text.isNotBlank())nativePages++ else if(model!=null){
                                        render(renderer,index,maxSide){bmp,_,_->
                                            val vision=OcrRetryV678.read(model,bmp,90)
                                            val fused=DocumentOcrV680.fromVision(context,bmp,vision,script=="latin")
                                            text=fused.text.trim()
                                            if(pdf){
                                                val result=layer(src,src.getPage(index),f!!,bmp,fused.lines)
                                                skipped+=result.skipped;if(result.lines>0)recognizedPages++ else emptyPages++
                                            }else if(text.isNotBlank())recognizedPages++ else emptyPages++
                                        }
                                    }else emptyPages++
                                    if(writer!=null){
                                        if(args["headers"]!=false)writer.write("--- Sayfa ${index+1} ---\n")
                                        writer.write(text);writer.write("\n\n")
                                    }
                                }
                            }
                        }
                    }finally{writer?.close()}
                    OperationProgressV64.units(selected.size,selected.size)
                    if(!archive)require(nativePages+recognizedPages>0){"Seçilen sayfalarda okunabilir metin bulunamadı."}
                    if(pdf&&recognizedPages==0&&emptyPages==0&&skipped==0){
                        return mapOf("unchanged" to true,"nativePages" to nativePages,"ocrPages" to 0,"emptyPages" to 0,"skippedLines" to 0)
                    }
                    if(pdf&&recognizedPages==0)error("No new searchable text could be added.")
                    if(pdf)src.save(target)
                    if(archive)arch!!.save(target)
                    if(!txt)PDDocument.load(target,memory()).use{verified->
                        check(verified.numberOfPages==src.numberOfPages){"Sayfa sayısı değişti."}
                        if(archive){
                            // Structural preflight, not ISO certification.
                            check(!verified.isEncrypted&&verified.documentCatalog.metadata!=null&&verified.documentCatalog.outputIntents.isNotEmpty()){"PDF/A metadata or output intent missing"}
                            check(verified.version<=(if(profile=="1b")1.4f else 1.7f)){"PDF/A version mismatch"}
                            for(p in verified.pages){
                                val resources=p.resources?:error("Missing page resources")
                                for(name in resources.fontNames)check(resources.getFont(name).isEmbedded){"PDF/A font not embedded"}
                                check(p.annotations.isEmpty()){"Unexpected annotation in archive candidate"}
                            }
                        }
                    }
                }finally{model?.close();arch?.close()}
            }
            check(target.isFile&&target.length()>0){"Çıktı dosyası oluşmadı."}
            return mapOf("path" to target.absolutePath,"nativePages" to nativePages,"ocrPages" to recognizedPages,"emptyPages" to emptyPages,"skippedLines" to skipped,"archivePreflightV673" to archive)
        }catch(e:Exception){target.delete();throw e}
    }
    private fun create(args:Map<*,*>):Map<String,Any>{
        val word=args.str("operation")=="docx"
        val title=args.str("title");val body=args.str("body")
        val images=(args["images"]as? List<*>)?.filterIsInstance<String>()?:emptyList()
        require(body.isNotBlank()||title.isNotBlank()||(!word&&images.isNotEmpty())){"Metin veya fotoğraf ekleyin."}
        val paper=args.str("paper","A4");val landscape=args["landscape"]==true
        val margin=args.num("margin",36).coerceIn(18,72)
        val fs=args.num("size",14).coerceIn(8,32)
        val line=args.num("spacing",130).coerceIn(100,200)
        val align=args.str("align","left");val color=args.num("color",0x222222);val bold=args["bold"]==true;val numbers=args["numbers"]==true
        val target=out(title.ifBlank{"Tospik"},"belge",if(word)"docx"else "pdf")
        try{
            if(word){
                TextDocumentV45.docx(target,title,body,paper,landscape,margin,fs,line,align,color,bold,numbers)
                ZipFile(target).use{check(it.getEntry("word/document.xml")!=null){"Word doğrulanamadı."}}
            }else PDDocument(memory()).use{doc->
                val dim=TextDocumentV45.pageSize(paper,landscape);val w=dim[0];val h=dim[1]
                val f=font(doc,bold);val heading=font(doc,true)
                val available=w-margin*2;val footer=if(numbers)maxOf(margin.toFloat(),32f)else margin.toFloat()
                var cs:PDPageContentStream?=null;var y=0f
                fun finish(){cs?.close();cs=null}
                fun start(){
                    finish();val fresh=PDPage(PDRectangle(w,h));doc.addPage(fresh)
                    cs=PDPageContentStream(doc,fresh);y=h-margin
                    if(numbers){cs!!.beginText();cs!!.setFont(f,10f);val n=doc.numberOfPages.toString()
                        cs!!.newLineAtOffset((w-f.getStringWidth(n)/100f)/2,14f);cs!!.showText(n);cs!!.endText()}
                }
                fun put(text:String,face:PDType0Font,size:Float){
                    val leading=size*line/100f
                    val lines=TextDocumentV45.wrap(text,available){s->face.getStringWidth(s)/1000f*size}
                    for(row in lines){
                        if(cs==null||y-leading<footer)start()
                        val stream=cs!!
                        if(row.isNotEmpty()){
                            val width=face.getStringWidth(row)/1000f*size
                            val x=TextDocumentV45.alignment(align,margin.toFloat(),width,available)
                            stream.setNonStrokingColor(((color shr 16)and 255)/255f,((color shr 8)and 255)/255f,(color and 255)/255f)
                            stream.beginText();stream.setFont(face,size);stream.newLineAtOffset(x,y-size);stream.showText(row);stream.endText()
                        }
                        y-=leading
                    }
                }
                try{
                    if(body.isNotBlank()||title.isNotBlank()&&images.isEmpty()){
                        if(title.isNotBlank())put(title,heading,min(40,fs+8).toFloat())
                        if(body.isNotEmpty()){y-=fs*.5f;put(body,f,fs.toFloat())}
                    }
                    finish()
                    for(path in images){
                        require(File(path).isFile){"Görsel dosyası okunamadı."}
                        val bitmap=decode(path,3200)
                        try{
                            start()
                            val factor=min(available/bitmap.width,(h-margin-footer)/bitmap.height)
                            val iw=bitmap.width*factor;val ih=bitmap.height*factor
                            val opaque=if(bitmap.hasAlpha()) Bitmap.createBitmap(bitmap.width,bitmap.height,Bitmap.Config.ARGB_8888).apply{
                                val canvas=Canvas(this);canvas.drawColor(Color.WHITE);canvas.drawBitmap(bitmap,0f,0f,null)
                            }else bitmap
                            try{val pic=jpeg(doc,opaque,92);cs!!.drawImage(pic,(w-iw)/2,footer+(h-margin-footer-ih)/2,iw,ih)}
                            finally{if(opaque!==bitmap)opaque.recycle()}
                            finish()
                        }finally{bitmap.recycle()}
                    }
                    check(doc.numberOfPages>0){"Boş PDF oluşturulamaz."}
                    doc.save(target)
                    PDDocument.load(target,memory()).use{check(it.numberOfPages==doc.numberOfPages)}
                }finally{finish()}
            }
            return mapOf("path" to target.absolutePath)
        }catch(e:Exception){target.delete();throw e}
    }
    fun run(args:Map<*,*>):Map<String,Any>{
        PDFBoxResourceLoader.init(context.applicationContext)
        return when(args.str("operation")){
            "ocr","txt","pdfa"->pdfOrTxt(args)
            "create","docx"->create(args)
            else->error("Bilinmeyen işlem.")
        }
    }
}
