import android.content.Context
import android.graphics.Bitmap
import ai.onnxruntime.*
import java.nio.FloatBuffer
import kotlin.math.*

/** Regional PP-OCRv5 Latin recognizer, only inside the isolated OCR service.
 * Uses ML Kit's crop coordinates, not a new whole-page detector. */
class PaddleOcrV7197 private constructor(private val env:OrtEnvironment,private val session:OrtSession,private val labels:List<String>):AutoCloseable {
    companion object {
        const val MODEL="models_v7197/latin_rec.onnx"
        const val LABELS="models_v7197/labels.txt"
        fun available(context:Context):Boolean=try{context.assets.list("models_v7197")?.toList()?.containsAll(listOf("latin_rec.onnx","labels.txt"))==true}catch(_:Exception){false}
        fun open(context:Context):PaddleOcrV7197? {
            if(!available(context))return null
            return try{
                val labels=listOf("")+context.assets.open(LABELS).bufferedReader(Charsets.UTF_8).use{it.readLines()}
                require(labels.size in 2..4096)
                val bytes=context.assets.open(MODEL).use{it.readBytes()};require(bytes.size in 100000..20000000)
                val env=OrtEnvironment.getEnvironment()
                val session=OrtSession.SessionOptions().use{opt->opt.setIntraOpNumThreads(2);opt.setInterOpNumThreads(1);env.createSession(bytes,opt)}
                PaddleOcrV7197(env,session,labels)
            }catch(_:Exception){null}catch(_:LinkageError){null}catch(_:OutOfMemoryError){null}
        }
    }
    fun read(source:Bitmap):PaddleOcrPolicyV7197.Reading?{
        return try{
            val h=48;val w=320
            if(source.width.toDouble()/source.height>w.toDouble()/h)return null
            val rw=ceil(h.toDouble()*source.width/source.height).toInt().coerceIn(1,w)
            val image=Bitmap.createScaledBitmap(source,rw,h,true)
            val pixels=IntArray(rw*h)
            try{image.getPixels(pixels,0,rw,0,0,rw,h)}finally{if(image!==source)image.recycle()}
            val data=FloatArray(3*h*w) // normalized zero padding, BGR order
            for(y in 0 until h)for(x in 0 until rw){val p=pixels[y*rw+x];for(c in 0..2)data[c*h*w+y*w+x]=(((p shr (c*8)) and 255)/127.5f)-1f}
            val name=session.inputNames.single()
            OnnxTensor.createTensor(env,FloatBuffer.wrap(data),longArrayOf(1,3,h.toLong(),w.toLong())).use{tensor->
                session.run(mapOf(name to tensor)).use{result->
                    @Suppress("UNCHECKED_CAST")
                    val steps=(result.get(0).value as Array<Array<FloatArray>>).single()
                    PaddleOcrPolicyV7197.decode(steps,labels)
                }
            }
        }catch(_:Exception){null}catch(_:LinkageError){null}catch(_:OutOfMemoryError){null}
    }
    override fun close(){session.close()}
}
