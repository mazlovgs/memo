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

    /** Remove only a narrow, almost uniformly black outside strip. Never
     * whiten or stretch content and never trim beyond 4% of either edge. */
    fun trimBookMarginsV677(bitmap:Bitmap):Bitmap?{
        val w=bitmap.width;val h=bitmap.height
        if(w<100||h<100)return null
        fun dark(c:Int)=android.graphics.Color.red(c)<52&&android.graphics.Color.green(c)<52&&android.graphics.Color.blue(c)<52
        fun band(horizontal:Boolean,at:Int):Boolean{
            val len=if(horizontal)w else h
            var count=0;var total=0
            val stride=maxOf(1,len/200)
            for(i in len/10 until len-len/10 step stride){
                val pixel=if(horizontal)bitmap.getPixel(i,at)else bitmap.getPixel(at,i)
                if(dark(pixel))count++
                total++
            }
            return total>0&&count.toDouble()/total>=.97
        }
        fun edge(horizontal:Boolean,end:Boolean):Int{
            val size=if(horizontal)h else w
            val cap=(size*.04).toInt()
            var n=0
            while(n<cap&&band(horizontal,if(end)size-1-n else n))n++
            // If all inspected pixels were dark, the boundary is uncertain.
            return if(n>=cap||n<2)0 else n
        }
        val l=edge(false,false);val r=edge(false,true);val t=edge(true,false);val b=edge(true,true)
        return if(l+r+t+b==0)null else Bitmap.createBitmap(bitmap,l,t,w-l-r,h-t-b)
    }

    /** Same bounded luminance detail kernel for preview and export. No CV
     * native allocation and no destructive color-channel sharpening. */
    fun sharpen(bitmap:Bitmap,preTone:Boolean=false){
        val w=bitmap.width;val h=bitmap.height
        if(w<3||h<3)return
        var prev=IntArray(w);var mid=IntArray(w);var next=IntArray(w);val out=IntArray(w)
        bitmap.getPixels(prev,0,w,0,0,w,1)
        bitmap.getPixels(mid,0,w,0,1,w,1)
        for(y in 1 until h-1){
            if(y%64==0)OperationProgressV64.check()
            bitmap.getPixels(next,0,w,0,y+1,w,1)
            DocumentEnhancement.detailRowV704(prev,mid,next,out,preTone)
            bitmap.setPixels(out,0,w,0,y,w,1)
            val reuse=prev;prev=mid;mid=next;next=reuse
        }
    }

    /** Visual signature only; normalized position on the final crop. */
    fun signature(bitmap:Bitmap,path:String?,x:Double,y:Double,fraction:Double,angle:Double=0.0){
        if(path.isNullOrBlank())return
        require(x.isFinite()&&y.isFinite()&&fraction.isFinite())
        val bounds=BitmapFactory.Options().apply{inJustDecodeBounds=true}
        BitmapFactory.decodeFile(path,bounds)
        require(bounds.outWidth>0&&bounds.outHeight>0)
        var sample=1
        while(maxOf(bounds.outWidth,bounds.outHeight)/sample>1600)sample*=2
        val sig=BitmapFactory.decodeFile(path,BitmapFactory.Options().apply{inSampleSize=sample})?:error("Signature image unavailable.")
        try{
            val pose=SignatureGeometryV701.pose(bitmap.width.toDouble(),bitmap.height.toDouble(),sig.width.toDouble()/sig.height,x,y,fraction,angle,.08,.75,.30)
            val canvas=Canvas(bitmap)
            canvas.save()
            canvas.rotate(angle.toFloat(),pose[0].toFloat(),pose[1].toFloat())
            canvas.drawBitmap(sig,null,RectF((pose[0]-pose[2]/2).toFloat(),(pose[1]-pose[3]/2).toFloat(),(pose[0]+pose[2]/2).toFloat(),(pose[1]+pose[3]/2).toFloat()),Paint(Paint.ANTI_ALIAS_FLAG or Paint.FILTER_BITMAP_FLAG))
            canvas.restore()

        }finally{sig.recycle()}
    }

    /** Shared preview/export decoration path. Coordinates refer to the final crop.
     * Watermarks are visual marks, not secure redaction or digital signatures. */
    fun decorationsV715(bitmap:Bitmap,watermark:String?,overlays:List<*>?){
        val mark=watermark?.trim()?.take(100)?.replace(Regex("[\\r\\n]+")," ").orEmpty()
        if(mark.isEmpty()&&overlays.isNullOrEmpty())return
        val w=bitmap.width.toFloat();val h=bitmap.height.toFloat();val side=minOf(w,h)
        val c=Canvas(bitmap)
        val p=Paint(Paint.ANTI_ALIAS_FLAG).apply{typeface=android.graphics.Typeface.create("sans-serif",android.graphics.Typeface.NORMAL)}
        if(mark.isNotEmpty()){
            p.color=0x50808080;p.textAlign=Paint.Align.CENTER;p.textSize=side*.09f
            val width=p.measureText(mark)
            if(width>side*.82f)p.textSize*=side*.82f/width
            c.save();c.rotate(-35f,w/2,h/2)
            c.drawText(mark,w/2,h/2-(p.ascent()+p.descent())/2,p);c.restore()
        }
        p.textAlign=Paint.Align.LEFT
        for(raw in overlays.orEmpty().take(20)){
            val row=raw as? Map<*,*>?:continue
            val text=(row["text"] as? String)?.trim()?.take(100)?.replace(Regex("[\\r\\n]+")," ").orEmpty()
            if(text.isEmpty())continue
            val x=(row["x"] as? Number)?.toFloat()?:continue
            val y=(row["y"] as? Number)?.toFloat()?:continue
            val size=(row["size"] as? Number)?.toFloat()?:24f
            if(!x.isFinite()||!y.isFinite()||!size.isFinite())continue
            p.color=(row["color"] as? Number)?.toInt()?:0xff111111.toInt()
            p.textSize=side*size.coerceIn(10f,100f)/1000f
            val textWidth=p.measureText(text)
            if(textWidth>w*.90f)p.textSize*=w*.90f/textWidth
            val left=(x.coerceIn(0f,1f)*w).coerceIn(0f,maxOf(0f,w-p.measureText(text)))
            val baseline=(y.coerceIn(0f,1f)*h).coerceIn(-p.ascent(),maxOf(-p.ascent(),h-p.descent()))
            c.drawText(text,left,baseline,p)
        }
    }

    /** Center crop for a user-approved 35 x 45 mm printable portrait sheet. */
    fun portrait(bitmap:Bitmap):Bitmap{
        val target=35.0/45.0
        val w=minOf(bitmap.width,(bitmap.height*target).roundToInt()).coerceAtLeast(1)
        val h=minOf(bitmap.height,(bitmap.width/target).roundToInt()).coerceAtLeast(1)
        return Bitmap.createBitmap(bitmap,(bitmap.width-w)/2,(bitmap.height-h)/2,w,h)
    }
}
