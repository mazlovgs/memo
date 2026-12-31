import android.graphics.Bitmap
import com.google.android.gms.tasks.Task
import com.google.mlkit.vision.text.Text
import com.google.mlkit.vision.text.TextRecognizer

fun testOcrOwnershipV699(){
    fun active()=EngineRuntimeV699.snapshot().getValue("mlkit_text")["active"]
    val source=Bitmap(20,30)
    var owned:Bitmap?=null
    val good=TextRecognizer{input->owned=input.bitmap;Task<Text>().also{it.complete(Text("valid"))}}
    check(OcrRetryV678.read(good,source).text=="valid")
    check(owned!!.recycled && !source.recycled && active()==0L)
    // Timeout ends caller, not the actual async task: bitmap stays alive.
    val pending=Task<Text>()
    val delayed=TextRecognizer{input->owned=input.bitmap;pending}
    var timeout=false
    try{OcrRetryV678.read(delayed,source,0)}catch(e:java.util.concurrent.TimeoutException){timeout=true}
    check(timeout && !owned!!.recycled && active()==1L)
    val delayedOwned=owned!!
    pending.complete(Text("late"));check(delayedOwned.recycled && active()==0L)
    // Cancel by exact task ID after process() begins.
    val job=OperationProgressV64.enqueue();val later=Task<Text>()
    OperationProgressV64.run(job){
        val reader=TextRecognizer{input->owned=input.bitmap;check(OperationProgressV64.cancel(job.id));later}
        var cancelled=false
        try{OcrRetryV678.read(reader,source)}catch(e:java.util.concurrent.CancellationException){cancelled=true}
        check(cancelled && !owned!!.recycled && active()==1L)
    }
    later.complete(Text("cancelled result"));check(owned!!.recycled && active()==0L)
    val broken=TextRecognizer{input->owned=input.bitmap;throw OutOfMemoryError("synthetic failure")}
    var failed=false
    try{OcrRetryV678.read(broken,source)}catch(e:OutOfMemoryError){failed=true}
    check(failed && owned!!.recycled && active()==0L && !source.recycled)
    var attempts=0;val rasters=mutableListOf<Bitmap>()
    val retry=TextRecognizer{input->rasters.add(input.bitmap);attempts++;Task<Text>().also{it.complete(Text(if(attempts==1)"" else "retry success"))}}
    check(OcrRetryV678.read(retry,source).text=="retry success" && attempts==2)
    check(rasters.all{it.recycled} && active()==0L && !source.recycled)
    check(OcrRetryV678.read(good,source).text=="valid")
    println("V699 Kotlin JVM OCR ownership, actual-completion release, timeout, cancellation, retry PASS (fake ML Kit/Bitmap)")
}
