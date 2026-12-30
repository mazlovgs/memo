import android.content.Context
import android.graphics.Bitmap
import ai.onnxruntime.*
import java.io.File
import java.nio.FloatBuffer
import java.nio.LongBuffer
import java.nio.IntBuffer
import kotlin.math.*

/** Local CPU inference; weights are bundled at build time, never downloaded on device. */
object TableModelV681 {
    private const val ASSET="models_v681/table_structure.onnx"
    private class ConversionSessionV684(var session:OrtSession?=null)
    private val scopedV684=ThreadLocal<ConversionSessionV684>()
    /** Lazy session only for a running conversion; never loaded at app launch. */
    fun <T> withConversionV684(action:()->T):T{
        if(scopedV684.get()!=null)return action()
        val holder=ConversionSessionV684()
        scopedV684.set(holder)
        try{return action()}finally{scopedV684.remove();holder.session?.close()}
    }
    private fun openSessionV684(env:OrtEnvironment,file:File):OrtSession=
        OrtSession.SessionOptions().use{options->
            options.setIntraOpNumThreads(2);options.setInterOpNumThreads(1)
            env.createSession(file.absolutePath,options)
        }

    fun grid(context:Context,source:Bitmap,pixels:IntArray,pw:Double,ph:Double,words:List<OfficeDocuments.PositionedText>):TableGridV674.Grid?{
        if(words.size<3||words.size>60000)return null
        fun build(boxes:List<LearnedGridV681.Box>)=LearnedGridV681.build(pixels,source.width,source.height,pw,ph,boxes,words)
        build(detect(context,source))?.let{return it}
        // A structure model is trained on table crops. Retry with the text envelope
        // on pages with large blank margins, retaining original page coordinates.
        val w=source.width;val h=source.height
        val padX=(w*.04).roundToInt();val padY=(h*.04).roundToInt()
        val l=(words.minOf{it.x}.toInt()-padX).coerceIn(0,w-1)
        val t=(words.minOf{it.y}.toInt()-padY).coerceIn(0,h-1)
        val r=(ceil(words.maxOf{it.x+it.w}).toInt()+padX).coerceIn(l+1,w)
        val b=(ceil(words.maxOf{it.y+it.h}).toInt()+padY).coerceIn(t+1,h)
        val ratio=(r-l).toDouble()*(b-t)/(w.toDouble()*h)
        if(ratio !in 0.06..0.80||r-l<40||b-t<40)return null
        val crop=Bitmap.createBitmap(source,l,t,r-l,b-t)
        try{return build(detect(context,crop).map{LearnedGridV681.Box(it.kind,it.score,it.l+l,it.t+t,it.r+l,it.b+t)})}
        finally{if(crop!==source)crop.recycle()}
    }
    @Synchronized fun detect(context:Context,source:Bitmap):List<LearnedGridV681.Box>{
        val file=File(context.cacheDir,"table_structure_v681.onnx")
        return try{
            if(!file.isFile||file.length()!=30158413L){
                val tmp=File(context.cacheDir,"table_structure_v681.tmp")
                try{context.assets.open(ASSET).use{input->tmp.outputStream().use{input.copyTo(it)}};check(tmp.length()==30158413L);if(file.exists())check(file.delete());check(tmp.renameTo(file))}finally{tmp.delete()}
            }
            val env=OrtEnvironment.getEnvironment()
            val holder=scopedV684.get()
            val session=holder?.session?:openSessionV684(env,file).also{if(holder!=null)holder.session=it}
            try{
                    val scale=800.0/max(source.width,source.height)
                    val w=(source.width*scale).roundToInt().coerceAtLeast(32)
                    val h=(source.height*scale).roundToInt().coerceAtLeast(32)
                    val bitmap=Bitmap.createScaledBitmap(source,w,h,true)
                    val pixels=IntArray(w*h)
                    try{bitmap.getPixels(pixels,0,w,0,0,w,h)}finally{if(bitmap!==source)bitmap.recycle()}
                    val mean=floatArrayOf(.485f,.456f,.406f);val std=floatArrayOf(.229f,.224f,.225f)
                    val rgb=FloatArray(w*h*3)
                    for(i in pixels.indices)for(c in 0..2)rgb[c*w*h+i]=(((pixels[i] shr (16-c*8)) and 255)/255f-mean[c])/std[c]
                    val shape=longArrayOf(1,3,h.toLong(),w.toLong())
                    val maskShape=longArrayOf(1,h.toLong(),w.toLong())
                    val inputs=linkedMapOf<String,OnnxTensor>()
                    try{
                        for((name,node) in session.inputInfo){
                            val info=node.info as TensorInfo
                            inputs[name]=when(name){
                                "pixel_values"->OnnxTensor.createTensor(env,FloatBuffer.wrap(rgb),shape)
                                "pixel_mask"->when(info.type){
                                    OnnxJavaType.INT64->OnnxTensor.createTensor(env,LongBuffer.wrap(LongArray(w*h){1L}),maskShape)
                                    OnnxJavaType.INT32->OnnxTensor.createTensor(env,IntBuffer.wrap(IntArray(w*h){1}),maskShape)
                                    OnnxJavaType.FLOAT->OnnxTensor.createTensor(env,FloatBuffer.wrap(FloatArray(w*h){1f}),maskShape)
                                    else->error("Unsupported model mask type: "+info.type)
                                }
                                else->error("Unexpected table model input: "+name)
                            }
                        }
                        session.run(inputs).use{result->
                            @Suppress("UNCHECKED_CAST")
                            val logits=(result.get("logits").get().value as Array<Array<FloatArray>>)[0]
                            @Suppress("UNCHECKED_CAST")
                            val boxes=(result.get("pred_boxes").get().value as Array<Array<FloatArray>>)[0]
                            logits.indices.mapNotNull{i->
                                val row=logits[i];if(row.size!=7||i>=boxes.size||boxes[i].size!=4)return@mapNotNull null
                                val kind=row.indices.maxByOrNull{row[it]}?:return@mapNotNull null
                                if(kind==6)return@mapNotNull null
                                val score=1.0/row.sumOf{exp((it-row[kind]).toDouble())}
                                if(score<.70)return@mapNotNull null
                                val b=boxes[i];val x=b[0];val y=b[1];val bw=b[2];val bh=b[3]
                                LearnedGridV681.Box(kind,score,
                                    ((x-bw/2)*source.width).toDouble().coerceIn(0.0,source.width.toDouble()),
                                    ((y-bh/2)*source.height).toDouble().coerceIn(0.0,source.height.toDouble()),
                                    ((x+bw/2)*source.width).toDouble().coerceIn(0.0,source.width.toDouble()),
                                    ((y+bh/2)*source.height).toDouble().coerceIn(0.0,source.height.toDouble()))
                            }
                        }
                    }finally{inputs.values.forEach{it.close()}}
            }finally{if(holder==null)session.close()}
        }catch(e:Exception){android.util.Log.w("TospikTable","Local table model unavailable",e);emptyList()}
        catch(e:LinkageError){android.util.Log.w("TospikTable","Local table runtime unavailable",e);emptyList()}
        catch(e:OutOfMemoryError){android.util.Log.w("TospikTable","Not enough memory for learned analysis");emptyList()}
    }
}
