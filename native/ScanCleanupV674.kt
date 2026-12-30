import android.graphics.Bitmap
import org.opencv.android.OpenCVLoader
import org.opencv.android.Utils
import org.opencv.core.CvType
import org.opencv.core.Mat
import org.opencv.core.Point
import org.opencv.core.Scalar
import org.opencv.imgproc.Imgproc
import org.opencv.photo.Photo
import kotlin.math.roundToInt

/** Local image retouching, not redaction or reconstruction of hidden text.
 * Coordinates refer to the final oriented crop. Source bytes are untouched. */
object ScanCleanupV674 {
    fun stamp(bitmap:Bitmap,value:String?){
        val label=value?.trim()?.take(100)?.replace(Regex("[\\r\\n]+")," ")?:return
        if(label.isEmpty())return
        val w=bitmap.width.toFloat();val h=bitmap.height.toFloat()
        val canvas=android.graphics.Canvas(bitmap)
        val paint=android.graphics.Paint(android.graphics.Paint.ANTI_ALIAS_FLAG).apply{
            color=android.graphics.Color.WHITE
            textSize=(minOf(w,h)*.035f).coerceIn(12f,100f)
            typeface=android.graphics.Typeface.create("sans-serif",android.graphics.Typeface.NORMAL)
        }
        val pad=paint.textSize*.5f
        val maxWidth=w-4*pad
        if(maxWidth<=0)return
        if(paint.measureText(label)>maxWidth)paint.textSize*=maxWidth/paint.measureText(label)
        val tw=paint.measureText(label);val right=w-pad;val bottom=h-pad
        val fm=paint.fontMetrics;val height=fm.descent-fm.ascent+2*pad
        val bg=android.graphics.Paint(android.graphics.Paint.ANTI_ALIAS_FLAG).apply{color=0xdd183831.toInt()}
        canvas.drawRoundRect(right-tw-2*pad,bottom-height,right,bottom,pad*.4f,pad*.4f,bg)
        canvas.drawText(label,right-tw-pad,bottom-pad-fm.descent,paint)
    }
    fun apply(bitmap:Bitmap,raw:List<*>?){
        if(raw.isNullOrEmpty())return
        require(raw.size<=12){"Too many retouch regions."}
        val w=bitmap.width;val h=bitmap.height
        val rects=raw.map{entry->
            val row=entry as? List<*> ?: error("Invalid retouch region.")
            require(row.size==4)
            val a=row.map{(it as? Number)?.toDouble()?:error("Invalid retouch coordinate.")}
            require(a.all{it.isFinite()&&it in 0.0..1.0}&&a[2]>a[0]&&a[3]>a[1]&&(a[2]-a[0])*(a[3]-a[1])<=.201)
            a
        }
        require(rects.sumOf{(it[2]-it[0])*(it[3]-it[1])}<.65){"Retouch area too large."}
        check(OpenCVLoader.initLocal()){"Image retouching is unavailable on this device."}
        val rgba=Mat();val rgb=Mat();val result=Mat();val mask=Mat.zeros(h,w,CvType.CV_8UC1)
        try{
            Utils.bitmapToMat(bitmap,rgba)
            Imgproc.cvtColor(rgba,rgb,Imgproc.COLOR_RGBA2BGR)
            for(a in rects){
                val l=(a[0]*w).roundToInt().coerceIn(0,w-1)
                val t=(a[1]*h).roundToInt().coerceIn(0,h-1)
                val r=(a[2]*w).roundToInt().coerceIn(l+1,w)
                val b=(a[3]*h).roundToInt().coerceIn(t+1,h)
                Imgproc.rectangle(mask,Point(l.toDouble(),t.toDouble()),Point((r-1).toDouble(),(b-1).toDouble()),Scalar(255.0),-1)
            }
            Photo.inpaint(rgb,mask,result,(maxOf(w,h)/600.0).coerceIn(3.0,12.0),Photo.INPAINT_TELEA)
            Imgproc.cvtColor(result,rgba,Imgproc.COLOR_BGR2RGBA)
            Utils.matToBitmap(rgba,bitmap)
        }finally{rgba.release();rgb.release();result.release();mask.release()}
    }
}
