object OperationProgressV64 {
    @Volatile private var value=0.0
    @Volatile private var cancelRequested=false
    private val active=ThreadLocal<Boolean>()
    fun reset(){ value=0.0;cancelRequested=false }
    fun cancel(){cancelRequested=true}
    private fun checkpoint(){if(active.get()==true&&cancelRequested)throw java.util.concurrent.CancellationException("İşlem iptal edildi.")}
    fun get()=value
    fun run(action:()->Unit){ active.set(true);try{action()}finally{active.remove()} }
    fun units(done:Int,total:Int){ checkpoint(); if(active.get()==true&&total>0) value=maxOf(value,.88*done.coerceIn(0,total)/total) }
    fun stage(done:Int,total:Int,step:Int,steps:Int){checkpoint();if(active.get()==true&&total>0&&steps>0)value=maxOf(value,.88*(done*steps+step.coerceIn(0,steps)).coerceIn(0,total*steps)/(total*steps).toDouble())}
    fun finish(){ checkpoint(); if(active.get()==true)value=.90 }
}
