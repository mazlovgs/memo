/** Shared task lifecycle. Cancellation is scoped to the current (or first
 * queued) operation, never reset by scheduling another job. */
object OperationProgressV64 {
    class Job internal constructor(val id:Long){
        @Volatile var cancelled=false
        @Volatile var value=0.0
        @Volatile var phase=""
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
    @Synchronized fun cancel(id:Long?):Boolean{val job=running?:pending.peekFirst()?:return false;if(id==null||job.id!=id)return false;job.cancelled=true;return true}
    private fun checkpoint(){if(active.get()?.cancelled==true)throw java.util.concurrent.CancellationException("İşlem iptal edildi.")}
    fun get()=visible?.value?:0.0
    fun detail()=mapOf("value" to get(),"phase" to (visible?.phase?:""),"taskId" to (visible?.id?:0L))
    fun check(){checkpoint()}
    fun phase(name:String){
        checkpoint();val job=active.get()?:return
        val now=android.os.SystemClock.elapsedRealtime()
        current.get()?.let{android.util.Log.d("TospikTask689","task="+job.id+" phase="+it+" ms="+(now-(started.get()?:now)))}
        current.set(name);started.set(now);job.phase=name
    }
    fun run(job:Job,action:()->Unit){
        synchronized(this){pending.remove(job);running=job;visible=job}
        active.set(job)
        try{action()}finally{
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
