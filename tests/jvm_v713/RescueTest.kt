import android.content.Context
import android.graphics.Bitmap
import com.google.mlkit.vision.text.Text
import com.google.mlkit.vision.text.Box
import kotlin.math.abs
fun near(a:Double,b:Double){check(abs(a-b)<1e-6){"$a != $b"}}
fun main(){
    val ctx=Context();val big=Bitmap(4000,3000);val empty=Text("")
    val vision=Text("Primary",listOf(Text.Block(listOf(Text.Line(listOf(Text.Element("Primary",Box(20,30,90,55),.95f)))))))
    val original=OfficeOcrV679.words(ctx,big,vision);check(original.size==1&&original[0].text=="Primary");near(original[0].x,20.0)
    check(OfficeOcrProcessV694.calls==0&&!big.recycled&&Bitmap.created.isEmpty())
    val recovered=OfficeOcrV679.words(ctx,big,empty);check(OfficeOcrProcessV694.calls==1&&recovered.size==1&&recovered[0].text=="Recovered")
    near(recovered[0].x,400.0);near(recovered[0].y,600.0);near(recovered[0].w,600.0);near(recovered[0].h,60.0);near(recovered[0].size,52.8)
    check(!big.recycled&&Bitmap.created.all{it.recycled});check(EngineRuntimeV699.snapshot().getValue("ocr_rescue_scale")["active"]==0L)
    val layout=OfficeOcrV679.layout(big,empty,recovered);check(layout.width==4000.0&&layout.height==3000.0&&layout.text.size==1);check(!big.recycled)
    Bitmap.failNext=true;val fallbackLayout=OfficeOcrV679.layout(big,empty,recovered)
    check(fallbackLayout.text.size==1&&fallbackLayout.text[0].text=="Recovered"&&!big.recycled)
    val before=OfficeOcrProcessV694.calls;Bitmap.failNext=true;check(OfficeOcrV679.words(ctx,big,empty).isEmpty());check(OfficeOcrProcessV694.calls==before&&!big.recycled)
    val job=OperationProgressV64.enqueue();OfficeOcrProcessV694.callback={check(OperationProgressV64.cancel(job.id))};var cancelled=false
    OperationProgressV64.run(job){try{OfficeOcrV679.words(ctx,big,empty)}catch(_:java.util.concurrent.CancellationException){cancelled=true}}
    check(cancelled&&!big.recycled&&Bitmap.created.all{it.recycled});check(EngineRuntimeV699.snapshot().getValue("ocr_rescue_scale")["active"]==0L)
    OfficeOcrProcessV694.callback={};val small=Bitmap(800,1000);val prev=OfficeOcrProcessV694.calls
    // Existing ordinary empty-primary route still invokes the worker with the original input.
    OfficeOcrV679.words(ctx,small,empty);check(OfficeOcrProcessV694.calls==prev+1&&!small.recycled)
    // New routing: absent model and reliable primary must bypass the worker;
    // an agreed candidate may replace only an uncertain lexical word.
    val low=Text("Primry Good Text",listOf(Text.Block(listOf(Text.Line(listOf(
        Text.Element("Primry",Box(20,30,90,55),.45f),
        Text.Element("Good",Box(120,30,170,55),.95f),
        Text.Element("Text",Box(200,30,250,55),.95f)))))))
    val beforeAgreement=OfficeOcrProcessV694.agreementCalls
    check(OfficeOcrV679.words(ctx,small,low)[0].text=="Primry")
    check(OfficeOcrProcessV694.agreementCalls==beforeAgreement)
    PaddleOcrV7197.enabled=true
    check(OfficeOcrV679.words(ctx,small,low)[0].text=="Primry")
    check(OfficeOcrProcessV694.agreementCalls==beforeAgreement+1)
    OfficeOcrProcessV694.agreementResult=listOf(OcrFusionV679.Word(OfficeDocuments.PositionedText("Primary",20.0,30.0,70.0,25.0,22.0,"Arial",false,false),95.0))
    val agreed=OfficeOcrV679.words(ctx,small,low)
    check(agreed[0].text=="Primary"&&agreed.size==3);near(agreed[0].x,20.0);near(agreed[0].w,70.0)
    check(OfficeOcrProcessV694.agreementCalls==beforeAgreement+2)
    PaddleOcrV7197.enabled=false
    println("V7197 JVM OCR routing: absent model / empty agreement / agreed replacement PASS (mock worker)")
    println("V713 Kotlin JVM: primary bypass / scaled recovery / box projection / allocation failure / cancellation / ownership PASS (mock worker, not Android)")
}
