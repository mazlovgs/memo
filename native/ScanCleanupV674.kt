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
    fun apply(bitmap:Bitmap,raw:List<*>?,inkOnly:Boolean=false,brush:List<*>?=null){
        if(raw.isNullOrEmpty()&&brush.isNullOrEmpty())return
        require(raw.orEmpty().size<=12 && brush.orEmpty().size<=12){"Too many retouch regions."}
        val w=bitmap.width;val h=bitmap.height
        val rects=raw.orEmpty().map{entry->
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
                if(!inkOnly)Imgproc.rectangle(mask,Point(l.toDouble(),t.toDouble()),Point((r-1).toDouble(),(b-1).toDouble()),Scalar(255.0),-1)
                else {
                    val line=IntArray(r-l);val bytes=ByteArray(r-l)
                    for(y in t until b){
                        bitmap.getPixels(line,0,line.size,l,y,line.size,1)
                        for(x in line.indices){
                            val p=line[x];val red=(p shr 16) and 255;val green=(p shr 8) and 255;val blue=p and 255
                            val hi=maxOf(red,green,blue);val lo=minOf(red,green,blue)
                            bytes[x]=if(hi-lo>=50 && lo<165 && (blue-red>28||red-green>32))255.toByte()else 0
                        }
                        mask.put(y,l,bytes)
                    }
                }
            }
            if(!inkOnly)for(entry in brush.orEmpty()){
                val stroke=entry as? Map<*,*> ?: error("Invalid brush")
                val radius=(stroke["radius"] as? Number)?.toDouble()?:error("Invalid radius")
                require(radius.isFinite()&&radius in 0.006..0.06)
                val points=stroke["points"] as? List<*> ?: error("Invalid brush points")
                require(points.size in 1..512)
                val r=(radius*minOf(w,h)).roundToInt().coerceAtLeast(1)
                var previous:Point?=null
                for(value in points){
                    val xy=value as? List<*> ?: error("Invalid point")
                    require(xy.size==2)
                    val x=(xy[0] as Number).toDouble();val y=(xy[1] as Number).toDouble()
                    require(x.isFinite()&&y.isFinite()&&x in 0.0..1.0&&y in 0.0..1.0)
                    val point=Point(x*(w-1),y*(h-1))
                    previous?.let{Imgproc.line(mask,it,point,Scalar(255.0),2*r)}
                    Imgproc.circle(mask,point,r,Scalar(255.0),-1)
                    previous=point
                }
            }
            val marked=org.opencv.core.Core.countNonZero(mask)
            require(marked<=w.toLong()*h*.65){"Retouch area too large."}
            if(marked==0)return
            if(inkOnly){
                val kernel=Imgproc.getStructuringElement(Imgproc.MORPH_ELLIPSE,org.opencv.core.Size(3.0,3.0))
                try{Imgproc.dilate(mask,mask,kernel)}finally{kernel.release()}
            }
            Photo.inpaint(rgb,mask,result,(maxOf(w,h)/600.0).coerceIn(3.0,12.0),Photo.INPAINT_TELEA)
            Imgproc.cvtColor(result,rgba,Imgproc.COLOR_BGR2RGBA)
            Utils.matToBitmap(rgba,bitmap)
        }finally{rgba.release();rgb.release();result.release();mask.release()}
    }
}
