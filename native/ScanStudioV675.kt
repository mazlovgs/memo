import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.RectF
import android.graphics.BitmapFactory
import kotlin.math.*

object ScanStudioV675 {
    fun dewarp(bitmap:Bitmap):Bitmap? {
        if(bitmap.width.toLong()*bitmap.height>12_000_000L)return null
        val scale=minOf(1.0,720.0/maxOf(bitmap.width,bitmap.height))
        val small=Bitmap.createScaledBitmap(bitmap,(bitmap.width*scale).roundToInt().coerceAtLeast(1),(bitmap.height*scale).roundToInt().coerceAtLeast(1),true)
        val offsets=try{
            val p=IntArray(small.width*small.height)
            small.getPixels(p,0,small.width,0,0,small.width,small.height)
            BookDewarpV675.estimate(p,small.width,small.height)
        }finally{if(small!==bitmap)small.recycle()}
        if(offsets==null)return null
        val cols=32;val rows=24
        val vertices=FloatArray((cols+1)*(rows+1)*2)
        var i=0
        for(y in 0..rows)for(x in 0..cols){
            val nx=x.toDouble()/cols;val ny=y.toDouble()/rows
            val taper=minOf(1.0,ny*8,(1-ny)*8)
            vertices[i++]=(nx*bitmap.width).toFloat()
            vertices[i++]=((ny-BookDewarpV675.offset(offsets,nx)*taper)*bitmap.height).toFloat()
        }
        return Bitmap.createBitmap(bitmap.width,bitmap.height,Bitmap.Config.ARGB_8888).also{
            val c=Canvas(it);c.drawColor(android.graphics.Color.WHITE)
            c.drawBitmapMesh(bitmap,cols,rows,vertices,0,null,0,Paint(Paint.ANTI_ALIAS_FLAG or Paint.FILTER_BITMAP_FLAG))
        }
    }

    fun sharpen(bitmap:Bitmap){
        check(org.opencv.android.OpenCVLoader.initLocal()){"Image enhancement unavailable."}
        val rgba=org.opencv.core.Mat();val rgb=org.opencv.core.Mat();val blur=org.opencv.core.Mat();val out=org.opencv.core.Mat()
        try{
            org.opencv.android.Utils.bitmapToMat(bitmap,rgba)
            org.opencv.imgproc.Imgproc.cvtColor(rgba,rgb,org.opencv.imgproc.Imgproc.COLOR_RGBA2BGR)
            org.opencv.imgproc.Imgproc.GaussianBlur(rgb,blur,org.opencv.core.Size(0.0,0.0),1.0)
            org.opencv.core.Core.addWeighted(rgb,1.30,blur,-.30,0.0,out)
            org.opencv.imgproc.Imgproc.cvtColor(out,rgba,org.opencv.imgproc.Imgproc.COLOR_BGR2RGBA)
            org.opencv.android.Utils.matToBitmap(rgba,bitmap)
        }finally{rgba.release();rgb.release();blur.release();out.release()}
    }

    /** Visual signature only; normalized position on the final crop. */
    fun signature(bitmap:Bitmap,path:String?,x:Double,y:Double,fraction:Double){
        if(path.isNullOrBlank())return
        require(x.isFinite()&&y.isFinite()&&fraction.isFinite())
        val bounds=BitmapFactory.Options().apply{inJustDecodeBounds=true}
        BitmapFactory.decodeFile(path,bounds)
        require(bounds.outWidth>0&&bounds.outHeight>0)
        var sample=1
        while(maxOf(bounds.outWidth,bounds.outHeight)/sample>1600)sample*=2
        val sig=BitmapFactory.decodeFile(path,BitmapFactory.Options().apply{inSampleSize=sample})?:error("Signature image unavailable.")
        try{
            val scale=minOf(bitmap.width*fraction.coerceIn(.08,.75)/sig.width,bitmap.height*.30/sig.height)
            val iw=(sig.width*scale).toFloat();val ih=(sig.height*scale).toFloat()
            val left=(x.coerceIn(0.0,1.0)*(bitmap.width-iw)).toFloat()
            val top=(y.coerceIn(0.0,1.0)*(bitmap.height-ih)).toFloat()
            Canvas(bitmap).drawBitmap(sig,null,RectF(left,top,left+iw,top+ih),Paint(Paint.ANTI_ALIAS_FLAG or Paint.FILTER_BITMAP_FLAG))
        }finally{sig.recycle()}
    }

    /** Center crop for a user-approved 35 x 45 mm printable portrait sheet. */
    fun portrait(bitmap:Bitmap):Bitmap{
        val target=35.0/45.0
        val w=minOf(bitmap.width,(bitmap.height*target).roundToInt()).coerceAtLeast(1)
        val h=minOf(bitmap.height,(bitmap.width/target).roundToInt()).coerceAtLeast(1)
        return Bitmap.createBitmap(bitmap,(bitmap.width-w)/2,(bitmap.height-h)/2,w,h)
    }
}
