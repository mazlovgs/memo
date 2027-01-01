/** Shared task lifecycle. Cancellation is scoped to an exact running or queued
 * task ID, never reset by scheduling another job. */
object OperationProgressV64 {
    class Job internal constructor(val id:Long){
        @Volatile var cancelled=false
        @Volatile var value=0.0
        @Volatile var phase=""
        @Volatile var state="queued"
        internal val enqueuedAt=System.nanoTime()
    }
    private val sequence=java.util.concurrent.atomic.AtomicLong()
    private val pending=java.util.ArrayDeque<Job>()
    @Volatile private var running:Job?=null
    @Volatile private var visible:Job?=null
    private val started=ThreadLocal<Long>()
    private val current=ThreadLocal<String>()
    private val active=ThreadLocal<Job>()
    @Synchronized fun enqueue():Job{
        val job=Job(sequence.incrementAndGet());pending.addLast(job)
        if(running==null&&pending.size==1)visible=job
        return job
    }
    @Synchronized fun reset(){if(running==null&&pending.isEmpty())visible=null}
    @Synchronized fun cancel(id:Long?):Boolean{val job=running?:pending.peekFirst()?:return false;if(id==null)return false;val target=if(job.id!=id)pending.firstOrNull{it.id==id}?:return false else job;target.cancelled=true;return true}
    private fun checkpoint(){if(active.get()?.cancelled==true)throw java.util.concurrent.CancellationException("İşlem iptal edildi.")}
    fun get()=visible?.value?:0.0
    @Synchronized fun detail():Map<String,Any>{
        val job=visible
        return mapOf("value" to (job?.value?:0.0),"phase" to (job?.phase?:""),"taskId" to (job?.id?:0L),"state" to (job?.state?:"idle"),"cancelRequested" to (job?.cancelled?:false),"queued" to pending.size)
    }
    fun check(){checkpoint()}
    fun phase(name:String){
        checkpoint();val job=active.get()?:return
        val now=android.os.SystemClock.elapsedRealtime()
        current.get()?.let{android.util.Log.d("TospikTask689","task="+job.id+" phase="+it+" ms="+(now-(started.get()?:now)))}
        current.set(name);started.set(now);job.phase=name
    }
    fun run(job:Job,action:()->Unit){
        synchronized(this){pending.remove(job);running=job;visible=job;job.state="running"}
        val began=System.nanoTime()
        val queueMs=(began-job.enqueuedAt)/1000000L
        active.set(job)
        try{action()}finally{
            job.state=if(job.cancelled)"cancel_requested_end" else "ended"
            android.util.Log.d("TospikTask689","task="+job.id+" queue_ms="+queueMs+" elapsed_ms="+((System.nanoTime()-began)/1000000L)+" state="+job.state)
            val now=android.os.SystemClock.elapsedRealtime()
            current.get()?.let{android.util.Log.d("TospikTask689","task="+job.id+" phase="+it+" ms="+(now-(started.get()?:now)))}
            current.remove();started.remove();active.remove()
            synchronized(this){if(running===job)running=null}
        }
    }
    fun units(done:Int,total:Int){checkpoint();val job=active.get()?:return;if(total>0)job.value=maxOf(job.value,.88*done.coerceIn(0,total)/total)}
    fun stage(done:Int,total:Int,step:Int,steps:Int){checkpoint();val job=active.get()?:return;if(total>0&&steps>0)job.value=maxOf(job.value,.88*(done*steps+step.coerceIn(0,steps)).coerceIn(0,total*steps)/(total*steps).toDouble())}
    fun finish(){checkpoint();active.get()?.value=.90}
}

/** Bounded, process-local engine telemetry. No document text, paths or model
 * payloads are retained. Estimated input bytes are not peak/native RAM. */
object EngineRuntimeV699 {
    private data class Stats(var active:Int=0,var calls:Long=0,var totalMs:Long=0,var inputBytes:Long=0,var peakInputBytes:Long=0,var rejected:Long=0)
    private val stats=linkedMapOf("office_session" to Stats(),"tesseract_isolated" to Stats(),"mlkit_text" to Stats(),"ocr_region_plan" to Stats(),"ocr_rescue_scale" to Stats(),"office_style" to Stats(),"object_count" to Stats(),"redaction_page" to Stats())
    class Lease internal constructor(private val engine:String,private val bytes:Long,private val start:Long):AutoCloseable {
        private val closed=java.util.concurrent.atomic.AtomicBoolean(false)
        override fun close(){if(closed.compareAndSet(false,true))end(engine,bytes,start)}
    }
    @Synchronized fun begin(engine:String,inputBytes:Long):Lease{
        val s=stats[engine]?:throw IllegalArgumentException("Unknown engine")
        require(inputBytes>=0)
        s.active++;s.calls++;s.inputBytes+=inputBytes;s.peakInputBytes=maxOf(s.peakInputBytes,s.inputBytes)
        return Lease(engine,inputBytes,System.nanoTime())
    }
    /** Bound overlapping asynchronous ML Kit rasters, not the first normal
     * conversion. An expired caller may still have a live native task. Never
     * recycle its bitmap until the actual completion callback. */
    @Synchronized fun tryBeginMlKit(inputBytes:Long,heapLimit:Long):Lease?{
        require(inputBytes>=0 && heapLimit>0)
        val s=stats.getValue("mlkit_text")
        val budget=heapLimit/4L
        if(s.active>=2 || (s.active>0 && (inputBytes>budget || s.inputBytes>budget-inputBytes))){s.rejected++;return null}
        return begin("mlkit_text",inputBytes)
    }
    @Synchronized private fun end(engine:String,bytes:Long,start:Long){
        val s=stats.getValue(engine);s.active--;s.inputBytes-=bytes;s.totalMs+=(System.nanoTime()-start)/1000000L
    }
    @Synchronized fun snapshot():Map<String,Map<String,Long>> = stats.mapValues{(_,s)->mapOf("active" to s.active.toLong(),"calls" to s.calls,"totalMs" to s.totalMs,"inputBytes" to s.inputBytes,"peakInputBytes" to s.peakInputBytes,"rejected" to s.rejected)}
}

/** Each cancellation addresses just one request; never interrupt a subsequent job. */
class CountJobsV706 {
    class Job {
        @Volatile private var cancelled=false
        private var worker:Thread?=null
        @Synchronized fun attach(){worker=Thread.currentThread();check()}
        @Synchronized fun cancel(){cancelled=true;worker?.interrupt()}
        fun check(){if(cancelled||Thread.currentThread().isInterrupted)throw java.util.concurrent.CancellationException("Count cancelled")}
        @Synchronized fun detach(){worker=null;Thread.interrupted()}
    }
    private val jobs=java.util.concurrent.ConcurrentHashMap<String,Job>()
    fun register(id:String):Job {require(id.length in 1..96);val j=Job();check(jobs.putIfAbsent(id,j)==null);return j}
    fun cancel(id:String):Boolean {val j=jobs[id]?:return false;j.cancel();return true}
    fun remove(id:String,job:Job){jobs.remove(id,job)}
    fun cancelAll(){jobs.values.forEach{it.cancel()};jobs.clear()}
}
