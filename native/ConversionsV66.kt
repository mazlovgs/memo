import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.ImageDecoder
import android.graphics.Matrix
import android.graphics.pdf.PdfRenderer
import android.os.Build
import android.os.ParcelFileDescriptor
import android.text.Html
import com.tom_roush.pdfbox.android.PDFBoxResourceLoader
import com.tom_roush.pdfbox.io.MemoryUsageSetting
import com.tom_roush.pdfbox.pdmodel.PDDocument
import com.tom_roush.pdfbox.pdmodel.PDPage
import com.tom_roush.pdfbox.pdmodel.PDPageContentStream
import com.tom_roush.pdfbox.pdmodel.common.PDRectangle
import com.tom_roush.pdfbox.pdmodel.graphics.image.LosslessFactory
import java.io.File
import java.util.UUID
import java.util.zip.ZipFile
import kotlin.math.roundToInt

class ConversionsV66(private val context:Context,private val decode:(String,Int)->Bitmap){
    private fun dir()=File(context.cacheDir,"exports/conversion_"+UUID.randomUUID()).apply{check(mkdirs())}
    private fun name(f:File)=f.nameWithoutExtension.replace(Regex("[^\\p{L}\\p{N}_ -]"),"_").take(70).ifBlank{"Tospik"}
    private fun bitmap(file:File):Bitmap{
        try{return decode(file.absolutePath,2400)}catch(e:Exception){
            if(Build.VERSION.SDK_INT>=28){
                return ImageDecoder.decodeBitmap(ImageDecoder.createSource(file)){decoder,info,_->
                    decoder.allocator=ImageDecoder.ALLOCATOR_SOFTWARE
                    val scale=minOf(1.0,2400.0/maxOf(info.size.width,info.size.height))
                    decoder.setTargetSize((info.size.width*scale).roundToInt().coerceAtLeast(1),(info.size.height*scale).roundToInt().coerceAtLeast(1))
                }
            }
            throw IllegalArgumentException("Bu görsel biçimi cihazda okunamadı: "+file.name,e)
        }
    }
    private fun readText(f:File):String{
        require(f.length()<=4L*1024*1024){"Metin dosyası 4 MB sınırını aşıyor."}
        val bytes=f.readBytes()
        return when{
            bytes.size>=2&&bytes[0]==0xff.toByte()&&bytes[1]==0xfe.toByte()->String(bytes,Charsets.UTF_16LE).removePrefix("\uFEFF")
            bytes.size>=2&&bytes[0]==0xfe.toByte()&&bytes[1]==0xff.toByte()->String(bytes,Charsets.UTF_16BE).removePrefix("\uFEFF")
            else->String(bytes,Charsets.UTF_8).removePrefix("\uFEFF")
        }
    }
    private fun html(text:String):String=Html.fromHtml(text.replace(Regex("(?is)<(script|style)[^>]*>.*?</\\1>"),""),Html.FROM_HTML_MODE_LEGACY).toString()
    private fun svg(file:File):Bitmap{
        val xml=readText(file)
        require(!Regex("(?i)<!DOCTYPE|<!ENTITY|(?:href|src)\\s*=\\s*[\"'](?!#)").containsMatchIn(xml)){"Harici SVG kaynakları desteklenmiyor."}
        val vector=com.caverock.androidsvg.SVG.getFromString(xml)
        val picture=vector.renderToPicture()
        require(picture.width>0&&picture.height>0){"SVG boyutu bulunamadı."}
        val scale=minOf(1.0,2400.0/maxOf(picture.width,picture.height))
        val bmp=Bitmap.createBitmap((picture.width*scale).roundToInt().coerceAtLeast(1),(picture.height*scale).roundToInt().coerceAtLeast(1),Bitmap.Config.ARGB_8888)
        return try{bmp.eraseColor(Color.WHITE);Canvas(bmp).apply{this.scale(scale.toFloat(),scale.toFloat());drawPicture(picture)};bmp}catch(e:Exception){bmp.recycle();throw e}
    }
    private fun imagePdf(files:List<File>,paper:String,vector:Boolean,out:File):String{
        PDFBoxResourceLoader.init(context.applicationContext)
        PDDocument(MemoryUsageSetting.setupTempFileOnly().setTempDir(context.cacheDir)).use{doc->
            for((i,file) in files.withIndex()){
                val bmp=if(vector)svg(file)else bitmap(file)
                try{
                    val ratio=bmp.width.toFloat()/bmp.height
                    val box=if(paper=="a4")PDRectangle.A4 else if(ratio>=1)PDRectangle(842f,842f/ratio)else PDRectangle(842f*ratio,842f)
                    val page=PDPage(box);doc.addPage(page)
                    val scale=minOf(box.width/bmp.width,box.height/bmp.height)
                    val w=bmp.width*scale;val h=bmp.height*scale
                    val embedded=LosslessFactory.createFromImage(doc,bmp)
                    PDPageContentStream(doc,page).use{it.drawImage(embedded,(box.width-w)/2,(box.height-h)/2,w,h)}
                }finally{bmp.recycle()}
                OperationProgressV64.units(i+1,files.size)
            }
            doc.save(out)
        }
        check(out.length()>0)
        return out.absolutePath
    }
    private fun png(files:List<File>,out:File):List<String>{
        val paths=mutableListOf<String>()
        files.forEachIndexed{fIndex,file->
            ParcelFileDescriptor.open(file,ParcelFileDescriptor.MODE_READ_ONLY).use{fd->
                PdfRenderer(fd).use{r->
                    require(r.pageCount in 1..300)
                    for(i in 0 until r.pageCount){
                        r.openPage(i).use{p->
                            val scale=2200.0/maxOf(p.width,p.height)
                            val w=(p.width*scale).roundToInt().coerceAtLeast(1);val h=(p.height*scale).roundToInt().coerceAtLeast(1)
                            val bmp=Bitmap.createBitmap(w,h,Bitmap.Config.ARGB_8888)
                            try{bmp.eraseColor(Color.WHITE);p.render(bmp,null,Matrix().apply{setScale(w.toFloat()/p.width,h.toFloat()/p.height)},PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY)
                                val dst=File(out,"${fIndex+1}_${name(file)}_${i+1}.png")
                                dst.outputStream().use{check(bmp.compress(Bitmap.CompressFormat.PNG,100,it))};paths.add(dst.absolutePath)
                            }finally{bmp.recycle()}
                        }
                    }
                }
            }
            OperationProgressV64.units(fIndex+1,files.size)
        }
        return paths
    }
    fun run(args:Map<*,*>):List<String>{
        val paths=(args["paths"] as? List<*>)?.filterIsInstance<String>() ?: emptyList()
        require(paths.size in 1..100){"1–100 dosya seçin."}
        val files=paths.map{File(it).apply{require(isFile&&length() in 1L..209715200L){"Dosya okunamadı veya 200 MB sınırını aşıyor."}}}
        val kind=args["kind"] as? String ?: ""
        val out=dir()
        try{
            if(kind=="image"||kind=="svg")return listOf(imagePdf(files,args["paper"] as? String ?: "auto",kind=="svg",File(out,"Gorseller.pdf")))
            if(kind=="png")return png(files,out)
            val converted=mutableListOf<String>()
            for((i,f) in files.withIndex()){
                val value=when(kind){
                    "text","csv"->readText(f)
                    "html"->html(readText(f))
                    "rtf"->ConversionRulesV66.rtfText(readText(f))
                    "epub"->ConversionRulesV66.epubText(f){html(it)}
                    else->error("Bilinmeyen dönüşüm.")
                }
                require(value.isNotBlank()&&value.length<=500000){"Metin boş veya 500.000 karakter sınırını aşıyor."}
                val r=PdfToolsV45(context,decode).run(mapOf("operation" to "create","name" to name(f),"title" to name(f),"body" to value))
                val p=File(r["path"] as String);val target=File(out,"${i+1}_${name(f)}.pdf")
                p.copyTo(target);p.delete();converted.add(target.absolutePath)
                OperationProgressV64.units(i+1,files.size)
            }
            return converted
        }catch(e:Exception){out.deleteRecursively();throw e}
    }
}
