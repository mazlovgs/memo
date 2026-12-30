import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Color
import android.graphics.Matrix
import android.graphics.pdf.PdfRenderer
import android.os.ParcelFileDescriptor
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import com.tom_roush.pdfbox.android.PDFBoxResourceLoader
import com.tom_roush.pdfbox.pdmodel.PDDocument
import com.tom_roush.pdfbox.io.MemoryUsageSetting
import com.tom_roush.pdfbox.text.PDFTextStripper
import java.io.File
import java.io.FileOutputStream
import kotlin.math.*

/** Page-by-page local analysis; independent media is written to a private conversion directory. */
object OfficeConversionV688 {
    private fun richPage(bitmap:Bitmap, layout:OfficeDocuments.LayoutPage, source:TospikDocumentV688.Source, id:String, mediaDir:File):TospikDocumentV688.Page {
        val w=bitmap.width;val h=bitmap.height
        val fragments=layout.text.map{f->OfficeDocuments.PositionedText(f.text,f.x*w/layout.width,f.y*h/layout.height,f.w*w/layout.width,f.h*h/layout.height,f.size*h/layout.height,f.family,f.bold,f.italic)}
        val page=TospikDocumentV688.page(id,w.toDouble(),h.toDouble(),fragments,source,if(source==TospikDocumentV688.Source.NATIVE_PDF)"PDFBox" else "OCR composite (unattributed)")
        val pixels=IntArray(w*h);bitmap.getPixels(pixels,0,w,0,0,w,h)
        val styled=page.text.map{t->TospikDocumentV688.Text(t.id,t.value,t.box,t.font,t.size,PhotoRegionsV688.ink(pixels,w,h,t.box),t.bold,t.italic,t.underline,t.alignment,t.confidence,t.source,t.engine,t.order)}
        val photos=PhotoRegionsV688.detect(pixels,w,h,styled).mapIndexed{n,b->
            val crop=Bitmap.createBitmap(bitmap,b.x.toInt(),b.y.toInt(),b.width.toInt(),b.height.toInt())
            val name="${id}_image_${n+1}.jpg"
            try{FileOutputStream(File(mediaDir,name)).use{check(crop.compress(Bitmap.CompressFormat.JPEG,90,it))}}finally{if(crop!==bitmap)crop.recycle()}
            TospikDocumentV688.Media("${id}-img-${n+1}",b,name)
        }
        return TospikDocumentV688.Page(id,w.toDouble(),h.toDouble(),0,styled,photos)
    }
    fun fromImages(context:Context, imagePaths:List<String>,format:String):String = OfficeOcrV679.withSessionV688 {
        require(imagePaths.isNotEmpty()&&imagePaths.size<=100&&format in setOf("DOCX","XLSX"))
        val temp=File(context.cacheDir,"office688_${System.nanoTime()}").apply{check(mkdirs())}
        val target=File(File(context.cacheDir,"exports").apply{mkdirs()},"scan_${System.nanoTime()}.${format.lowercase()}")
        val recognizer=TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)
        val pages=mutableListOf<TospikDocumentV688.Page>();val grids=mutableListOf<TableGridV674.Grid?>();val rows=mutableListOf<List<List<String>>>()
        try{
            imagePaths.forEachIndexed{i,path->
                OperationProgressV64.stage(imagePaths.size+i*3,imagePaths.size*4,0,1)
                val bounds=BitmapFactory.Options().apply{inJustDecodeBounds=true};BitmapFactory.decodeFile(path,bounds);require(bounds.outWidth>0&&bounds.outHeight>0)
                var sample=1;while(maxOf(bounds.outWidth,bounds.outHeight)/sample>2600)sample*=2
                val bitmap=BitmapFactory.decodeFile(path,BitmapFactory.Options().apply{inSampleSize=sample;inPreferredConfig=Bitmap.Config.ARGB_8888})?:error("Görsel okunamadı.")
                try{
                    val vision=OcrRetryV678.read(recognizer,bitmap,60)
                    val words=OfficeOcrV679.words(context,bitmap,vision)
                    OperationProgressV64.stage(imagePaths.size+i*3+2,imagePaths.size*4,0,1)
                    if(format=="DOCX")pages.add(richPage(bitmap,OfficeOcrV679.layout(bitmap,vision,words),TospikDocumentV688.Source.OCR,"p${i+1}",temp))
                    else{
                        val scale=842.0/maxOf(bitmap.width,bitmap.height);val grid=PdfLayoutV669.grid(bitmap,(bitmap.width*scale).roundToInt(),(bitmap.height*scale).roundToInt(),words,context,"auto")
                        grids.add(grid);rows.add(if(grid==null)DocumentEngineV685.safeRows(words)else emptyList())
                    }
                }finally{bitmap.recycle()}
                OperationProgressV64.stage(imagePaths.size+(i+1)*3,imagePaths.size*4,0,1)
            }
            if(format=="DOCX"){
                require(pages.any{it.text.isNotEmpty()}){"Düzenlenebilir metin bulunamadı."};RichDocxV688.write(target,pages,temp)
            }else{
                require(grids.any{it!=null}||rows.any{it.isNotEmpty()}){"Düzenlenebilir hücre bulunamadı."};OfficeDocuments.xlsxLayout(target,grids,rows,false,false)
            }
            require(target.isFile&&target.length()>0);target.absolutePath
        }catch(e:Exception){target.delete();throw e}catch(e:OutOfMemoryError){target.delete();throw e}finally{recognizer.close();temp.deleteRecursively()}
    }
    fun pdfToRich(context:Context,source:File,target:File):String = OfficeOcrV679.withSessionV688 {
        val temp=File(context.cacheDir,"office688_${System.nanoTime()}").apply{check(mkdirs())}
        val pages=mutableListOf<TospikDocumentV688.Page>();val recognizer=TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)
        PDFBoxResourceLoader.init(context.applicationContext)
        try{
            PDDocument.load(source,MemoryUsageSetting.setupTempFileOnly().setTempDir(context.cacheDir)).use{doc->
                require(doc.currentAccessPermission.canExtractContent()){"Belge metin çıkarmaya izin vermiyor."}
                ParcelFileDescriptor.open(source,ParcelFileDescriptor.MODE_READ_ONLY).use{fd->PdfRenderer(fd).use{renderer->
                    require(renderer.pageCount in 1..100){"1–100 sayfa."}
                    for(i in 0 until renderer.pageCount)renderer.openPage(i).use{p->
                        OperationProgressV64.stage(i,renderer.pageCount,1,4)
                        val scale=minOf(3f,2500f/maxOf(p.width,p.height));val w=(p.width*scale).roundToInt().coerceAtLeast(1);val h=(p.height*scale).roundToInt().coerceAtLeast(1)
                        val bitmap=Bitmap.createBitmap(w,h,Bitmap.Config.ARGB_8888)
                        try{
                            bitmap.eraseColor(Color.WHITE);p.render(bitmap,null,Matrix().apply{setScale(w.toFloat()/p.width,h.toFloat()/p.height)},PdfRenderer.Page.RENDER_MODE_FOR_PRINT)
                            val raw=PDFTextStripper().apply{setSortByPosition(true);startPage=i+1;endPage=i+1}.getText(doc).trim()
                            val layout:OfficeDocuments.LayoutPage;val sourceKind:TospikDocumentV688.Source
                            if(raw.isNotBlank()){
                                layout=PdfLayoutV669.page(doc,i,true);sourceKind=TospikDocumentV688.Source.NATIVE_PDF
                                require(layout.text.isNotEmpty()&&DocumentEngineV685.sameText(raw,layout.text.map{it.text})){"Bu sayfanın özgün metin yerleşimi desteklenmiyor. Görünümü koru veya düzenlenebilir metin modunu kullanın."}
                            }else{
                                val vision=OcrRetryV678.read(recognizer,bitmap,60);layout=OfficeOcrV679.layout(bitmap,vision,OfficeOcrV679.words(context,bitmap,vision));sourceKind=TospikDocumentV688.Source.OCR
                            }
                            OperationProgressV64.stage(i,renderer.pageCount,3,4)
                            pages.add(richPage(bitmap,layout,sourceKind,"p${i+1}",temp))
                        }finally{bitmap.recycle()}
                        OperationProgressV64.stage(i+1,renderer.pageCount,0,4)
                    }
                }}
            }
            require(pages.any{it.text.isNotEmpty()}){"Düzenlenebilir metin bulunamadı."};RichDocxV688.write(target,pages,temp);target.absolutePath
        }catch(e:Exception){target.delete();throw e}catch(e:OutOfMemoryError){target.delete();throw e}finally{recognizer.close();temp.deleteRecursively()}
    }
}
