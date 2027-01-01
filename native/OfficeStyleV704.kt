import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Rect
import android.graphics.Typeface
import kotlin.math.*

/** Conservative visual style hints for already editable raster text.
 * Uses the neutral, geometry-matched raster, never the clipped filter output.
 * Native PDF font evidence and unclassified text retain their existing style. */
object OfficeStyleV704 {
    private fun template(text:String,serif:Boolean,flags:Int):RasterFontV704.Mask?{
        val paint=Paint(Paint.ANTI_ALIAS_FLAG or Paint.SUBPIXEL_TEXT_FLAG).apply{
            color=Color.BLACK;textSize=32f;typeface=Typeface.create(if(serif)"serif" else "sans-serif",flags)
        }
        val bounds=Rect();paint.getTextBounds(text,0,text.length,bounds)
        if(bounds.width()<=0||bounds.height()<=0)return null
        val w=maxOf(bounds.width(),ceil(paint.measureText(text).toDouble()).toInt())+20
        val h=bounds.height()+20
        if(w !in 12..1500||h !in 8..200||w.toLong()*h>160000L)return null
        val bitmap=Bitmap.createBitmap(w,h,Bitmap.Config.ARGB_8888)
        try{
            bitmap.eraseColor(Color.WHITE)
            Canvas(bitmap).drawText(text,(10-bounds.left).toFloat(),(10-bounds.top).toFloat(),paint)
            val p=IntArray(w*h);bitmap.getPixels(p,0,w,0,0,w,h)
            return RasterFontV704.mask(p,w,h)
        }finally{bitmap.recycle()}
    }
    fun refine(bitmap:Bitmap,source:List<TospikDocumentV688.Text>):List<TospikDocumentV688.Text>{
        val candidates=source.filter{t->
            t.source==TospikDocumentV688.Source.OCR&&t.value.length in 4..70&&t.value.count{it.isLetter()}>=4&&
                !t.value.contains('\n')&&!t.value.contains('\r')&&t.value.none{it.isLetter()&&Character.UnicodeScript.of(it.code)!=Character.UnicodeScript.LATIN}&&
                t.box.height in 14.0..160.0&&t.box.width>=24&&t.box.width/t.box.height<=35
        }.sortedByDescending{it.box.height}.take(32)
        if(candidates.isEmpty())return source
        val lease=EngineRuntimeV699.begin("office_style",0L)
        try{
            val changed=HashMap<String,TospikDocumentV688.Text>()
            val deadline=android.os.SystemClock.elapsedRealtime()+1200L
            candidateLoop@ for(t in candidates){
                OperationProgressV64.check()
                if(android.os.SystemClock.elapsedRealtime()>=deadline)break
                val l=floor(t.box.x).toInt().coerceIn(0,bitmap.width-1);val top=floor(t.box.y).toInt().coerceIn(0,bitmap.height-1)
                val r=ceil(t.box.x+t.box.width).toInt().coerceIn(l+1,bitmap.width);val b=ceil(t.box.y+t.box.height).toInt().coerceIn(top+1,bitmap.height)
                val w=r-l;val h=b-top
                if(w>1500||h>200||w.toLong()*h>160000L)continue
                val p=IntArray(w*h);bitmap.getPixels(p,0,w,l,top,w,h)
                val observed=RasterFontV704.mask(p,w,h)?:continue
                val templates=ArrayList<RasterFontV704.Candidate>(8)
                for(serif in listOf(false,true))for(flags in 0..3){
                    OperationProgressV64.check()
                    if(android.os.SystemClock.elapsedRealtime()>=deadline)break@candidateLoop
                    templates.add(RasterFontV704.Candidate(if(serif)"Times New Roman" else "Arial",(flags and Typeface.BOLD)!=0,(flags and Typeface.ITALIC)!=0,template(t.value,serif,flags)))
                }
                val hint=RasterFontV704.estimate(observed,templates)
                if(hint.useful())changed[t.id]=TospikDocumentV688.Text(t.id,t.value,t.box,hint.family?:t.font,t.size,t.color,hint.bold?:t.bold,hint.italic?:t.italic,t.underline,t.alignment,t.confidence,t.source,t.engine,t.order)
            }
            android.util.Log.d("OfficeV704","style_candidates="+candidates.size+" style_hints="+changed.size)
            return source.map{changed[it.id]?:it}
        }catch(e:java.util.concurrent.CancellationException){throw e}
        catch(_:OutOfMemoryError){return source}
        catch(_:Exception){return source}
        finally{lease.close()}
    }
    /** Apply style hints after Excel layout, with exact unique text matching.
     * Physical forms and uncertain/multiword matches retain the original style. */
    fun refineGridV716(bitmap:Bitmap,grid:TableGridV674.Grid?,words:List<OfficeDocuments.PositionedText>){
        if(grid==null||grid.physicalFormV697)return
        try{
            OperationProgressV64.check()
            val matches=OfficeStyleGridV716.matches(grid,words,bitmap.width,bitmap.height)
            if(matches.isEmpty())return
            val styled=refine(bitmap,matches.map{it.sample})
            OperationProgressV64.check()
            matches.zip(styled).forEach{(match,text)->match.apply(text)}
        }catch(e:java.util.concurrent.CancellationException){throw e}
        catch(_:OutOfMemoryError){}catch(_:Exception){}
    }
}
