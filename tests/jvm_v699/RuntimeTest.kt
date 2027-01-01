fun main(){
    val a=OperationProgressV64.enqueue();val b=OperationProgressV64.enqueue()
    check(!OperationProgressV64.cancel(null));check(!OperationProgressV64.cancel(-1L))
    check(OperationProgressV64.cancel(b.id));check(!a.cancelled && b.cancelled)
    OperationProgressV64.run(a){
        OperationProgressV64.phase("ocr");OperationProgressV64.units(1,2)
        check(OperationProgressV64.detail()["taskId"]==a.id)
        check(OperationProgressV64.detail()["state"]=="running")
        check(OperationProgressV64.get()>0.0)
        check(!a.cancelled);OperationProgressV64.finish()
    }
    check(a.state=="ended")
    OperationProgressV64.run(b){
        var cancelled=false
        try{OperationProgressV64.check()}catch(e:java.util.concurrent.CancellationException){cancelled=true}
        check(cancelled)
    }
    check(b.state=="cancel_requested_end")
    val c=OperationProgressV64.enqueue();OperationProgressV64.run(c){OperationProgressV64.check();check(!c.cancelled)}
    check(!OperationProgressV64.cancel(c.id));OperationProgressV64.reset();check(OperationProgressV64.detail()["state"]=="idle")
    val lease=EngineRuntimeV699.begin("mlkit_text",4000L);val lease2=EngineRuntimeV699.begin("mlkit_text",6000L)
    check(EngineRuntimeV699.snapshot().getValue("mlkit_text")["inputBytes"]==10000L)
    lease.close();lease.close();lease2.close()
    val stats=EngineRuntimeV699.snapshot().getValue("mlkit_text")
    check(stats["active"]==0L && stats["inputBytes"]==0L && stats["peakInputBytes"]==10000L && stats["calls"]==2L)
    // First task keeps the existing behavior. Overlap after a timeout is bounded.
    val large=EngineRuntimeV699.tryBeginMlKit(30000L,100000L)!!
    check(EngineRuntimeV699.tryBeginMlKit(100L,100000L)==null)
    large.close()
    val x=EngineRuntimeV699.tryBeginMlKit(10000L,100000L)!!
    val y=EngineRuntimeV699.tryBeginMlKit(12000L,100000L)!!
    check(EngineRuntimeV699.tryBeginMlKit(1L,100000L)==null)
    x.close();y.close()
    check(EngineRuntimeV699.snapshot().getValue("mlkit_text")["rejected"]==2L)
    try{EngineRuntimeV699.begin("office_session",0L).use{error("simulated failure")}}catch(_:IllegalStateException){}
    check(EngineRuntimeV699.snapshot().getValue("office_session")["active"]==0L)
    println("V699 Kotlin JVM task / engine lease checks PASS (Android API stubs)")
    val jobs=CountJobsV706();val first=jobs.register("first");val next=jobs.register("next")
    check(jobs.cancel("first"));check(!jobs.cancel("missing"))
    try{first.attach();error("expected cancellation")}catch(_:java.util.concurrent.CancellationException){}finally{first.detach();jobs.remove("first",first)}
    next.attach();next.check();next.detach();jobs.remove("next",next)
    check(!jobs.cancel("first"));check(!Thread.currentThread().isInterrupted)
    EngineRuntimeV699.begin("object_count",4096L).use{check(EngineRuntimeV699.snapshot().getValue("object_count")["active"]==1L)}
    check(EngineRuntimeV699.snapshot().getValue("object_count")["active"]==0L)
    println("V706 scoped count cancellation / lease PASS")
    testOcrOwnershipV699()
}
