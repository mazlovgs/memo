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
    private fun secondary(context:Context,bitmap:Bitmap):List<OcrFusionV679.Word>{
        val api=TessBaseAPI()
        try{
            if(!api.init(data(context).absolutePath,languages.joinToString("+")))return emptyList()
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
        }finally{api.recycle()}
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
        if(!TospikEngineManagerV686.acquireSecondary())return primary.map{it.region}
        val fallback=try{secondary(context,bitmap)}catch(e:Exception){android.util.Log.w("OfficeOcrV679","Secondary OCR unavailable",e);emptyList()}catch(e:LinkageError){android.util.Log.w("OfficeOcrV679","Secondary OCR library unavailable",e);emptyList()}finally{TospikEngineManagerV686.releaseSecondary()}
        return TospikEngineManagerV686.chooseWords(primary,fallback)
    }
}
