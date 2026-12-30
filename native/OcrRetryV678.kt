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
    fun read(reader:TextRecognizer,input:Bitmap,seconds:Long=60):Text{
        val primary=Tasks.await(reader.process(InputImage.fromBitmap(input,0)),seconds,TimeUnit.SECONDS)
        if(primary.text.isNotBlank())return primary
        val retry=contrast(input)?:return primary
        val task=try{reader.process(InputImage.fromBitmap(retry,0))}catch(_:Exception){retry.recycle();return primary}
        return try{
            Tasks.await(task,minOf(seconds,20L),TimeUnit.SECONDS).let{if(it.text.isNotBlank())it else primary}
        }catch(_:Exception){primary}
        finally{
            // The async recognizer can continue consuming its input after timeout.
            if(task.isComplete)retry.recycle()else task.addOnCompleteListener{retry.recycle()}
        }
    }
}
