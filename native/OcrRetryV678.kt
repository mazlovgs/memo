import android.graphics.Bitmap
import com.google.android.gms.tasks.Tasks
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.Text
import com.google.mlkit.vision.text.TextRecognizer
import java.util.concurrent.TimeUnit

/** Run only after empty OCR; original successful OCR output is returned unchanged.
 * The alternative bitmap keeps the exact coordinate system for text overlays. */
object OcrRetryV678 {
    fun contrast(input:Bitmap):Bitmap?{
        if(input.width.toLong()*input.height>18000000L)return null
        val pixels=IntArray(input.width*input.height)
        input.getPixels(pixels,0,input.width,0,0,input.width,input.height)
        if(!OcrContrastV678.enhance(pixels))return null
        return Bitmap.createBitmap(pixels,input.width,input.height,Bitmap.Config.ARGB_8888)
    }
    private fun recognizeOwned(reader:TextRecognizer,input:Bitmap,seconds:Long):Text{
        val task=try{reader.process(InputImage.fromBitmap(input,0))}catch(e:Exception){input.recycle();throw e}
        val deadline=android.os.SystemClock.elapsedRealtime()+seconds*1000
        try{
            while(true){
                OperationProgressV64.check()
                val remaining=deadline-android.os.SystemClock.elapsedRealtime()
                if(remaining<=0)throw java.util.concurrent.TimeoutException("OCR timeout")
                try{return Tasks.await(task,minOf(remaining,200L),TimeUnit.MILLISECONDS)}
                catch(_:java.util.concurrent.TimeoutException){/* cancellation checkpoint */}
            }
        }finally{
            // The async recognizer retains its independent raster until the
            // actual task completes, even when the caller cancels or times out.
            if(task.isComplete)input.recycle()else task.addOnCompleteListener(java.util.concurrent.Executor{it.run()}){input.recycle()}
        }
    }
    fun read(reader:TextRecognizer,input:Bitmap,seconds:Long=60):Text{
        OperationProgressV64.check()
        val owned=input.copy(Bitmap.Config.ARGB_8888,false)?:error("OCR raster unavailable")
        val primary=recognizeOwned(reader,owned,seconds)
        if(primary.text.isNotBlank())return primary
        OperationProgressV64.check()
        val retry=contrast(input)?:return primary
        return try{
            recognizeOwned(reader,retry,minOf(seconds,20L)).let{if(it.text.isNotBlank())it else primary}
        }catch(e:java.util.concurrent.CancellationException){throw e}
        catch(_:Exception){primary}
    }
}
