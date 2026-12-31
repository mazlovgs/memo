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
    private fun recognizeOwned(reader:TextRecognizer,input:Bitmap,seconds:Long,lease:EngineRuntimeV699.Lease):Text{
        val task=try{reader.process(InputImage.fromBitmap(input,0))}catch(e:Throwable){try{input.recycle()}finally{lease.close()};throw e}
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
            val release={try{input.recycle()}finally{lease.close()}}
            if(task.isComplete)release()else task.addOnCompleteListener(java.util.concurrent.Executor{it.run()}){release()}
        }
    }
    fun read(reader:TextRecognizer,input:Bitmap,seconds:Long=60):Text{
        OperationProgressV64.check()
        val bytes=input.width.toLong()*input.height.toLong()*4L
        val heap=Runtime.getRuntime().maxMemory()
        val lease=EngineRuntimeV699.tryBeginMlKit(bytes,heap)
            ?:error("Önceki OCR işlemi hâlâ kaynak kullanıyor. Tekrar deneyin.")
        val owned=try{input.copy(Bitmap.Config.ARGB_8888,false)?:error("OCR raster unavailable")}
            catch(e:Throwable){lease.close();throw e}
        val primary=recognizeOwned(reader,owned,seconds,lease)
        if(primary.text.isNotBlank())return primary
        OperationProgressV64.check()
        val retryLease=EngineRuntimeV699.tryBeginMlKit(bytes,heap)?:return primary
        val retry=try{contrast(input)}catch(e:Throwable){retryLease.close();throw e}
        if(retry==null){retryLease.close();return primary}
        return try{
            recognizeOwned(reader,retry,minOf(seconds,20L),retryLease).let{if(it.text.isNotBlank())it else primary}
        }catch(e:java.util.concurrent.CancellationException){throw e}
        catch(_:Exception){primary}
    }
}
