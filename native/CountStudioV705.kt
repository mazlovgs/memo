import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Typeface
import android.graphics.pdf.PdfDocument
import java.io.File
import java.io.FileOutputStream
import java.util.UUID
import kotlin.math.*

/** Android bridge for the bounded exemplar matcher and local report export. */
object CountStudioV705 {
    private fun temp(dir: File, suffix: String) = File(dir.apply { mkdirs() }, "count_${UUID.randomUUID()}.$suffix")
    fun preview(bitmap: Bitmap, dir: File): Map<String,Any> {
        val file = temp(dir,"jpg")
        try {
            FileOutputStream(file).use { check(bitmap.compress(Bitmap.CompressFormat.JPEG, 96, it)); it.fd.sync() }
            return mapOf("path" to file.absolutePath,"width" to bitmap.width,"height" to bitmap.height)
        } catch(e: Throwable) { file.delete(); throw e }
    }
    fun count(bitmap: Bitmap, selection: List<*>, threshold: Double, shape: Boolean = false, contourV711:Boolean=false, regionV711:List<*> = emptyList<Any>(), regionQuadV712:List<*> = emptyList<Any>(), sampleQuadV712:List<*> = emptyList<Any>(), automaticV712:Boolean=false): Map<String,Any> {
        require(selection.size==4) { "Select one object." }
        val s=selection.map{ (it as? Number)?.toDouble()?.takeIf{v->v.isFinite()&&v in 0.0..1.0}?:error("Invalid selection.") }
        require(s[0]<s[2]&&s[1]<s[3]){"Invalid selection."}
        // Backward-compatible channel path. New clients send true polygons.
        if(contourV711&&regionQuadV712.isEmpty()&&sampleQuadV712.isEmpty()&&!automaticV712)return ContourCountV711.count(bitmap,s,regionV711)
        val regionRect=if(regionV711.size==4)regionV711.map{(it as? Number)?.toDouble()?:error("Invalid search region.")} else listOf(0.0,0.0,1.0,1.0)
        val region=CountQuadV712.parse(regionQuadV712,CountQuadV712.rectangle(regionRect))
        val sample=CountQuadV712.parse(sampleQuadV712,CountQuadV712.rectangle(s))
        require(sample.all{CountQuadV712.contains(region,it.x,it.y)}){"Select a search area containing the example."}
        if(contourV711||automaticV712){
            // Geometry is preferred for varied markings; only fall back on no result or unavailable OpenCV.
            // Never merge unrelated result sets or choose a route merely for returning more markers.
            val result=try{ContourCountV711.count(bitmap,s,regionRect,region,sample)}
                catch(e:InterruptedException){throw e}
                catch(e:IllegalStateException){if(!automaticV712)throw e;null}
                catch(e:UnsatisfiedLinkError){if(!automaticV712)throw e;null}
            if(Thread.currentThread().isInterrupted)throw InterruptedException()
            if(result!=null&&(!automaticV712||(result["marks"] as? List<*>)?.isNotEmpty()==true||result["limited"]==true))return result
        }
        val ratio=min(1.0,ObjectCounterV705.MAX_SIDE.toDouble()/max(bitmap.width,bitmap.height))
        val scaled=if(ratio<1.0)Bitmap.createScaledBitmap(bitmap,(bitmap.width*ratio).roundToInt().coerceAtLeast(1),(bitmap.height*ratio).roundToInt().coerceAtLeast(1),true) else bitmap
        try {
            val w=scaled.width;val h=scaled.height
            val x=(s[0]*w).roundToInt().coerceIn(0,w-1);val y=(s[1]*h).roundToInt().coerceIn(0,h-1)
            val right=(s[2]*w).roundToInt().coerceIn(x+1,w);val bottom=(s[3]*h).roundToInt().coerceIn(y+1,h)
            if(right-x<12||bottom-y<12)return mapOf("marks" to emptyList<Any>(),"lowTexture" to false,"limited" to false,"tooSmall" to true)
            val pixels=IntArray(w*h);scaled.getPixels(pixels,0,w,0,0,w,h)
            val r=ObjectCounterV705.count(pixels,w,h,x,y,right-x,bottom-y,threshold,shape)
            return mapOf("marks" to r.matches.filter{CountQuadV712.contains(region,it.cx()/w,it.cy()/h)}.map{listOf(it.cx()/w,it.cy()/h,it.score)},"lowTexture" to r.lowTexture,"limited" to r.limited,"tooSmall" to false)
        } finally { if(scaled!==bitmap)scaled.recycle() }
    }
    private fun markers(raw: List<*>): List<Pair<Double,Double>> {
        require(raw.size<=ObjectCounterV705.MAX_MARKS){"Too many markers."}
        return raw.map { entry ->
            val point=entry as? List<*>?:error("Invalid marker.");require(point.size==2)
            val x=(point[0] as? Number)?.toDouble()?:error("Invalid marker.")
            val y=(point[1] as? Number)?.toDouble()?:error("Invalid marker.")
            require(x.isFinite()&&y.isFinite()&&x in 0.0..1.0&&y in 0.0..1.0)
            x to y
        }
    }
    private fun draw(canvas: Canvas, bitmap:Bitmap, width:Float, height:Float, marks:List<Pair<Double,Double>>, label:String) {
        val p=Paint(Paint.ANTI_ALIAS_FLAG or Paint.FILTER_BITMAP_FLAG)
        canvas.drawColor(Color.WHITE)
        canvas.drawBitmap(bitmap,null,android.graphics.RectF(0f,0f,width,height),p)
        val radius=(min(width,height)*.018f).coerceAtLeast(6f)
        p.typeface=Typeface.create(Typeface.SANS_SERIF,Typeface.BOLD)
        for((i,mark) in marks.withIndex()){
            val x=(mark.first*width).toFloat().coerceIn(radius,width-radius)
            val y=(mark.second*height).toFloat().coerceIn(radius,height-radius)
            p.style=Paint.Style.FILL;p.color=Color.rgb(0,104,82);canvas.drawCircle(x,y,radius,p)
            p.style=Paint.Style.STROKE;p.strokeWidth=max(1f,radius*.14f);p.color=Color.WHITE;canvas.drawCircle(x,y,radius,p)
            p.style=Paint.Style.FILL;p.textAlign=Paint.Align.CENTER;p.textSize=radius*(if(i>=99) 0.68f else 0.93f)
            canvas.drawText((i+1).toString(),x,y-(p.ascent()+p.descent())/2,p)
        }
        val band=height*.065f
        p.style=Paint.Style.FILL;p.color=Color.rgb(0,104,82);canvas.drawRect(0f,height,width,height+band,p)
        p.color=Color.WHITE;p.textSize=min(width*.065f,band*.62f);p.textAlign=Paint.Align.CENTER
        canvas.drawText("${label.take(48)}: ${marks.size}",width/2,height+band/2-(p.ascent()+p.descent())/2,p)
    }
    fun export(bitmap:Bitmap, raw:List<*>, format:String, label:String,dir:File):String {
        val marks=markers(raw);require(format=="PNG"||format=="PDF")
        require(bitmap.width>=12&&bitmap.height>=12)
        val output=temp(dir,format.lowercase());val part=File(output.parentFile,output.name+".part")
        try {
            if(format=="PNG") {
                val w=bitmap.width;val h=bitmap.height;val report=Bitmap.createBitmap(w,h+ceil(h*.065).toInt(),Bitmap.Config.ARGB_8888)
                try { draw(Canvas(report),bitmap,w.toFloat(),h.toFloat(),marks,label);FileOutputStream(part).use{check(report.compress(Bitmap.CompressFormat.PNG,100,it));it.fd.sync()} }
                finally{report.recycle()}
            }else{
                val scale=595f/max(bitmap.width,bitmap.height);val w=(bitmap.width*scale).roundToInt().coerceAtLeast(12);val h=(bitmap.height*scale).roundToInt().coerceAtLeast(12)
                val document=PdfDocument()
                try {
                    val page=document.startPage(PdfDocument.PageInfo.Builder(w,h+ceil(h*.065).toInt(),1).create())
                    draw(page.canvas,bitmap,w.toFloat(),h.toFloat(),marks,label);document.finishPage(page)
                    FileOutputStream(part).use{document.writeTo(it);it.fd.sync()}
                } finally{document.close()}
            }
            check(part.length()>0&&part.renameTo(output));return output.absolutePath
        }finally{part.delete()}
    }
}
