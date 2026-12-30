import android.content.Context
import android.graphics.BitmapFactory
import com.tom_roush.pdfbox.android.PDFBoxResourceLoader
import com.tom_roush.pdfbox.io.MemoryUsageSetting
import com.tom_roush.pdfbox.pdmodel.PDDocument
import com.tom_roush.pdfbox.pdmodel.PDPageContentStream
import com.tom_roush.pdfbox.pdmodel.common.PDRectangle
import com.tom_roush.pdfbox.pdmodel.font.PDType0Font
import com.tom_roush.pdfbox.pdmodel.graphics.image.LosslessFactory
import com.tom_roush.pdfbox.pdmodel.graphics.state.PDExtendedGraphicsState
import com.tom_roush.pdfbox.util.Matrix
import java.io.File
import java.util.UUID
import kotlin.math.*

/** Save a new PDF with native page boxes, rotation, and appended text/image streams. */
class PdfToolsV43(private val context: Context) {
    private fun Map<*, *>.str(k: String, def: String = "") = this[k] as? String ?: def
    private fun Map<*, *>.num(k: String, def: Int) = (this[k] as? Number)?.toInt() ?: def
    private fun memory() = MemoryUsageSetting.setupTempFileOnly().setTempDir(context.cacheDir)
    private fun font(doc: PDDocument): PDType0Font {
        val file = listOf("/system/fonts/Roboto-Regular.ttf","/system/fonts/NotoSans-Regular.ttf",
            "/system/fonts/Roboto-Regular.otf").map(::File).firstOrNull { it.isFile }
            ?: error("Türkçe destekli yazı tipi bulunamadı.")
        return PDType0Font.load(doc, file)
    }
    fun run(args: Map<*, *>, previewIndex: Int? = null): String {
        PDFBoxResourceLoader.init(context.applicationContext)
        val type = args.str("operation")
        require(type in listOf("number","watermark","rotate","crop")) { "Geçersiz PDF aracı." }
        val source = File(args.str("path"))
        require(source.isFile && source.length() > 0) { "PDF dosyası okunamadı." }
        val stem = args.str("name","Tospik").substringBeforeLast('.').replace(Regex("[^\\p{L}\\p{N}_ -]"),"_").take(60).ifBlank{"Tospik"}
        val suffix = when(type) {"number"->"numarali";"watermark"->"filigran";"rotate"->"dondur";else->"kirp"}
        val output = File(File(context.cacheDir,"exports").apply{mkdirs()}, "${stem}_${suffix}_${UUID.randomUUID()}.pdf")
        try {
            PDDocument.load(source,memory()).use { doc ->
                require(!doc.isEncrypted) { "Önce belge sahibinin parolasıyla kilidi açın." }
                require(doc.signatureDictionaries.isEmpty()) { "Dijital imzalı PDF'yi değiştirmek imzayı geçersiz kılabilir." }
                val count=doc.numberOfPages
                require(count>0) { "PDF içinde sayfa yok." }
                val range=args.str("range").trim()
                val pages=if(range.isBlank()) (0 until count).toList()
                    else PdfPagePlan.plan(count,"ranges",range,1,true,emptyList()).flatten().sorted()
                if(previewIndex!=null) require(previewIndex in 0 until count)
                val imageMode=type=="watermark" && args.str("kind","text")=="image"
                val needsText=type=="number" || (type=="watermark" && !imageMode)
                val textFont=if(needsText) font(doc) else null
                val image=if(imageMode) {
                    val f=File(args.str("image"))
                    require(f.isFile) {"Filigran resmi seçin."}
                    val bounds=BitmapFactory.Options().apply{inJustDecodeBounds=true}
                    BitmapFactory.decodeFile(f.absolutePath,bounds)
                    require(bounds.outWidth>0 && bounds.outHeight>0) {"Resim okunamadı."}
                    var sample=1
                    while(max(bounds.outWidth,bounds.outHeight)/sample>1600) sample*=2
                    val bmp=BitmapFactory.decodeFile(f.absolutePath,BitmapFactory.Options().apply{inSampleSize=sample})
                        ?: error("Resim okunamadı.")
                    try{LosslessFactory.createFromImage(doc,bmp)}finally{bmp.recycle()}
                } else null
                val degree=args.num("degrees",90)
                val position=args.str("position","bottom_center").split('_')
                require(position.size==2 && position[0] in listOf("top","middle","bottom") && position[1] in listOf("left","center","right")) {"Geçersiz konum."}
                val ax=listOf("left","center","right").indexOf(position[1])
                val ay=listOf("bottom","middle","top").indexOf(position[0])
                val start=args.num("start",1)
                require(start in 1..1000000) {"Başlangıç numarası geçersiz."}
                for ((order,index) in pages.withIndex()) {
                    if(previewIndex!=null && index!=previewIndex) continue
                    val page=doc.getPage(index)
                    if(type=="rotate") {
                        require(degree in listOf(90,180,270)) {"Geçersiz döndürme."}
                        page.rotation=PdfDisplayGeometry.rotation(page.rotation+degree)
                        OperationProgressV64.units(order+1,pages.size)
                        continue
                    }
                    val box=page.cropBox
                    if(type=="crop") {
                        val m=PdfDisplayGeometry.crop(box.lowerLeftX,box.lowerLeftY,box.width,box.height,page.rotation,
                            args.num("left",0).toFloat(),args.num("top",0).toFloat(),args.num("right",0).toFloat(),args.num("bottom",0).toFloat())
                        page.cropBox=PDRectangle(m[0],m[1],m[2],m[3])
                        OperationProgressV64.units(order+1,pages.size)
                        continue
                    }
                    val rot=PdfDisplayGeometry.rotation(page.rotation)
                    val w=if(rot%180==0)box.width else box.height
                    val h=if(rot%180==0)box.height else box.width
                    val m=PdfDisplayGeometry.matrix(box.lowerLeftX,box.lowerLeftY,box.width,box.height,rot)
                    val pad=min(w,h)*0.035f
                    val angle=if(type=="watermark")args.num("angle",0).coerceIn(-90,90).toDouble()*PI/180 else 0.0
                    val alpha=if(type=="watermark")args.num("opacity",30).coerceIn(5,100)/100f else 1f
                    val mode=if(type=="watermark" && args["behind"]==true) PDPageContentStream.AppendMode.PREPEND else PDPageContentStream.AppendMode.APPEND
                    PDPageContentStream(doc,page,mode,true,true).use { cs ->
                        cs.saveGraphicsState()
                        cs.transform(Matrix(m[0],m[1],m[2],m[3],m[4],m[5]))
                        cs.setGraphicsStateParameters(PDExtendedGraphicsState().apply{setNonStrokingAlphaConstant(alpha)})
                        val text=if(type=="number") {
                            val n=start.toLong()+order
                            if(args["total"]==true)"$n / $count" else "$n"
                        } else args.str("text").trim()
                        val size=if(type=="number")args.num("size",14).coerceIn(8,36).toFloat()
                            else args.num("size",40).coerceIn(8,120).toFloat()
                        val rawW=if(image!=null) min(w,h)*args.num("imageSize",40).coerceIn(10,95)/100f
                            else {require(text.isNotBlank() && text.length<=180 && !text.contains('\n')) {"Tek satırlık 1–180 karakter metin girin."}
                                textFont!!.getStringWidth(text)/1000f*size}
                        val rawH=if(image!=null)rawW*image.height/image.width else size*1.25f
                        val c=abs(cos(angle)).toFloat();val s=abs(sin(angle)).toFloat()
                        val bw=rawW*c+rawH*s;val bh=rawW*s+rawH*c
                        val scale=minOf(1f,(w-2*pad)/bw.coerceAtLeast(.01f),(h-2*pad)/bh.coerceAtLeast(.01f))
                        val ew=bw*scale;val eh=bh*scale
                        val customX=(args["positionX"] as? Number)?.toFloat()?.takeIf{it.isFinite()}
                        val customY=(args["positionY"] as? Number)?.toFloat()?.takeIf{it.isFinite()}
                        val cx=if(customX!=null&&customY!=null)(customX.coerceIn(0f,1f)*w).coerceIn(pad+ew/2,max(pad+ew/2,w-pad-ew/2))
                            else PdfDisplayGeometry.anchor(w,ew,ax,pad)+ew/2
                        val cy=if(customX!=null&&customY!=null)((1-customY.coerceIn(0f,1f))*h).coerceIn(pad+eh/2,max(pad+eh/2,h-pad-eh/2))
                            else PdfDisplayGeometry.anchor(h,eh,ay,pad)+eh/2
                        val cosine=cos(angle).toFloat();val sine=sin(angle).toFloat()
                        val tiled=type=="watermark"&&args["tile"]==true
                        val spacing=min(w,h)*args.num("tileSpacing",30).coerceIn(5,60)/100f
                        val cols=if(tiled)WorkbenchRulesV680.tileCount((w-2*pad).toDouble(),ew.toDouble(),spacing.toDouble())else 1
                        val rows=if(tiled)WorkbenchRulesV680.tileCount((h-2*pad).toDouble(),eh.toDouble(),spacing.toDouble())else 1
                        for(iy in 0 until rows)for(ix in 0 until cols){
                        val tx=if(tiled)pad+(w-2*pad)*(ix+.5f)/cols else cx
                        val ty=if(tiled)pad+(h-2*pad)*(iy+.5f)/rows else cy
                        cs.saveGraphicsState()
                        cs.transform(Matrix(cosine,sine,-sine,cosine,tx,ty))
                        if(image!=null) {
                            cs.drawImage(image,-rawW*scale/2,-rawH*scale/2,rawW*scale,rawH*scale)
                        } else {
                            val rgb=args.num("color",0x333333)
                            // RGB float overload avoids platform Color class differences.
                            cs.setNonStrokingColor(((rgb shr 16) and 255)/255f,((rgb shr 8) and 255)/255f,(rgb and 255)/255f)
                            cs.beginText()
                            cs.setFont(textFont!!,size*scale)
                            cs.newLineAtOffset(-rawW*scale/2,-size*scale*.35f)
                            cs.showText(text);cs.endText()
                        }
                        cs.restoreGraphicsState()
                        }
                        cs.restoreGraphicsState()
                    }
                    OperationProgressV64.units(order+1,pages.size)
                }
                doc.save(output)
                PDDocument.load(output,memory()).use { check(it.numberOfPages==count) {"Sayfa sayısı değişti."} }
            }
            return output.absolutePath
        } catch(e: Exception){output.delete();throw e}
    }
}
