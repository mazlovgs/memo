package com.google.android.gms.tasks
import java.util.concurrent.Executor
import java.util.concurrent.TimeUnit
import java.util.concurrent.TimeoutException
class Task<T>{
    var isComplete=false;private set
    private var data:T?=null
    private val callbacks=mutableListOf<Pair<Executor,(Task<T>)->Unit>>()
    fun complete(result:T){check(!isComplete);data=result;isComplete=true;callbacks.toList().forEach{(e,c)->e.execute{c(this)}};callbacks.clear()}
    @Suppress("UNCHECKED_CAST") fun value():T {if(!isComplete)throw TimeoutException();return data as T}
    fun addOnCompleteListener(executor:Executor,callback:(Task<T>)->Unit):Task<T>{if(isComplete)executor.execute{callback(this)}else callbacks.add(executor to callback);return this}
}
object Tasks {@Suppress("UNUSED_PARAMETER") fun <T> await(task:Task<T>,time:Long,unit:TimeUnit):T=task.value()}
