import android.content.Context
import android.graphics.Bitmap
import com.google.mlkit.vision.text.Text
import com.googlecode.tesseract.android.TessBaseAPI
import java.io.File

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
    private class SessionV688(var api:TessBaseAPI?=null,var slotHeld:Boolean=false)
    private val sessionV688=ThreadLocal<SessionV688>()
    // One session per Office conversion, lazily opened only when alternate OCR
    // is required. Never shared across threads or retained after conversion.
    fun <T> withSessionV688(action:()->T):T {
        if(sessionV688.get()!=null)return action()
        val session=SessionV688();sessionV688.set(session)
        try{return action()}finally{sessionV688.remove();try{session.api?.recycle()}finally{if(session.slotHeld)TospikEngineManagerV686.releaseSecondary()}}
    }
    private fun secondary(context:Context,bitmap:Bitmap):List<OcrFusionV679.Word>{
        val session=sessionV688.get()
        val old=session?.api
        val api=old?:TessBaseAPI()
        var retained=old!=null
        try{
            if(old==null){
                val start=android.os.SystemClock.elapsedRealtime()
                if(!api.init(data(context).absolutePath,languages.joinToString("+")))return emptyList()
                android.util.Log.d("OfficeOcrV688","Secondary init ms="+(android.os.SystemClock.elapsedRealtime()-start))
                if(session!=null){session.api=api;retained=true}
            }
            fun recognize(mode:Int):List<OcrFusionV679.Word>{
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
            }
            val auto=recognize(TessBaseAPI.PageSegMode.PSM_AUTO)
            val avg=auto.map{it.confidence}.average()
            if(auto.size>=8&&avg>=85)return auto
            val sparse=recognize(TessBaseAPI.PageSegMode.PSM_SPARSE_TEXT)
            return if(OcrFusionV679.preferAlternateV685(auto,sparse))sparse else auto
        }catch(e:Exception){if(retained){session?.api=null;retained=false};throw e}catch(e:LinkageError){if(retained){session?.api=null;retained=false};throw e}finally{if(!retained)api.recycle()}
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
        val session=sessionV688.get()
        if(session?.slotHeld!=true){
            if(!TospikEngineManagerV686.acquireSecondary())return primary.map{it.region}
            if(session!=null)session.slotHeld=true
        }
        // Keep the memory slot reserved for the lifetime of a retained native API.
        OperationProgressV64.phase("ocr_alternate")
        val fallback=try{OperationProgressV64.check();secondary(context,bitmap)}catch(e:Exception){android.util.Log.w("OfficeOcrV679","Secondary OCR unavailable: "+e.javaClass.simpleName);emptyList()}catch(e:LinkageError){android.util.Log.w("OfficeOcrV679","Secondary OCR library unavailable: "+e.javaClass.simpleName);emptyList()}finally{
            if(session==null||session.api==null){if(session!=null)session.slotHeld=false;TospikEngineManagerV686.releaseSecondary()}
        }
        OperationProgressV64.check()
        return TospikEngineManagerV686.chooseWords(primary,fallback)
    }
}
