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
import android.util.Base64
import androidx.heifwriter.HeifWriter
import com.tom_roush.pdfbox.text.PDFTextStripper
import java.io.ByteArrayOutputStream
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
    private fun readText(f:File,maxBytes:Long=4L*1024*1024):String{
        require(f.length()<=maxBytes){"Metin dosyası boyut sınırını aşıyor."}
        val bytes=f.readBytes()
        return when{
            bytes.size>=2&&bytes[0]==0xff.toByte()&&bytes[1]==0xfe.toByte()->String(bytes,Charsets.UTF_16LE).removePrefix("\uFEFF")
            bytes.size>=2&&bytes[0]==0xfe.toByte()&&bytes[1]==0xff.toByte()->String(bytes,Charsets.UTF_16BE).removePrefix("\uFEFF")
            else->String(bytes,Charsets.UTF_8).removePrefix("\uFEFF")
        }
    }
    @Suppress("DEPRECATION")
    private fun html(text:String):String{
        val safe=text.replace(Regex("(?is)<(script|style)[^>]*>.*?</\\1>"),"")
        return (if(Build.VERSION.SDK_INT>=24)Html.fromHtml(safe,Html.FROM_HTML_MODE_LEGACY)else Html.fromHtml(safe)).toString()
    }
    private fun svg(file:File):Bitmap{
        val xml=readText(file,16L*1024*1024)
        require(!Regex("(?i)<!DOCTYPE|<!ENTITY|(?:href|src)\\s*=\\s*[\"'](?!(?:#|data:image/png;base64,))").containsMatchIn(xml)){"Harici SVG kaynakları desteklenmiyor."}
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
            val counts=files.map{if(!vector&&TiffEngineV681.isTiff(it))TiffEngineV681.count(it)else 1}
            val total=counts.sum()
            require(total<=300){"TIFF/PDF: 1–300 sayfa."}
            var completed=0
            for((i,file) in files.withIndex()){
                val tiff=!vector&&TiffEngineV681.isTiff(file)
                for(index in 0 until counts[i]){
                val bmp=if(vector)svg(file)else if(tiff)TiffEngineV681.decode(file,index,2400)else bitmap(file)
                try{
                    val ratio=bmp.width.toFloat()/bmp.height
                    val box=if(paper=="a4")PDRectangle.A4 else if(ratio>=1)PDRectangle(842f,842f/ratio)else PDRectangle(842f*ratio,842f)
                    val page=PDPage(box);doc.addPage(page)
                    val scale=minOf(box.width/bmp.width,box.height/bmp.height)
                    val w=bmp.width*scale;val h=bmp.height*scale
                    val embedded=LosslessFactory.createFromImage(doc,bmp)
                    PDPageContentStream(doc,page).use{it.drawImage(embedded,(box.width-w)/2,(box.height-h)/2,w,h)}
                }finally{bmp.recycle()}
                OperationProgressV64.units(++completed,total)
                }
            }
            doc.save(out)
        }
        check(out.length()>0)
        return out.absolutePath
    }
    private fun pageCount(file:File):Int=ParcelFileDescriptor.open(file,ParcelFileDescriptor.MODE_READ_ONLY).use{fd->
        PdfRenderer(fd).use{r->r.pageCount.also{require(it in 1..300){"PDF 1–300 sayfa içermeli."}}}
    }
    private fun raster(file:File,bmp:Bitmap,format:String,quality:Int){
        when(format){
            "jpg","jpeg","png","webp"->{
                val codec=when(format){
                    "jpg","jpeg"->Bitmap.CompressFormat.JPEG
                    "png"->Bitmap.CompressFormat.PNG
                    else->Bitmap.CompressFormat.WEBP
                }
                file.outputStream().use{check(bmp.compress(codec,quality,it)){"Görsel kodlanamadı."}}
            }
            "bmp","gif"->{
                val pixels=IntArray(bmp.width*bmp.height)
                bmp.getPixels(pixels,0,bmp.width,0,0,bmp.width,bmp.height)
                if(format=="bmp")ReverseFormatsV661.bmp(file,bmp.width,bmp.height,pixels)
                else ReverseFormatsV661.gif(file,bmp.width,bmp.height,pixels)
            }
            "svg"->{
                val bytes=ByteArrayOutputStream()
                check(bmp.compress(Bitmap.CompressFormat.PNG,100,bytes))
                val encoded=Base64.encodeToString(bytes.toByteArray(),Base64.NO_WRAP)
                file.writeText("<svg xmlns=\"http://www.w3.org/2000/svg\" xmlns:xlink=\"http://www.w3.org/1999/xlink\" width=\"${bmp.width}\" height=\"${bmp.height}\" viewBox=\"0 0 ${bmp.width} ${bmp.height}\"><image width=\"${bmp.width}\" height=\"${bmp.height}\" xlink:href=\"data:image/png;base64,$encoded\"/></svg>")
            }
            "heic"->{
                require(Build.VERSION.SDK_INT>=28){"HEIC çıkışı Android 9 veya üzerini gerektirir."}
                try{
                    HeicExportV661.write(file,bmp,quality)
                }catch(e:Exception){throw IllegalStateException("Bu cihaz HEIC kodlamayı desteklemiyor veya kodlama başarısız oldu.",e)}
            }
            else->error("Bilinmeyen görsel formatı.")
        }
        check(file.isFile&&file.length()>0){"Çıktı dosyası oluşmadı."}
    }
    private fun pdfImages(files:List<File>,out:File,format:String,maxSide:Int,quality:Int):List<String>{
        val total=files.sumOf{pageCount(it)}
        require(total in 1..300){"Bir işlemde en fazla 300 sayfa dönüştürülebilir."}
        val paths=mutableListOf<String>();var done=0;var bytes=0L
        files.forEachIndexed{fIndex,file->
            ParcelFileDescriptor.open(file,ParcelFileDescriptor.MODE_READ_ONLY).use{fd->
                PdfRenderer(fd).use{r->
                    for(i in 0 until r.pageCount){
                        OperationProgressV64.units(done,total)
                        r.openPage(i).use{p->
                            val scale=maxSide.toDouble()/maxOf(p.width,p.height)
                            val w=(p.width*scale).roundToInt().coerceAtLeast(1);val h=(p.height*scale).roundToInt().coerceAtLeast(1)
                            val bmp=Bitmap.createBitmap(w,h,Bitmap.Config.ARGB_8888)
                            try{
                                bmp.eraseColor(Color.WHITE)
                                p.render(bmp,null,Matrix().apply{setScale(w.toFloat()/p.width,h.toFloat()/p.height)},PdfRenderer.Page.RENDER_MODE_FOR_PRINT)
                                val dst=File(out,"${fIndex+1}_${name(file)}_${i+1}.$format")
                                raster(dst,bmp,format,quality);bytes+=dst.length()
                                require(bytes<=512L*1024*1024){"Çıktı toplamı 512 MB sınırını aşıyor."}
                                paths.add(dst.absolutePath)
                            }finally{bmp.recycle()}
                        }
                        OperationProgressV64.units(++done,total)
                    }
                }
            }
        }
        return paths
    }
    private fun pdfTiff(files:List<File>,out:File,maxSide:Int):List<String>{
        val total=files.sumOf{pageCount(it)}
        require(total in 1..300){"TIFF: 1–300 sayfa."}
        var done=0;var completedBytes=0L
        return files.mapIndexed{index,file->
            val dst=File(out,"${index+1}_${name(file)}.tiff")
            ParcelFileDescriptor.open(file,ParcelFileDescriptor.MODE_READ_ONLY).use{fd->
                PdfRenderer(fd).use{renderer->
                    for(i in 0 until renderer.pageCount){
                        renderer.openPage(i).use{p->
                            val scale=maxSide.toDouble()/maxOf(p.width,p.height)
                            val w=(p.width*scale).roundToInt().coerceAtLeast(1);val h=(p.height*scale).roundToInt().coerceAtLeast(1)
                            val bmp=Bitmap.createBitmap(w,h,Bitmap.Config.ARGB_8888)
                            try{
                                bmp.eraseColor(Color.WHITE)
                                p.render(bmp,null,Matrix().apply{setScale(w.toFloat()/p.width,h.toFloat()/p.height)},PdfRenderer.Page.RENDER_MODE_FOR_PRINT)
                                TiffEngineV681.writePage(dst,i>0,bmp,w*72f/p.width,h*72f/p.height)
                                require(dst.length()+completedBytes<=512L*1024*1024){"TIFF çıktısı 512 MB sınırını aşıyor."}
                            }finally{bmp.recycle()}
                        }
                        OperationProgressV64.units(++done,total)
                    }
                }
            }
            check(dst.isFile&&dst.length()>0)
            completedBytes+=dst.length()
            dst.absolutePath
        }
    }
    private fun pdfDocuments(files:List<File>,out:File,format:String):List<String>{
        PDFBoxResourceLoader.init(context.applicationContext)
        val total=files.sumOf{pageCount(it)}
        require(total in 1..300){"Bir işlemde en fazla 300 sayfa dönüştürülebilir."}
        var done=0
        return files.mapIndexed{index,file->
            val pages=mutableListOf<String>();var chars=0
            PDDocument.load(file,MemoryUsageSetting.setupTempFileOnly().setTempDir(context.cacheDir)).use{doc->
                require(!doc.isEncrypted){"Önce belge kilidini açın."}
                require(doc.currentAccessPermission.canExtractContent()){"Belge metin çıkarmaya izin vermiyor."}
                for(i in 0 until doc.numberOfPages){
                    OperationProgressV64.units(done,total)
                    val value=PDFTextStripper().apply{sortByPosition=true;startPage=i+1;endPage=i+1}.getText(doc).trim()
                    chars+=value.length
                    require(chars<=500000){"PDF metni 500.000 karakter sınırını aşıyor."}
                    pages.add(value)
                    OperationProgressV64.units(++done,total)
                }
            }
            require(pages.any{it.isNotBlank()}){"PDF içinde seçilebilir metin yok. Önce mevcut OCR aracını kullanın."}
            val target=File(out,"${index+1}_${name(file)}.$format")
            ReverseFormatsV661.document(target,format,name(file),pages)
            check(target.length()>0)
            target.absolutePath
        }
    }
    fun run(args:Map<*,*>):List<String>{
        val paths=(args["paths"] as? List<*>)?.filterIsInstance<String>() ?: emptyList()
        require(paths.size in 1..100){"1–100 dosya seçin."}
        val files=paths.map{File(it).apply{require(isFile&&length() in 1L..209715200L){"Dosya okunamadı veya 200 MB sınırını aşıyor."}}}
        val kind=args["kind"] as? String ?: ""
        val out=dir()
        try{
            if(kind=="image"||kind=="svg")return listOf(imagePdf(files,args["paper"] as? String ?: "auto",kind=="svg",File(out,"Gorseller.pdf")))
            if(kind=="png"||kind.startsWith("out_")){
                val format=if(kind=="png")"png" else kind.removePrefix("out_")
                if(format=="tiff")return pdfTiff(files,out,(args["maxSide"] as? Number)?.toInt()?.coerceIn(800,2400)?:2200)
                if(format in setOf("jpg","jpeg","png","webp","bmp","gif","heic","svg")){
                    val side=(args["maxSide"] as? Number)?.toInt()?.coerceIn(800,2400)?:2200
                    val quality=(args["quality"] as? Number)?.toInt()?.coerceIn(50,100)?:90
                    return pdfImages(files,out,format,side,quality)
                }
                if(format in setOf("txt","csv","md","html","rtf","epub"))return pdfDocuments(files,out,format)
                error("Bilinmeyen çıkış formatı.")
            }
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

/** Isolate API-28 HEIF codec linkage; callers check SDK_INT before entering. */
@android.annotation.TargetApi(28)
private object HeicExportV661 {
    fun write(file:File,bmp:Bitmap,quality:Int){
        check(Build.VERSION.SDK_INT>=28)
        HeifWriter.Builder(file.absolutePath,bmp.width,bmp.height,HeifWriter.INPUT_MODE_BITMAP)
            .setQuality(quality).setMaxImages(1).build().use{writer->
                writer.start();writer.addBitmap(bmp);writer.stop(20000L)
            }
    }
}
