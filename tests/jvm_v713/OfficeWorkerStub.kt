import android.content.Context
import android.graphics.Bitmap
import com.google.mlkit.vision.text.Text
// Model availability is simulated; no ONNX runtime in JVM stub tests.
object PaddleOcrV7197 {
    var enabled=false
    @Suppress("UNUSED_PARAMETER") fun available(context:Context)=enabled
}
object OfficeOcrProcessV694{
    var agreementCalls=0
    var agreementResult:List<OcrFusionV679.Word> = emptyList()
    var calls=0
    var callback:(Bitmap)->Unit={}
    @Suppress("UNUSED_PARAMETER") fun run(context:Context,bitmap:Bitmap,regions:List<OcrRegionsV694.Region>,paddleAgreement:Boolean=false):List<OcrFusionV679.Word>{
        calls++;check(!bitmap.recycled);check(bitmap.width.toLong()*bitmap.height<=7000000);check(regions.isNotEmpty());callback(bitmap)
        if(paddleAgreement){agreementCalls++;return agreementResult}
        fun word(s:String,x:Double,y:Double,w:Double,h:Double,c:Double)=OcrFusionV679.Word(OfficeDocuments.PositionedText(s,x,y,w,h,h*.88,"Arial",false,false),c)
        val w=bitmap.width.toDouble();val h=bitmap.height.toDouble()
        return listOf(word("Recovered",w*.1,h*.2,w*.15,h*.02,95.0),word("Weak",w*.2,h*.4,w*.1,h*.02,20.0),word("Invalid",w-5,0.0,20.0,20.0,99.0))
    }
}
object PdfLayoutV669{
    fun gridOcr(vision:Text):List<OfficeDocuments.PositionedText> = vision.textBlocks.flatMap{it.lines}.flatMap{it.elements}.mapNotNull{e->e.boundingBox?.let{b->OfficeDocuments.PositionedText(e.text,b.left.toDouble(),b.top.toDouble(),b.width().toDouble(),b.height().toDouble(),b.height()*.88,"Arial",false,false)}}
    fun ocr(vision:Text,width:Int,height:Int)=OfficeDocuments.LayoutPage(width.toDouble(),height.toDouble(),gridOcr(vision))
}
