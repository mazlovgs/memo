import android.content.Context
import android.graphics.Bitmap
import android.graphics.Rect
import com.google.mlkit.vision.text.Text

/** Shared positioned OCR. Other scripts keep the explicitly selected ML Kit model. */
object DocumentOcrV680 {
    data class Result(val text:String,val lines:List<OfficeDocuments.PositionedText>,val words:List<OfficeDocuments.PositionedText>)
    fun fromVision(context:Context,bitmap:Bitmap,vision:Text,latin:Boolean=true,fastIfReliable:Boolean=false):Result{
        val primary=PdfLayoutV669.gridOcr(vision)
        val words=if(latin)OfficeOcrV679.words(context,bitmap,vision,fastIfReliable)else primary
        val unchanged=primary.size==words.size&&primary.zip(words).all{(a,b)->a.text==b.text&&a.x==b.x&&a.y==b.y}
        val layout=if(unchanged)PdfLayoutV669.ocr(vision,bitmap.width,bitmap.height)
            else OcrFusionV679.layout(bitmap.width,bitmap.height,words)
        return Result(if(unchanged)vision.text else layout.text.joinToString("\n"){it.text},layout.text,words)
    }
    fun rect(t:OfficeDocuments.PositionedText)=Rect(kotlin.math.floor(t.x).toInt(),kotlin.math.floor(t.y).toInt(),
        kotlin.math.ceil(t.x+t.w).toInt(),kotlin.math.ceil(t.y+t.h).toInt())
}
