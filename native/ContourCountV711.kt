import android.graphics.Bitmap
import org.opencv.android.OpenCVLoader
import org.opencv.android.Utils
import org.opencv.core.*
import org.opencv.imgproc.Imgproc
import kotlin.math.*

/** Optional, exemplar-sized contour proposals. Not semantic recognition. */
object ContourCountV711 {
    private data class Candidate(val score:Double,val x:Double,val y:Double,val w:Double,val h:Double)
    fun count(bitmap:Bitmap, sample:List<Double>, region:List<*>, regionQuad:List<CountQuadV712.P>?=null, sampleQuad:List<CountQuadV712.P>?=null):Map<String,Any> {
        require(region.size==4)
        val r=region.map{(it as? Number)?.toDouble()?.takeIf{v->v.isFinite()&&v in 0.0..1.0}?:error("Invalid search region")}
        require(r[0]<r[2]&&r[1]<r[3]&&sample[0]>=r[0]&&sample[1]>=r[1]&&sample[2]<=r[2]&&sample[3]<=r[3]){"Select a search area containing the example."}
        val w=bitmap.width;val h=bitmap.height
        require(w<=720&&h<=720)
        val dimensions=sampleQuad?.let{CountQuadV712.dimensions(it,w,h)}
        val sw=dimensions?.first?:((sample[2]-sample[0])*w);val sh=dimensions?.second?:((sample[3]-sample[1])*h)
        if(min(sw,sh)<10)return mapOf("marks" to emptyList<Any>(),"tooSmall" to true)
        check(OpenCVLoader.initLocal()){"OpenCV unavailable"}
        val rgba=Mat();val gray=Mat();val enhanced=Mat();val blur=Mat();val mask=Mat();val closed=Mat();val hierarchy=Mat()
        val kernel=Mat.ones(3,3,CvType.CV_8U);val clahe=Imgproc.createCLAHE(2.5,Size(8.0,8.0))
        val candidates=ArrayList<Candidate>();val start=System.nanoTime();var limited=false
        val areaRef=sw*sh;val small=min(sw,sh);val large=max(sw,sh)
        fun active():Boolean { if(Thread.currentThread().isInterrupted)throw InterruptedException(); if(System.nanoTime()-start>7_000_000_000L){limited=true;return false};return true }
        fun collect(input:Mat){
            if(!active())return
            val contours=ArrayList<MatOfPoint>()
            try {
                Imgproc.findContours(input,contours,hierarchy,Imgproc.RETR_LIST,Imgproc.CHAIN_APPROX_SIMPLE)
                for(c in contours){
                    if(!active())break
                    val area=Imgproc.contourArea(c)
                    if(area<areaRef*.20||area>areaRef*2.8)continue
                    val points=MatOfPoint2f(*c.toArray());val rect=try{Imgproc.minAreaRect(points)}finally{points.release()}
                    val x=rect.center.x;val y=rect.center.y;val a=rect.size.width;val b=rect.size.height
                    if(x/w !in r[0]..r[2]||y/h !in r[1]..r[3])continue
                    if(regionQuad!=null&&!CountQuadV712.contains(regionQuad,x/w,y/h))continue
                    if(min(a,b)<small*.48||min(a,b)>small*1.8||max(a,b)<large*.55||max(a,b)>large*1.65)continue
                    val ext=area/(a*b);if(ext<.57)continue
                    val hull=MatOfInt();val hp=MatOfPoint()
                    val solid=try{Imgproc.convexHull(c,hull);val p=c.toArray();hp.fromArray(*hull.toArray().map{p[it]}.toTypedArray());val ha=Imgproc.contourArea(hp);if(ha>0)area/ha else 0.0}finally{hull.release();hp.release()}
                    if(solid<.8)continue
                    val score=ext+solid*.4-abs(ln(a*b/areaRef))*.2
                    if(candidates.size<12000)candidates.add(Candidate(score,x,y,a,b)) else {limited=true;break}
                }
            }finally{contours.forEach{it.release()}}
        }
        try {
            Utils.bitmapToMat(bitmap,rgba);Imgproc.cvtColor(rgba,gray,Imgproc.COLOR_RGBA2GRAY);clahe.apply(gray,enhanced)
            for(src in listOf(gray,enhanced)){
                Imgproc.GaussianBlur(src,blur,Size(3.0,3.0),0.0)
                for(lo in listOf(6.0,12.0,22.0,32.0,45.0)){
                    if(!active())break
                    Imgproc.Canny(blur,mask,lo,lo*2.7);Imgproc.morphologyEx(mask,closed,Imgproc.MORPH_CLOSE,kernel);collect(mask);collect(closed)
                }
                for(bs in listOf(15,25,39,55))for(offset in listOf(2.0,5.0,9.0)){
                    if(!active())break
                    Imgproc.adaptiveThreshold(blur,mask,255.0,Imgproc.ADAPTIVE_THRESH_GAUSSIAN_C,Imgproc.THRESH_BINARY_INV,bs,offset)
                    Core.bitwise_not(mask,closed);collect(mask);collect(closed)
                }
            }
            val kept=ArrayList<Candidate>()
            for(c in candidates.sortedByDescending{it.score}){
                if(Thread.currentThread().isInterrupted)throw InterruptedException()
                if(kept.any{hypot(c.x-it.x,c.y-it.y)<max(small*.60,min(min(c.w,c.h),min(it.w,it.h))*.65)})continue
                if(kept.size>=500){limited=true;break};kept.add(c)
            }
            return mapOf("marks" to kept.sortedWith(compareBy<Candidate>{it.y}.thenBy{it.x}).map{listOf(it.x/w,it.y/h)},"limited" to limited,"engineV711" to "contour","tooSmall" to false)
        }finally{listOf(rgba,gray,enhanced,blur,mask,closed,hierarchy,kernel).forEach{it.release()};clahe.collectGarbage();clahe.clear()}
    }
}
