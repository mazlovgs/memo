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
import com.tom_roush.pdfbox.text.TextPosition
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
            "JPG'e Dönüştür", "JPG'den Dönüştür", "Resmi Boyutlandır", "Resim Sıkıştır" -> images(tool,args)
            "PDF -> PowerPoint" -> listOf(writeChecked(out(name,"pptx")) { OfficeOcrV679.withSessionV688{pdfToPpt(source,it,args)} })
            "PDF -> Excel" -> listOf(writeChecked(out(name,"xlsx")) { TableModelV681.withConversionV684{OfficeOcrV679.withSessionV688{pdfToExcel(source,it,args)}} })
            "PowerPoint -> PDF" -> listOf(writeChecked(out(name,"pdf")) { pptToPdf(source,it,args) })
            "Excel -> PDF" -> listOf(writeChecked(out(name,"pdf")) { excelToPdf(source,it,args) })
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
        val sources=(args["inputs"] as? List<*>)?.mapNotNull{it as? Map<*,*>}
            ?.map{it.str("path") to it.str("name","Gorsel")}?.takeIf{it.isNotEmpty()}
            ?:listOf(args.str("path") to args.str("name","Gorsel"))
        val quality=args.num("quality",85).coerceIn(1,100)
        val maxSide=args.num("maxSide",4096).also{require(it in 1..4096){"En büyük kenar 1–4096 piksel olmalı."}}
        val outputs=mutableListOf<String>()
        try {
            sources.forEachIndexed { i,input ->
                val (p,name)=input
                val bounds=BitmapFactory.Options().apply{inJustDecodeBounds=true}
                BitmapFactory.decodeFile(p,bounds)
                require(bounds.outWidth>0&&bounds.outHeight>0){"Görsel okunamadı: $name"}
                val original=when(bounds.outMimeType){"image/png"->"png";"image/webp"->"webp";"image/jpeg"->"jpg";else->""}
                val jpg=tool=="JPG'e Dönüştür"
                val ext=when {
                    jpg -> "jpg"
                    tool=="JPG'den Dönüştür" -> if(args.str("format")=="WEBP")"webp" else "png"
                    args.str("format")=="JPG" -> "jpg"
                    args.str("format")=="PNG" -> "png"
                    args.str("format")=="WEBP" -> "webp"
                    else -> original.ifEmpty{"jpg"}
                }
                val format=when(ext){"png"->Bitmap.CompressFormat.PNG;"webp"->Bitmap.CompressFormat.WEBP;else->Bitmap.CompressFormat.JPEG}
                val output=out(name.substringBeforeLast('.')+"_"+(i+1),ext)
                outputs.add(writeChecked(output) { file ->
                    var bmp=decode(p,maxSide)
                    try {
                        if(tool=="Resmi Boyutlandır"){
                            val percent=args.num("resizePercent",100).coerceIn(10,200)
                            val byPercent=args.str("resizeMode")=="percent"
                            val sourceW=if((bmp.width>bmp.height)==(bounds.outWidth>bounds.outHeight))bounds.outWidth else bounds.outHeight
                            val sourceH=if(sourceW==bounds.outWidth)bounds.outHeight else bounds.outWidth
                            val percentDims=if(byPercent)WorkbenchRulesV680.percentSize(sourceW,sourceH,percent,args["allowUpscale"]==true)else null
                            val w=percentDims?.get(0)?:args.num("width",1200)
                            val h=percentDims?.get(1)?:args.num("height",1600)
                            require(w in 1..4096 && h in 1..4096){"Boyut 1–4096 piksel olmalı."}
                            val dims=if(byPercent)percentDims!! else ConversionRulesV46.size(bmp.width,bmp.height,w,h,args["keepAspect"]!=false,args["allowUpscale"]==true)
                            val nw=dims[0];val nh=dims[1]
                            val resized=Bitmap.createScaledBitmap(bmp,nw,nh,true)
                            if(resized!==bmp){bmp.recycle();bmp=resized}
                        }
                        if(ext=="jpg"&&bmp.hasAlpha()){
                            val white=Bitmap.createBitmap(bmp.width,bmp.height,Bitmap.Config.ARGB_8888)
                            Canvas(white).apply{drawColor(Color.WHITE);drawBitmap(bmp,0f,0f,null)}
                            bmp.recycle();bmp=white
                        }
                        FileOutputStream(file).use{check(bmp.compress(format,quality,it)){"Görsel yazılamadı."}}
                        val dpi=args.num("resizeDpi",0)
                        if(tool=="Resmi Boyutlandır"&&ext=="jpg"&&dpi in listOf(72,96,150,300)){
                            val exif=androidx.exifinterface.media.ExifInterface(file.absolutePath)
                            exif.setAttribute(androidx.exifinterface.media.ExifInterface.TAG_X_RESOLUTION,"$dpi/1")
                            exif.setAttribute(androidx.exifinterface.media.ExifInterface.TAG_Y_RESOLUTION,"$dpi/1")
                            exif.setAttribute(androidx.exifinterface.media.ExifInterface.TAG_RESOLUTION_UNIT,"2")
                            exif.saveAttributes()
                        }
                    }finally{bmp.recycle()}
                    if(tool=="Resim Sıkıştır"&&original==ext&&maxSide>=max(bounds.outWidth,bounds.outHeight)&&file.length()>=File(p).length()){
                        File(p).copyTo(file,overwrite=true)
                    }
                    val verify=BitmapFactory.Options().apply{inJustDecodeBounds=true}
                    BitmapFactory.decodeFile(file.path,verify)
                    check(verify.outWidth>0&&verify.outHeight>0){"Görsel çıktı okunamadı."}
                })
                OperationProgressV64.units(i+1,sources.size)
            }
            return outputs
        } catch(e:Exception){outputs.forEach{File(it).delete()};throw e}
    }
    private fun renderPdf(source:File, maxSide:Int=2200, range:String="", callback:(Int,Bitmap,Int,Int)->Unit) {
        ParcelFileDescriptor.open(source,ParcelFileDescriptor.MODE_READ_ONLY).use { fd ->
            PdfRenderer(fd).use { renderer ->
                val pages=ConversionRulesV46.pages(renderer.pageCount,range)
                for((index,i) in pages.withIndex()) renderer.openPage(i).use { page ->
                    val scale=maxSide.toFloat()/max(page.width,page.height)
                    val bmp=Bitmap.createBitmap(max(1,(page.width*scale).roundToInt()),max(1,(page.height*scale).roundToInt()),Bitmap.Config.ARGB_8888)
                    try { bmp.eraseColor(Color.WHITE);page.render(bmp,null,null,PdfRenderer.Page.RENDER_MODE_FOR_PRINT);callback(i,bmp,page.width,page.height) }
                    finally{bmp.recycle()}
                    OperationProgressV64.units(index+1,pages.size)
                }
            }
        }
    }
    private fun pdfToPpt(source:File,target:File,args:Map<*,*>){
        val range=args.str("range")
        val wide=args["wide"]==true
        if(args["editable"]!=false){
            val selected=mutableListOf<Int>()
            val pages=mutableListOf<OfficeDocuments.LayoutPage>()
            val tableMode=args["editableTables"]==true
            if(!tableMode){OfficeConversionV688.pdfToRich(context,source,target,true,range,args["ocr"]!=false);return}
            if(tableMode){
                val recognizer=if(args["ocr"]!=false)TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)else null
                try{
                    PDDocument.load(source,MemoryUsageSetting.setupTempFileOnly().setTempDir(context.cacheDir)).use{doc->
                        selected.addAll(ConversionRulesV46.pages(doc.numberOfPages,range))
                        require(selected.size<=300){"1–300 pages."}
                        require(doc.currentAccessPermission.canExtractContent()){"Belge metin çıkarmaya izin vermiyor."}
                        for(i in selected)pages.add(PdfLayoutV669.page(doc,i))
                        renderPdf(source,2500,range){i,bmp,w,h->
                            val index=selected.indexOf(i)
                            if(index>=0){
                                val nativeWords=PdfLayoutV669.gridGlyphs(doc,i,bmp.width,bmp.height)
                                var words=nativeWords
                                if(pages[index].text.isEmpty()&&nativeWords.isEmpty()&&recognizer!=null){
                                    val vision=OcrRetryV678.read(recognizer,bmp,60)
                                    words=OfficeOcrV679.words(context,bmp,vision)
                                    val layout=OfficeOcrV679.layout(bmp,vision,words)
                                    pages[index]=layout
                                }
                                val grid=PdfLayoutV669.grid(bmp,w,h,words,context,"ppt")
                                if(grid!=null&&grid.rows()<=100&&grid.cols()<=40&&grid.rows()*grid.cols()<=2500){
                                    val layout=pages[index]
                                    // OCR fallback LayoutPage may be in pixel space; grid uses PDF points.
                                    val fallback=if(layout.width==w.toDouble()&&layout.height==h.toDouble())layout.text else
                                        layout.text.map{f->OfficeDocuments.PositionedText(f.text,f.x*w/layout.width,f.y*h/layout.height,f.w*w/layout.width,f.h*h/layout.height,f.size*h/layout.height,f.family,f.bold,f.italic)}
                                    pages[index]=OfficeDocuments.LayoutPage(w.toDouble(),h.toDouble(),fallback,grid)
                                }
                            }
                        }
                    }
                }finally{recognizer?.close()}
            }else{
            PDDocument.load(source,MemoryUsageSetting.setupTempFileOnly().setTempDir(context.cacheDir)).use{doc->
                require(doc.currentAccessPermission.canExtractContent()){"Belge metin çıkarmaya izin vermiyor."}
                selected.addAll(ConversionRulesV46.pages(doc.numberOfPages,range))
                require(selected.size<=300){"1–300 pages."}
                for(i in selected)pages.add(PdfLayoutV669.page(doc,i))
            }
            val missing=selected.filterIndexed{idx,_->pages[idx].text.isEmpty()}
            if(missing.isNotEmpty()&&args["ocr"]!=false){
                val recognizer=TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)
                try{
                    renderPdf(source,2500,missing.joinToString(","){(it+1).toString()}){i,bmp,_,_->
                        val vision=OcrRetryV678.read(recognizer,bmp,60)
                        pages[selected.indexOf(i)]=OfficeOcrV679.layout(bmp,vision,OfficeOcrV679.words(context,bmp,vision))
                    }
                }finally{recognizer.close()}
            }
            }
            require(pages.any{it.text.isNotEmpty()||it.editableTable!=null}){"PDF içinde okunabilir metin bulunamadı."}
            OfficeDocuments.pptxPositioned(target,pages,wide)
            return
        }
        val tmp=File(context.cacheDir,"ppt_${System.nanoTime()}").apply{mkdirs()}
        val files=mutableListOf<File>();val dims=mutableListOf<IntArray>()
        try {
            renderPdf(source,args.num("maxSide",2200).coerceIn(800,3000),range){i,bmp,_,_->
                val image=File(tmp,"page_$i.jpg");FileOutputStream(image).use{check(bmp.compress(Bitmap.CompressFormat.JPEG,92,it))}
                files.add(image);dims.add(intArrayOf(bmp.width,bmp.height))
            }
            OfficeDocuments.pptx(target,files,dims,wide)
        }finally{tmp.deleteRecursively()}
    }
    private fun pdfToExcel(source:File,target:File,args:Map<*,*>) {
        if(args["table"]==false||args["gridLayout"]==false){
            val sheets=extractPages(source,args,args["table"]!=false)
            require(sheets.any{it.isNotEmpty()}){"PDF içinde okunabilir metin bulunamadı."}
            OfficeDocuments.xlsx(target,if(args["singleSheet"]==true)listOf(sheets.flatMap{it})else sheets,args["numericCells"]==true)
            return
        }
        val grids=mutableListOf<TableGridV674.Grid?>()
        val views=mutableListOf<TospikDocumentV688.Page>()
        val inlinePictures=mutableListOf<OfficeVisualXlsxV690.InlinePicture?>()
        val visualTemp=File(context.cacheDir,"xlsx_source_${System.nanoTime()}").apply{check(mkdirs())}
        val sheets=mutableListOf<List<List<String>>>()
        val recognizer=if(args["ocr"]!=false)TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)else null
        try{
            PDDocument.load(source,MemoryUsageSetting.setupTempFileOnly().setTempDir(context.cacheDir)).use{doc->
                require(doc.currentAccessPermission.canExtractContent()){"Belge metin çıkarmaya izin vermiyor."}
                val selected=ConversionRulesV46.pages(doc.numberOfPages,args.str("range"))
                require(selected.size<=300){"1–300 pages."}
                var completed=0
                renderPdf(source,2500,args.str("range")){i,bmp,w,h->
                    OperationProgressV64.stage(completed,selected.size,1,5)
                    val native=PdfLayoutV669.gridGlyphs(doc,i,bmp.width,bmp.height)
                    // Unsupported geometry must not silently replace native text with OCR.
                    val raw=if(native.isEmpty())PDFTextStripper().apply{setSortByPosition(true);startPage=i+1;endPage=i+1}.getText(doc).trim()else ""
                    OperationProgressV64.stage(completed,selected.size,2,5)
                    val words=if(native.isNotEmpty())native else if(raw.isBlank()&&recognizer!=null){
                        OperationProgressV64.phase("ocr")
                        OfficeOcrV679.words(context,bmp,OcrRetryV678.read(recognizer,bmp,60))
                    }else emptyList()
                    OperationProgressV64.stage(completed,selected.size,3,5)
                    OperationProgressV64.phase("layout")
                    val engine=args["tableEngine"] as? String?:"auto"
                    // PDF tools only. Camera Office, manually selected table engines,
                    // and explicitly flattened workbooks keep the prior routing.
                    val form=if(engine=="auto"&&args["singleSheet"]!=true&&selected.size<=20&&words.isNotEmpty())
                        PdfLayoutV669.openFormV697(doc,i,bmp,w,h,words,native.isNotEmpty()) else null
                    val page=if(form!=null)OfficeConversionV688.ExcelPageV691(form,null) else OfficeConversionV688.excelPageV691(context,bmp,w,h,words,engine,visualTemp,"sheet${completed+1}",selected.size<=20&&args["singleSheet"]!=true,native.isEmpty()&&raw.isBlank())
                    val grid=page.grid
                    if(form==null&&native.isEmpty()&&raw.isBlank()&&engine=="auto")OfficeStyleV704.refineGridV716(bmp,grid,words)
                    inlinePictures.add(page.picture)
                    OperationProgressV64.stage(completed,selected.size,4,5)
                    if(selected.size<=20&&visualTemp.listFiles().orEmpty().sumOf{it.length()}<80L*1024*1024)views.add(OfficeConversionV688.sourceView(bmp,"source${completed+1}",visualTemp,words))
                    grids.add(grid)
                    sheets.add(when{
                        grid!=null->emptyList()
                        raw.isNotBlank()->raw.lines().filter{it.isNotBlank()}.map{listOf(it)}
                        else->DocumentEngineV685.safeRows(words)
                    })
                    completed++
                    OperationProgressV64.stage(completed,selected.size,0,5)
                }
            }
            require(grids.any{it!=null}||sheets.any{it.isNotEmpty()}){"PDF içinde okunabilir metin bulunamadı."}
            OperationProgressV64.phase("export")
            if(grids.any{it!=null}||views.isNotEmpty())OfficeDocuments.xlsxLayout(target,grids,sheets,args["numericCells"]==true,args["singleSheet"]==true,if(views.size==grids.size&&visualTemp.listFiles().orEmpty().sumOf{it.length()}<=100L*1024*1024)views else emptyList(),visualTemp,inlinePictures)
            else OfficeDocuments.xlsx(target,if(args["singleSheet"]==true)listOf(sheets.flatMap{it})else sheets,args["numericCells"]==true)
        }finally{recognizer?.close();visualTemp.deleteRecursively()}
    }
    private fun extractPages(source:File,args:Map<*,*>,table:Boolean):List<List<List<String>>> {
        val sheets=mutableListOf<List<List<String>>>()
        val selected=mutableListOf<Int>()
        PDDocument.load(source,MemoryUsageSetting.setupTempFileOnly().setTempDir(context.cacheDir)).use { doc ->
            selected.addAll(ConversionRulesV46.pages(doc.numberOfPages,args.str("range")))
            val fragments=mutableListOf<ConversionRulesV46.Fragment>()
            val stripper=object:PDFTextStripper(){
                override fun writeString(text:String,textPositions:MutableList<TextPosition>){
                    if(table)for(pos in textPositions)fragments.add(ConversionRulesV46.Fragment(pos.unicode,pos.xDirAdj.toDouble(),pos.yDirAdj.toDouble(),pos.widthDirAdj.toDouble(),pos.heightDir.toDouble()))
                    super.writeString(text,textPositions)
                }
            }.apply{setSortByPosition(true)}
            for(i in selected){
                fragments.clear();stripper.startPage=i+1;stripper.endPage=i+1
                val value=stripper.getText(doc)
                sheets.add(if(table)ConversionRulesV46.table(fragments)else value.lines().filter{it.isNotBlank()}.map{listOf(it)})
            }
        }
        val missing=selected.filterIndexed{index,_->sheets[index].isEmpty()}
        if(missing.isNotEmpty()&&args["ocr"]!=false){
            val recognizer=TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)
            try{
                renderPdf(source,2500,missing.joinToString(","){(it+1).toString()}){i,bmp,_,_->
                    val result=OcrRetryV678.read(recognizer,bmp,60)
                    val fused=DocumentOcrV680.fromVision(context,bmp,result)
                    val lines=fused.lines
                    sheets[selected.indexOf(i)]=if(table){
                        val fragments=fused.words.map{word->
                            val box=DocumentOcrV680.rect(word)
                            ConversionRulesV46.Fragment(word.text,box.left.toDouble(),box.bottom.toDouble(),box.width().toDouble(),box.height().toDouble())
                        }
                        ConversionRulesV46.table(fragments)
                    }else lines.map{listOf(it.text)}
                }
            }finally{recognizer.close()}
        }
        return sheets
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
                    val vision=OcrRetryV678.read(recognizer,bmp,60)
                    val page=PDPage(PDRectangle(w.toFloat(),h.toFloat()));doc.addPage(page)
                    val image=jpegImage(doc,bmp)
                    val sx=w.toFloat()/bmp.width;val sy=h.toFloat()/bmp.height
                    PDPageContentStream(doc,page).use{cs->
                        cs.drawImage(image,0f,0f,w.toFloat(),h.toFloat())
                        for(line in DocumentOcrV680.fromVision(context,bmp,vision).lines) {
                            val box=DocumentOcrV680.rect(line)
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
    private fun excelToPdf(source:File,target:File,args:Map<*,*>) {
        val sheets=OfficeDocuments.readXlsx(source)
        val doc=PdfDocument()
        try {
            val landscape=args["landscape"]!=false
            val pw=if(landscape)842 else 595;val ph=if(landscape)595 else 842;val margin=28f
            val band=args.num("columns",6).coerceIn(2,10)
            val body=TextPaint(Paint.ANTI_ALIAS_FLAG).apply{color=Color.BLACK;textSize=args.num("fontSize",10).coerceIn(8,14).toFloat()}
            val heading=TextPaint(Paint.ANTI_ALIAS_FLAG).apply{color=Color.BLACK;textSize=15f;typeface=Typeface.DEFAULT_BOLD}
            val line=Paint().apply{color=0xffc7cdd3.toInt();style=Paint.Style.STROKE;strokeWidth=.5f}
            var number=0
            for(sheet in sheets) {
                val rows=sheet.rows
                val maxCols=rows.maxOfOrNull{it.size}?:1
                for(start in 0 until maxCols.coerceAtLeast(1) step band) {
                    val cols=min(band,maxCols-start).coerceAtLeast(1)
                    val weights=FloatArray(cols){ c->
                        (sheet.widths[start+c]?.toFloat()?:((rows.maxOfOrNull{it.getOrElse(start+c){""}.length}?:8).coerceIn(8,40).toFloat())).coerceIn(4f,80f)
                    }
                    val space=pw-2*margin;val minimum=min(42f,space/cols)
                    val widths=FloatArray(cols){minimum+(space-minimum*cols)*weights[it]/weights.sum()}
                    val xs=FloatArray(cols){c->margin+(0 until c).sumOf{widths[it].toDouble()}.toFloat()}
                    fun newPage():PdfDocument.Page {
                        number++
                        return doc.startPage(PdfDocument.PageInfo.Builder(pw,ph,number).create()).also{
                            it.canvas.drawColor(Color.WHITE)
                            drawText(it.canvas,"${sheet.name} • Sütun ${OfficeDocuments.col(start)}–${OfficeDocuments.col(start+cols-1)}",heading,margin,20f,pw-56)
                            for(c in 0 until cols)it.canvas.drawText(OfficeDocuments.col(start+c),xs[c]+4,58f,body)
                        }
                    }
                    var page=newPage();var y=65f
                    try{
                        for(row in rows){
                            val cells=(0 until cols).map{row.getOrElse(start+it){""}}
                            val layouts=cells.mapIndexed{c,value->layout(value,body,(widths[c]-8).toInt())}
                            val rowHeight=max(22f,(layouts.maxOfOrNull{it.height}?:0)+8f)
                            if(rowHeight<=ph-87&&y+rowHeight>ph-22){doc.finishPage(page);page=newPage();y=65f}
                            val longest=layouts.maxByOrNull{it.height}!!
                            val breaks=(1 until longest.lineCount).map{4f+longest.getLineTop(it)}+rowHeight
                            var offset=0f
                            while(offset<rowHeight){
                                if(ph-22-y<22f){doc.finishPage(page);page=newPage();y=65f}
                                val remaining=ph-22-y
                                val available=breaks.lastOrNull{it>offset&&it<=offset+remaining}
                                if(available==null){doc.finishPage(page);page=newPage();y=65f;continue}
                                val segment=available-offset
                                for(c in 0 until cols){
                                    val x=xs[c];val cw=widths[c]
                                    page.canvas.drawRect(x,y,x+cw,y+segment,line)
                                    page.canvas.save();page.canvas.clipRect(x+1,y,x+cw-1,y+segment)
                                    page.canvas.translate(x+4,y+4-offset);layouts[c].draw(page.canvas);page.canvas.restore()
                                }
                                y+=segment;offset+=segment
                                if(offset<rowHeight){doc.finishPage(page);page=newPage();y=65f}
                            }
                        }
                    }finally{doc.finishPage(page)}
                }
            }
            FileOutputStream(target).use{doc.writeTo(it)}
        }finally{doc.close()}
    }
    private fun pptToPdf(source:File,target:File,args:Map<*,*>){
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
                ConversionRulesV46.pages(slides.size,args.str("range")).forEachIndexed{index,slideIndex->
                    val id=slides[slideIndex]
                    val part=rels[OfficeDocuments.rid(id,"id")]?:error("Slayt ilişkisi eksik.")
                    val slide=OfficeDocuments.xml(zip,part);val links=OfficeDocuments.relationships(zip,part)
                    val page=doc.startPage(PdfDocument.PageInfo.Builder(pw,ph,index+1).create())
                    try{
                        val canvas=page.canvas;canvas.drawColor(Color.WHITE)
                        val background=OfficeDocuments.first(slide,"bg")?.let{OfficeDocuments.first(it,"srgbClr")}?.getAttribute("val")
                        if(background!=null)try{canvas.drawColor(Color.parseColor("#"+background))}catch(_:IllegalArgumentException){}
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
                                val shape=OfficeDocuments.first(node,"spPr")
                                val fill=shape?.let{OfficeDocuments.first(it,"solidFill")}?.let{OfficeDocuments.first(it,"srgbClr")}?.getAttribute("val")
                                if(fill!=null)try{canvas.drawRect(x,y,x+w,y+h,Paint().apply{color=Color.parseColor("#"+fill)})}catch(_:IllegalArgumentException){}
                                val text=OfficeDocuments.elements(node,"p").map{OfficeDocuments.allText(it,"t")}.filter{it.isNotEmpty()}.joinToString("\n")
                                if(text.isEmpty())continue
                                val props=OfficeDocuments.first(node,"rPr")
                                val size=((props?.getAttribute("sz")?.toFloatOrNull()?:1800f)/100f*12700f*scale.toFloat()).coerceIn(8f,44f)
                                val textColor=props?.let{OfficeDocuments.first(it,"srgbClr")}?.getAttribute("val")
                                val paint=TextPaint(Paint.ANTI_ALIAS_FLAG).apply{color=try{if(textColor==null)Color.BLACK else Color.parseColor("#"+textColor)}catch(_:IllegalArgumentException){Color.BLACK};textSize=size
                                    val style=when{props?.getAttribute("b")=="1"&&props?.getAttribute("i")=="1"->Typeface.BOLD_ITALIC;props?.getAttribute("b")=="1"->Typeface.BOLD;props?.getAttribute("i")=="1"->Typeface.ITALIC;else->Typeface.NORMAL}
                                    val family=props?.let{OfficeDocuments.first(it,"latin")}?.getAttribute("typeface")?:"sans-serif"
                                    typeface=Typeface.create(family,style)
                                }
                                canvas.save()
                                val rotation=(xf?.getAttribute("rot")?.toFloatOrNull()?:0f)/60000f
                                if(rotation.isFinite()&&rotation!=0f)canvas.rotate(rotation,x+w/2,y+h/2)
                                canvas.clipRect(x,y,x+w,y+h)
                                val actual=try{drawText(canvas,text,paint,x,y,w.roundToInt().coerceIn(1,pw))}finally{canvas.restore()}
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
