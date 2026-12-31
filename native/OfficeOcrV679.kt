import android.content.Context
import android.graphics.Bitmap
import com.google.mlkit.vision.text.Text
import com.googlecode.tesseract.android.TessBaseAPI
import java.io.File
import java.util.concurrent.atomic.AtomicBoolean

/** Bundled Tesseract/Leptonica, shared with document OCR, without touching live detection.
 * Native PDF text and the existing live scanner are not modified. */
object OfficeOcrV679 {
    private val languages=listOf("eng","deu","tur")
    @Synchronized private fun data(context:Context):File{
        val root=File(context.filesDir,"tesseract_v679_410")
        val dir=File(root,"tessdata").apply{mkdirs()}
        for(lang in languages){
            val target=File(dir,"$lang.traineddata")
            if(target.length()<100000){
                val temp=File(dir,"$lang.tmp")
                try{
                    context.assets.open("tessdata/$lang.traineddata").use{input->temp.outputStream().use{input.copyTo(it)}}
                    check(temp.length()>100000&&temp.renameTo(target))
                }finally{temp.delete()}
            }
        }
        return root
    }
    private val alternateWorker=OfficeTaskV692()
    // Compatibility entrypoint: JNI ownership now belongs to the bounded worker.
    fun <T> withSessionV688(action:()->T):T = action()
    private fun secondary(context:Context,bitmap:Bitmap,deadline:Long,sparseFirst:Boolean,stopped:AtomicBoolean):List<OcrFusionV679.Word>{
        if(stopped.get()||!TospikEngineManagerV686.acquireSecondary())return emptyList()
        try{
            if(stopped.get()||android.os.SystemClock.elapsedRealtime()>=deadline)return emptyList()
            val api=TessBaseAPI()
            try{
                val start=android.os.SystemClock.elapsedRealtime()
                if(!api.init(data(context).absolutePath,languages.joinToString("+")))return emptyList()
                android.util.Log.d("OfficeOcrV688","Secondary init ms="+(android.os.SystemClock.elapsedRealtime()-start))
            fun recognize(mode:Int):List<OcrFusionV679.Word>{
                if(stopped.get()||android.os.SystemClock.elapsedRealtime()>=deadline)return emptyList()
                val recognitionStart=android.os.SystemClock.elapsedRealtime()
                try{
                api.setPageSegMode(mode)
                api.setImage(bitmap)
                if(api.getUTF8Text().isNullOrBlank())return emptyList()
                val iterator=api.getResultIterator() ?: return emptyList()
                val level=TessBaseAPI.PageIteratorLevel.RIL_WORD
                val words=mutableListOf<OcrFusionV679.Word>()
                try{
                    iterator.begin()
                    do{
                        val value=iterator.getUTF8Text(level)?.trim().orEmpty()
                        val b=iterator.getBoundingRect(level)
                        if(value.isNotEmpty()&&b!=null&&b.width()>0&&b.height()>0&&b.left>=0&&b.top>=0&&b.right<=bitmap.width&&b.bottom<=bitmap.height){
                            val region=OfficeDocuments.PositionedText(value,b.left.toDouble(),b.top.toDouble(),b.width().toDouble(),b.height().toDouble(),b.height()*.88,"Arial",false,false)
                            words.add(OcrFusionV679.Word(region,iterator.confidence(level).toDouble()))
                        }
                    }while(words.size<5000&&iterator.next(level))
                }finally{iterator.delete()}
                return words
                }finally{android.util.Log.d("OfficeOcrV693","recognition mode="+mode+" ms="+(android.os.SystemClock.elapsedRealtime()-recognitionStart))}
            }
            val first=recognize(if(sparseFirst)TessBaseAPI.PageSegMode.PSM_SPARSE_TEXT else TessBaseAPI.PageSegMode.PSM_AUTO)
            val avg=first.map{it.confidence}.average()
            if(stopped.get()||first.size>=8&&avg>=85||android.os.SystemClock.elapsedRealtime()>=deadline)return first
            val second=recognize(if(sparseFirst)TessBaseAPI.PageSegMode.PSM_AUTO else TessBaseAPI.PageSegMode.PSM_SPARSE_TEXT)
            return if(OcrFusionV679.preferAlternateV685(first,second))second else first
            }finally{api.recycle()}
        }finally{TospikEngineManagerV686.releaseSecondary()}
    }
    fun layout(bitmap:Bitmap,vision:Text,words:List<OfficeDocuments.PositionedText>):OfficeDocuments.LayoutPage{
        val primary=PdfLayoutV669.gridOcr(vision)
        if(primary.size==words.size&&primary.zip(words).all{(a,b)->a.text==b.text&&a.x==b.x&&a.y==b.y})
            return PdfLayoutV669.ocr(vision,bitmap.width,bitmap.height)
        return OcrFusionV679.layout(bitmap.width,bitmap.height,words)
    }
    fun words(context:Context,bitmap:Bitmap,vision:Text,fastIfReliable:Boolean=false):List<OfficeDocuments.PositionedText>{
        val primary=vision.textBlocks.flatMap{it.lines}.flatMap{it.elements}.mapNotNull{word->
            val b=word.boundingBox?:return@mapNotNull null
            if(b.width()<=0||b.height()<=0)return@mapNotNull null
            OcrFusionV679.Word(OfficeDocuments.PositionedText(word.text,b.left.toDouble(),b.top.toDouble(),b.width().toDouble(),b.height().toDouble(),b.height()*.88,"Arial",false,false),word.confidence.toDouble()*100)
        }
        val confidence=primary.map{it.confidence}.average()/100.0
        if(fastIfReliable&&OcrQualityV684.reliable(vision.text,confidence,primary.size))return primary.map{it.region}
        OperationProgressV64.check()
        if(alternateWorker.busy()||bitmap.width.toLong()*bitmap.height>7000000L)return primary.map{it.region}
        OperationProgressV64.phase("ocr_alternate")
        // Never allow an expired native task to access the caller's recycled page.
        val owned=try{bitmap.copy(Bitmap.Config.ARGB_8888,false)}catch(_:OutOfMemoryError){null}
            ?:return primary.map{it.region}
        val start=android.os.SystemClock.elapsedRealtime()
        val sparse=OcrRoutingV692.sparseFirst(primary.map{it.region},bitmap.width,bitmap.height)
        val stopped=AtomicBoolean(false)
        val result=try{alternateWorker.run({secondary(context.applicationContext,owned,start+18000L,sparse,stopped)},{owned.recycle()},18000L){OperationProgressV64.check()}}finally{stopped.set(true)}
        android.util.Log.d("OfficeOcrV692","alternate="+result.state+" ms="+(android.os.SystemClock.elapsedRealtime()-start))
        OperationProgressV64.check()
        return TospikEngineManagerV686.chooseWords(primary,result.value?:emptyList())
    }
}
