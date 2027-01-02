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
    private fun richPage(bitmap:Bitmap, layout:OfficeDocuments.LayoutPage, source:TospikDocumentV688.Source, id:String, mediaDir:File, quality:MutableList<IntArray>,styleSource:Bitmap?=null):TospikDocumentV688.Page {
        val w=bitmap.width;val h=bitmap.height
        val fragments=layout.text.map{f->OfficeDocuments.PositionedText(f.text,f.x*w/layout.width,f.y*h/layout.height,f.w*w/layout.width,f.h*h/layout.height,f.size*h/layout.height,f.family,f.bold,f.italic)}
        val page=TospikDocumentV688.page(id,w.toDouble(),h.toDouble(),fragments,source,if(source==TospikDocumentV688.Source.NATIVE_PDF)"PDFBox" else "OCR composite (unattributed)")
        val pixels=IntArray(w*h);bitmap.getPixels(pixels,0,w,0,0,w,h)
        OperationProgressV64.phase("regions")
        val analysis=ContentGuardV690.analyze(pixels,w,h,page.text)
        val guarded=analysis.result
        quality.add(intArrayOf(analysis.editableWords,analysis.retainedWords))
        android.util.Log.d("OfficeV690","region outcomes="+analysis.counts+" editableWords="+analysis.editableWords+" retainedWords="+analysis.retainedWords)
        val media=writeMedia(guarded,w,id,mediaDir)
        android.util.Log.d("OfficeV689","regions editable="+guarded.editable.size+" rasterRetained="+guarded.retained+" media="+media.size)
        // Refine OCR text only; native PDF font evidence stays authoritative.
        val editable=if(source==TospikDocumentV688.Source.OCR&&styleSource!=null&&styleSource.width==w&&styleSource.height==h)
            OfficeStyleV704.refine(styleSource,guarded.editable)else guarded.editable
        return TospikDocumentV688.Page(id,w.toDouble(),h.toDouble(),0,editable,media)
    }
    private fun writeMedia(guarded:ContentGuardV689.Result,w:Int,id:String,mediaDir:File):List<TospikDocumentV688.Media>{
        val media=mutableListOf<TospikDocumentV688.Media>()
        for((n,b) in (guarded.pictures+guarded.residual).withIndex()){
            OperationProgressV64.check()
            val x=b.x.toInt();val y=b.y.toInt();val bw=b.width.toInt();val bh=b.height.toInt()
            val crop=Bitmap.createBitmap(bw,bh,Bitmap.Config.ARGB_8888)
            val name="${id}_image_${n+1}.png"
            try{
                crop.setPixels(guarded.pixels,y*w+x,w,0,0,bw,bh)
                val f=File(mediaDir,name)
                FileOutputStream(f).use{check(crop.compress(Bitmap.CompressFormat.PNG,100,it))}
                if(f.length()>12L*1024*1024){
                    // Respect bounded media size; keep the picture rather than drop it.
                    f.delete()
                    val jpg="${id}_image_${n+1}.jpg"
                    FileOutputStream(File(mediaDir,jpg)).use{check(crop.compress(Bitmap.CompressFormat.JPEG,96,it))}
                    media.add(TospikDocumentV688.Media("${id}-img-${n+1}",b,jpg))
                }else media.add(TospikDocumentV688.Media("${id}-img-${n+1}",b,name))
            }finally{crop.recycle()}
        }
        return media
    }
    fun sourceView(bitmap:Bitmap,id:String,mediaDir:File,words:List<OfficeDocuments.PositionedText>):TospikDocumentV688.Page{
        val w=bitmap.width;val h=bitmap.height
        val model=TospikDocumentV688.page(id,w.toDouble(),h.toDouble(),words,TospikDocumentV688.Source.LAYOUT_INPUT,"layout-input")
        val pixels=IntArray(w*h);bitmap.getPixels(pixels,0,w,0,0,w,h)
        val proposals=PhotoRegionsV688.detect(pixels,w,h,emptyList())
        val original=ContentGuardV689.partition(pixels,w,h,proposals,emptyList(),model.text.size)
        return TospikDocumentV688.Page(id,model.width,model.height,0,emptyList(),writeMedia(original,w,id,mediaDir))
    }
    /** Excel-specific routing. Preserve the existing ruled table path when
     * the visual candidate is uncertain or the user selected a table engine. */
    data class ExcelPageV691(val grid:TableGridV674.Grid?,val picture:OfficeVisualXlsxV690.InlinePicture?)
    fun excelPageV691(context:Context,bitmap:Bitmap,pw:Int,ph:Int,words:List<OfficeDocuments.PositionedText>,engine:String,mediaDir:File,id:String,allowVisual:Boolean,allowPartial:Boolean=true):ExcelPageV691{
        if(words.isEmpty()||engine!="auto")return ExcelPageV691(PdfLayoutV669.grid(bitmap,pw,ph,words,context,engine),null)
        var raster=bitmap
        var items=words
        var pageW=pw;var pageH=ph
        val pixels=IntArray(bitmap.width*bitmap.height);bitmap.getPixels(pixels,0,bitmap.width,0,0,bitmap.width,bitmap.height)
        val frame=PageBoundsV691.detect(pixels,bitmap.width,bitmap.height,words)
        try{
            if(frame!=null){
                raster=Bitmap.createBitmap(bitmap,frame.left,frame.top,frame.width(),frame.height())
                items=frame.translate(words)
                pageW=(pw*frame.width().toDouble()/bitmap.width).roundToInt().coerceAtLeast(1)
                pageH=(ph*frame.height().toDouble()/bitmap.height).roundToInt().coerceAtLeast(1)
            }
            if(allowVisual&&mediaDir.listFiles().orEmpty().sumOf{it.length()}<80L*1024*1024){
                OperationProgressV64.check()
                val w=raster.width;val h=raster.height
                val layoutPixels=if(raster===bitmap)pixels else IntArray(w*h).also{raster.getPixels(it,0,w,0,0,w,h)}
                val plan=VisualLayoutV691.detect(layoutPixels,w,h,pageW.toDouble(),pageH.toDouble(),items)
                val closed=EngineManagerV688.acceptClosed(TableGridV674.detect(layoutPixels,w,h,pageW.toDouble(),pageH.toDouble(),items),items)
                if(plan!=null&&!closed){
                    val b=plan.picture;val crop=Bitmap.createBitmap(raster,b.x.toInt(),b.y.toInt(),b.width.toInt(),b.height.toInt())
                    var name="${id}_inline.png"
                    var f=File(mediaDir,name)
                    try{
                        FileOutputStream(f).use{check(crop.compress(Bitmap.CompressFormat.PNG,100,it))}
                        if(f.length()>12L*1024*1024){f.delete();name="${id}_inline.jpg";f=File(mediaDir,name);FileOutputStream(f).use{check(crop.compress(Bitmap.CompressFormat.JPEG,96,it))}}
                        if(f.length() in 1..(12L*1024*1024)){
                            val picture=OfficeVisualXlsxV690.InlinePicture(TospikDocumentV688.Media("${id}-inline",b,name),plan.pictureRow,b.x/w,b.width/w)
                            return ExcelPageV691(plan.grid,picture)
                        }
                    }finally{if(crop!==raster)crop.recycle()}
                    f.delete()
                }
                // Shared document region proposals also support pictures beside
                // text and independent pictures on several rows. Closed tables
                // keep their original, validated table path.
                if(!closed){
                    val general=VisualLayoutV692.detect(layoutPixels,w,h,pageW.toDouble(),pageH.toDouble(),items)
                    val possibleGuard=if(allowPartial)GuardedSheetV692.detect(layoutPixels,w,h,pageW.toDouble(),pageH.toDouble(),items,true) else null
                    // Prefer the less destructive guarded partition only when the
                    // general candidate leaves substantial visual texture uncovered.
                    val guarded=possibleGuard?.takeIf{general==null||VisualLayoutV692.losesTexture(layoutPixels,w,h,items,general,it.plan)}
                    if(guarded!=null)android.util.Log.d("OfficeV695","editable_areas="+guarded.editable+" retained_areas="+guarded.retained+" gates="+guarded.diagnostics)
                    val candidate=guarded?.plan?:general
                    if(candidate!=null){
                        val pictures=mutableListOf<OfficeVisualXlsxV690.InlinePicture>()
                        val created=mutableListOf<File>()
                        var complete=false
                        try{
                            for((index,placement) in candidate.pictures.withIndex()){
                                OperationProgressV64.check()
                                val b=placement.box
                                val crop=Bitmap.createBitmap(raster,b.x.toInt(),b.y.toInt(),b.width.toInt(),b.height.toInt())
                                val name="${id}_region_${index+1}.png"
                                val f=File(mediaDir,name);created.add(f)
                                try{FileOutputStream(f).use{check(crop.compress(Bitmap.CompressFormat.PNG,100,it))}}finally{if(crop!==raster)crop.recycle()}
                                if(f.length() !in 1..(12L*1024*1024)||mediaDir.listFiles().orEmpty().sumOf{it.length()}>80L*1024*1024)break
                                pictures.add(OfficeVisualXlsxV690.InlinePicture(TospikDocumentV688.Media("${id}-region-${index+1}",b,name),placement.row,placement.endRow,b.x/w,b.width/w,emptyList()))
                            }
                            if(pictures.size==candidate.pictures.size&&pictures.isNotEmpty()){
                                val first=pictures.first()
                                complete=true
                                return ExcelPageV691(candidate.grid,OfficeVisualXlsxV690.InlinePicture(first.media,first.row,first.endRow,first.leftFraction,first.widthFraction,pictures.drop(1),guarded?.editable?:-1,guarded?.retained?:-1))
                            }
                        }finally{if(!complete)created.forEach{it.delete()}}
                    }
                }
            }
            OperationProgressV64.check()
            val grid=PdfLayoutV669.grid(raster,pageW,pageH,items,context,engine)
            val visualForm=grid!=null&&grid.rows()<=80&&grid.cols()<=30&&!EngineManagerV688.closed(grid)&&TospikEngineManagerV686.ruleLength(grid)>0
            return ExcelPageV691(if(grid!=null&&(visualForm||frame!=null&&!EngineManagerV688.closed(grid)))TableGridV674.Grid(grid.x,grid.y,grid.sx,grid.sy,grid.cells,true)else grid,null)
        }finally{if(raster!==bitmap)raster.recycle()}
    }
    fun fromImages(context:Context, imagePaths:List<String>,format:String,visualPaths:List<String> = imagePaths):String = OfficeOcrV679.withSessionV688 {
        require(visualPaths.size==imagePaths.size&&imagePaths.isNotEmpty()&&imagePaths.size<=100&&format in setOf("DOCX","XLSX","PPTX"))
        require(format!="PPTX"||imagePaths.size<=50){"En fazla 50 slayt."}
        val temp=File(context.cacheDir,"office688_${System.nanoTime()}").apply{check(mkdirs())}
        val target=File(File(context.cacheDir,"exports").apply{mkdirs()},"scan_${System.nanoTime()}.${format.lowercase()}")
        val recognizer=TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)
        val pages=mutableListOf<TospikDocumentV688.Page>();val quality=mutableListOf<IntArray>();val views=mutableListOf<TospikDocumentV688.Page>();val grids=mutableListOf<TableGridV674.Grid?>();val inlinePictures=mutableListOf<OfficeVisualXlsxV690.InlinePicture?>();val rows=mutableListOf<List<List<String>>>()
        try{
            imagePaths.forEachIndexed{i,path->
                OperationProgressV64.stage(imagePaths.size*2+i*3,imagePaths.size*5,0,1)
                val bounds=BitmapFactory.Options().apply{inJustDecodeBounds=true};BitmapFactory.decodeFile(path,bounds);require(bounds.outWidth>0&&bounds.outHeight>0)
                var sample=1;while(maxOf(bounds.outWidth,bounds.outHeight)/sample>2600)sample*=2
                val bitmap=BitmapFactory.decodeFile(path,BitmapFactory.Options().apply{inSampleSize=sample;inPreferredConfig=Bitmap.Config.ARGB_8888})?:error("Görsel okunamadı.")
                try{
                    OperationProgressV64.phase("ocr")
                    val vision=OcrRetryV678.read(recognizer,bitmap,60)
                    val words=OfficeOcrV679.words(context,bitmap,vision,fastIfReliable=false)
                    OperationProgressV64.stage(imagePaths.size*2+i*3+2,imagePaths.size*5,0,1)
                    val visual=if(visualPaths[i]==path)bitmap else BitmapFactory.decodeFile(visualPaths[i],BitmapFactory.Options().apply{inSampleSize=sample;inPreferredConfig=Bitmap.Config.ARGB_8888})?:error("Visual source unavailable")
                    try{
                        require(visual.width==bitmap.width&&visual.height==bitmap.height){"OCR/source geometry mismatch"}
                        if(format=="DOCX"||format=="PPTX")pages.add(richPage(visual,OfficeOcrV679.layout(bitmap,vision,words),TospikDocumentV688.Source.OCR,"p${i+1}",temp,quality,bitmap))
                        else{
                            OperationProgressV64.phase("layout")
                            val scale=842.0/maxOf(visual.width,visual.height)
                            val page=excelPageV691(context,visual,(visual.width*scale).roundToInt(),(visual.height*scale).roundToInt(),words,"auto",temp,"sheet${i+1}",true)
                            OfficeStyleV704.refineGridV716(bitmap,page.grid,words)
                            if(imagePaths.size<=20&&temp.listFiles().orEmpty().sumOf{it.length()}<80L*1024*1024)views.add(sourceView(visual,"source${i+1}",temp,words))
                            grids.add(page.grid);inlinePictures.add(page.picture);rows.add(if(page.grid==null)DocumentEngineV685.safeRows(words)else emptyList())
                        }
                    }finally{if(visual!==bitmap)visual.recycle()}
                }finally{bitmap.recycle()}
                OperationProgressV64.stage(imagePaths.size*2+(i+1)*3,imagePaths.size*5,0,1)
            }
            OperationProgressV64.phase("export")
            if(format=="DOCX"){
                require(pages.any{it.text.isNotEmpty()}){"Güvenle düzenlenebilecek metin bulunamadı."};RichDocxV688.write(target,pages,temp,quality);OfficeQualityV689.verifyRich(target,pages)
            }else if(format=="PPTX"){
                OfficeDocuments.pptxRichV703(target,pages,temp)
            }else{
                require(grids.any{it!=null}||rows.any{it.isNotEmpty()}){"Düzenlenebilir hücre bulunamadı."};OfficeDocuments.xlsxLayout(target,grids,rows,false,false,if(views.size==imagePaths.size&&temp.listFiles().orEmpty().sumOf{it.length()}<=100L*1024*1024)views else emptyList(),temp,inlinePictures)
            }
            require(target.isFile&&target.length()>0);target.absolutePath
        }catch(e:Exception){target.delete();throw e}catch(e:OutOfMemoryError){target.delete();throw e}finally{recognizer.close();temp.deleteRecursively()}
    }
    fun pdfToRich(context:Context,source:File,target:File,presentation:Boolean=false,range:String="",ocr:Boolean=true):String = OfficeOcrV679.withSessionV688 {
        val temp=File(context.cacheDir,"office688_${System.nanoTime()}").apply{check(mkdirs())}
        val pages=mutableListOf<TospikDocumentV688.Page>();val quality=mutableListOf<IntArray>();val recognizer=TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)
        PDFBoxResourceLoader.init(context.applicationContext)
        try{
            PDDocument.load(source,MemoryUsageSetting.setupTempFileOnly().setTempDir(context.cacheDir)).use{doc->
                require(doc.currentAccessPermission.canExtractContent()){"Belge metin çıkarmaya izin vermiyor."}
                ParcelFileDescriptor.open(source,ParcelFileDescriptor.MODE_READ_ONLY).use{fd->PdfRenderer(fd).use{renderer->
                    val selected=ConversionRulesV46.pages(renderer.pageCount,range)
                    require(selected.size in 1..(if(presentation)50 else 100)){"Page limit exceeded."}
                    for((index,i) in selected.withIndex())renderer.openPage(i).use{p->
                        OperationProgressV64.phase("source");OperationProgressV64.stage(index,selected.size,1,5)
                        val scale=minOf(3f,2500f/maxOf(p.width,p.height));val w=(p.width*scale).roundToInt().coerceAtLeast(1);val h=(p.height*scale).roundToInt().coerceAtLeast(1)
                        val bitmap=Bitmap.createBitmap(w,h,Bitmap.Config.ARGB_8888)
                        try{
                            bitmap.eraseColor(Color.WHITE);p.render(bitmap,null,Matrix().apply{setScale(w.toFloat()/p.width,h.toFloat()/p.height)},PdfRenderer.Page.RENDER_MODE_FOR_PRINT)
                            val raw=PDFTextStripper().apply{setSortByPosition(true);startPage=i+1;endPage=i+1}.getText(doc).trim()
                            val layout:OfficeDocuments.LayoutPage;val sourceKind:TospikDocumentV688.Source;val words:List<OfficeDocuments.PositionedText>
                            if(raw.isNotBlank()){
                                layout=PdfLayoutV669.page(doc,i,true);sourceKind=TospikDocumentV688.Source.NATIVE_PDF;words=PdfLayoutV669.gridGlyphs(doc,i,w,h)
                                require(layout.text.isNotEmpty()&&DocumentEngineV685.sameText(raw,layout.text.map{it.text})){"Bu sayfanın özgün metin yerleşimi güvenle dönüştürülemedi."}
                            }else{
                                OperationProgressV64.stage(index,selected.size,2,5)
                                if(ocr){OperationProgressV64.phase("ocr");val vision=OcrRetryV678.read(recognizer,bitmap,60);words=OfficeOcrV679.words(context,bitmap,vision,fastIfReliable=false);layout=OfficeOcrV679.layout(bitmap,vision,words)}
                                else {words=emptyList();layout=OfficeDocuments.LayoutPage(w.toDouble(),h.toDouble(),emptyList())}
                                sourceKind=TospikDocumentV688.Source.OCR
                            }
                            OperationProgressV64.stage(index,selected.size,3,5)
                            val form=if(!presentation&&words.isNotEmpty())PdfLayoutV669.openFormV697(doc,i,bitmap,p.width,p.height,words,sourceKind==TospikDocumentV688.Source.NATIVE_PDF)else null
                            val clean=if(form!=null)OpenFormLayoutV697.wordPage("p${i+1}",form,sourceKind==TospikDocumentV688.Source.NATIVE_PDF)else null
                            if(clean!=null&&DocumentEngineV685.sameText(words.joinToString(" "){it.text},clean.text.map{it.value})){
                                pages.add(clean);quality.add(intArrayOf(clean.text.sumOf{it.value.trim().split(Regex("\\s+")).size},0))
                            }else pages.add(richPage(bitmap,layout,sourceKind,"p${i+1}",temp,quality,if(sourceKind==TospikDocumentV688.Source.OCR)bitmap else null))
                        }finally{bitmap.recycle()}
                        OperationProgressV64.stage(index+1,selected.size,0,5)
                    }
                }}
            }
            require(pages.any{it.text.isNotEmpty()}){"Güvenle düzenlenebilecek metin bulunamadı."};OperationProgressV64.phase("export");if(presentation){OfficeDocuments.pptxRichV703(target,pages,temp);OfficeQualityV689.verifyPresentation(target,pages)}else{RichDocxV688.write(target,pages,temp,quality);OfficeQualityV689.verifyRich(target,pages)};target.absolutePath
        }catch(e:Exception){target.delete();throw e}catch(e:OutOfMemoryError){target.delete();throw e}finally{recognizer.close();temp.deleteRecursively()}
    }
}
