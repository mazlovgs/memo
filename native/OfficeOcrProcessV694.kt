import android.app.Service
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.ServiceConnection
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.os.*
import com.googlecode.tesseract.android.TessBaseAPI
import java.io.*
import java.util.UUID
import java.util.concurrent.CountDownLatch
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicBoolean

/** Private same-UID process: native crashes/hangs cannot kill the editing process.
 * Binder carries only control messages; private files carry bounded page data.
 * A watchdog can terminate ONLY :office_ocr, never the main process. */
class OfficeOcrServiceV694 : Service() {
    private val handler=Handler(Looper.getMainLooper())
    private val executor=Executors.newSingleThreadExecutor()
    private var active:String?=null
    private var watchdog:Runnable?=null
    private val messenger=Messenger(Handler(Looper.getMainLooper()){m->
        val id=m.data.getString("id").orEmpty()
        if(!id.matches(Regex("[a-f0-9-]{36}")))return@Handler true
        if(m.what==2){if(active==id)stopWorker();return@Handler true}
        if(m.what!=1||m.replyTo==null)return@Handler true
        val reply=m.replyTo
        if(active!=null){respond(reply,id,false);return@Handler true}
        val dir=File(cacheDir,"office_ocr694/$id")
        if(!dir.isDirectory){respond(reply,id,false);return@Handler true}
        active=id
        val timeout=m.data.getLong("budget",18000L).coerceIn(1000L,18000L)
        val deadline=SystemClock.elapsedRealtime()+timeout
        watchdog=Runnable{if(active==id)stopWorker()}.also{handler.postDelayed(it,timeout)}
        executor.execute{
            var ok=false
            try{infer(dir,deadline);ok=true}catch(_:Throwable){/* do not log document data */}
            handler.post{
                if(active==id){watchdog?.let{handler.removeCallbacks(it)};watchdog=null;active=null;respond(reply,id,ok)}
            }
        }
        true
    })
    private fun respond(to:Messenger,id:String,ok:Boolean){try{to.send(Message.obtain(null,3).apply{data=Bundle().apply{putString("id",id);putBoolean("ok",ok)}})}catch(_:RemoteException){}}
    private fun stopWorker(){
        val name=try{File("/proc/self/cmdline").readText().substringBefore('\u0000')}catch(_:Exception){""}
        if(name==packageName+":office_ocr")android.os.Process.killProcess(android.os.Process.myPid())
        // No process kill if manifest/process verification fails.
    }
    override fun onBind(intent:Intent?):IBinder=messenger.binder
    override fun onUnbind(intent:Intent?):Boolean {if(active!=null)stopWorker();return false}
    override fun onDestroy(){watchdog?.let{handler.removeCallbacks(it)};executor.shutdown();super.onDestroy()}
    private fun dataRoot():File{
        val root=File(filesDir,"tesseract_v679_410");val dir=File(root,"tessdata").apply{mkdirs()}
        for(lang in listOf("eng","deu","tur")){
            val target=File(dir,"$lang.traineddata")
            if(target.length()<100000){
                val tmp=File(dir,"$lang.694.tmp")
                try{assets.open("tessdata/$lang.traineddata").use{r->tmp.outputStream().use{r.copyTo(it)}};check(tmp.length()>100000&&tmp.renameTo(target))}finally{tmp.delete()}
            }
        }
        return root
    }
    private fun infer(dir:File,deadline:Long){
        val start=SystemClock.elapsedRealtime()
        val specs=DataInputStream(File(dir,"regions").inputStream().buffered()).use{input->
            val n=input.readInt();require(n in 1..8)
            List(n){IntArray(5){input.readInt()}}
        }
        val bitmap=BitmapFactory.decodeFile(File(dir,"input.png").absolutePath)?:error("OCR input")
        try{
            require(bitmap.width.toLong()*bitmap.height<=7000000L)
            val api=TessBaseAPI()
            var paddle:PaddleOcrV7197?=null
            val agreement=File(dir,"paddle-agreement").isFile
            try{
                if(agreement){
                    require(specs.size<=PaddleOcrPolicyV7197.MAX_REGIONS&&specs.all{it[4]==7})
                    paddle=PaddleOcrV7197.open(this)?:error("Optional recognizer unavailable")
                }
                val init=SystemClock.elapsedRealtime()
                check(api.init(dataRoot().absolutePath,"eng+deu+tur"))
                android.util.Log.d("OfficeOcrV694","init_ms="+(SystemClock.elapsedRealtime()-init))
                fun recognize(s:IntArray,words:ArrayList<OcrFusionV679.Word>){
                    check(SystemClock.elapsedRealtime()<deadline){"OCR deadline"}
                    val (x,y,w,h,psm)=s
                    require(x>=0&&y>=0&&w>0&&h>0&&x+w<=bitmap.width&&y+h<=bitmap.height&&psm in setOf(6,7,11))
                    val crop=Bitmap.createBitmap(bitmap,x,y,w,h)
                    val scale=if(psm==7&&h<100&&w<1500)2 else 1
                    val input=try{if(scale==2)Bitmap.createScaledBitmap(crop,w*2,h*2,true)else crop}catch(e:Throwable){if(crop!==bitmap)crop.recycle();throw e}
                    val phase=SystemClock.elapsedRealtime()
                    val first=words.size
                    try{
                        api.setPageSegMode(when(psm){7->TessBaseAPI.PageSegMode.PSM_SINGLE_LINE;6->TessBaseAPI.PageSegMode.PSM_SINGLE_BLOCK;else->TessBaseAPI.PageSegMode.PSM_SPARSE_TEXT})
                        api.setImage(input)
                        if(!api.getUTF8Text().isNullOrBlank()){
                            val it=api.getResultIterator()
                            if(it!=null)try{
                                val level=TessBaseAPI.PageIteratorLevel.RIL_WORD;it.begin()
                                do{
                                    val text=it.getUTF8Text(level)?.trim().orEmpty();val b=it.getBoundingRect(level)
                                    if(text.isNotEmpty()&&text.length<=512&&b!=null&&b.width()>0&&b.height()>0&&b.left>=0&&b.top>=0&&b.right<=input.width&&b.bottom<=input.height){
                                        val hh=b.height().toDouble()/scale
                                        words.add(OcrFusionV679.Word(OfficeDocuments.PositionedText(text,x+b.left.toDouble()/scale,y+b.top.toDouble()/scale,b.width().toDouble()/scale,hh,hh*.88,"Arial",false,false),it.confidence(level).toDouble()))
                                    }
                                }while(words.size<5000&&it.next(level))
                            }finally{it.delete()}
                        }
                        if(agreement){
                            check(SystemClock.elapsedRealtime()<deadline){"OCR deadline"}
                            val candidates=words.subList(first,words.size)
                            val reading=if(candidates.size==1)paddle?.read(crop)else null
                            val accepted=if(candidates.size==1&&PaddleOcrPolicyV7197.agrees(reading,candidates[0]))candidates[0]else null
                            candidates.clear()
                            if(accepted!=null)words.add(accepted)
                        }
                    }finally{if(input!==crop)input.recycle();if(crop!==bitmap)crop.recycle();android.util.Log.d("OfficeOcrV694","region_ms="+(SystemClock.elapsedRealtime()-phase))}
                    check(SystemClock.elapsedRealtime()<deadline){"OCR deadline"}
                }
                val words=ArrayList<OcrFusionV679.Word>()
                var missedColumn=false
                val columnRescue=specs.size==2&&specs.all{it[4]==6}
                for(s in specs){
                    val before=words.size
                    recognize(s,words)
                    if(columnRescue&&(words.size==before||words.subList(before,words.size).none{it.confidence>=45}))missedColumn=true
                    // Never publish a partial multi-region result due to the cap.
                    if(words.size>=5000&&(columnRescue||s!==specs.last()))error("OCR word limit")
                }
                // A failed column is not evidence that the region is empty.
                // Retry the old sparse page strategy only inside this same
                // isolated service/deadline. Never chain another 18s job.
                if(columnRescue&&missedColumn){
                    words.clear()
                    recognize(intArrayOf(0,0,bitmap.width,bitmap.height,11),words)
                    android.util.Log.d("OfficeOcrV704","column_fallback=true")
                }
                val out=File(dir,"result.tmp")
                DataOutputStream(out.outputStream().buffered()).use{o->
                    o.writeInt(words.size)
                    for(word in words){val p=word.region;o.writeUTF(p.text);o.writeDouble(p.x);o.writeDouble(p.y);o.writeDouble(p.w);o.writeDouble(p.h);o.writeDouble(word.confidence)}
                }
                check(out.renameTo(File(dir,"result")))
            }finally{try{paddle?.close()}finally{api.recycle()}}
        }finally{bitmap.recycle();android.util.Log.d("OfficeOcrV694","worker_ms="+(SystemClock.elapsedRealtime()-start)+" java_bytes="+(Runtime.getRuntime().totalMemory()-Runtime.getRuntime().freeMemory())+" native_bytes="+Debug.getNativeHeapAllocatedSize())}
    }
}
object OfficeOcrProcessV694 {
    private val reserved=AtomicBoolean(false)
    fun run(context:Context,bitmap:Bitmap,regions:List<OcrRegionsV694.Region>,paddleAgreement:Boolean=false):List<OcrFusionV679.Word>{
        if(regions.isEmpty()||bitmap.width.toLong()*bitmap.height>7000000L||Looper.myLooper()==Looper.getMainLooper())return emptyList()
        if(!reserved.compareAndSet(false,true))return emptyList()
        // Bounded alternate OCR is already process-isolated. Record admission and
        // actual resource cost without retaining document content or paths.
        val lease=EngineRuntimeV699.begin("tesseract_isolated",bitmap.width.toLong()*bitmap.height*4L)
        val ctx=context.applicationContext
        val id=UUID.randomUUID().toString()
        val dir=File(ctx.cacheDir,"office_ocr694/$id")
        val done=CountDownLatch(1)
        var bound=false
        val remote=java.util.concurrent.atomic.AtomicReference<Messenger?>()
        val ready=AtomicBoolean(false)
        val success=AtomicBoolean(false)
        val closed=AtomicBoolean(false)
        val receiver=Messenger(Handler(Looper.getMainLooper()){m->
            if(m.what==3&&m.data.getString("id")==id){success.set(m.data.getBoolean("ok"));done.countDown()}
            true
        })
        val connection=object:ServiceConnection{
            override fun onServiceConnected(name:ComponentName,binder:IBinder){
                if(closed.get())return
                val service=Messenger(binder);remote.set(service)
                try{service.send(Message.obtain(null,1).apply{replyTo=receiver;data=Bundle().apply{putString("id",id);putLong("budget",if(paddleAgreement)8000L else 18000L)}});ready.set(true)}catch(_:Exception){done.countDown()}
            }
            override fun onServiceDisconnected(name:ComponentName){done.countDown()}
            override fun onBindingDied(name:ComponentName){done.countDown()}
            override fun onNullBinding(name:ComponentName){done.countDown()}
        }
        val start=SystemClock.elapsedRealtime()
        try{
            OperationProgressV64.check()
            check(dir.mkdirs())
            if(paddleAgreement)check(File(dir,"paddle-agreement").createNewFile())
            val prepareStart=SystemClock.elapsedRealtime()
            File(dir,"input.png").outputStream().buffered().use{check(bitmap.compress(Bitmap.CompressFormat.PNG,100,it))}
            DataOutputStream(File(dir,"regions").outputStream().buffered()).use{o->
                o.writeInt(regions.size)
                for(r in regions){o.writeInt(r.x);o.writeInt(r.y);o.writeInt(r.w);o.writeInt(r.h);o.writeInt(r.psm)}
            }
            android.util.Log.d("OfficeOcrV694","prepare_ms="+(SystemClock.elapsedRealtime()-prepareStart))
            val ipcStart=SystemClock.elapsedRealtime()
            bound=ctx.bindService(Intent(ctx,OfficeOcrServiceV694::class.java),connection,Context.BIND_AUTO_CREATE)
            if(!bound)return emptyList()
            val until=SystemClock.elapsedRealtime()+(if(paddleAgreement)10000L else 20000L)
            while(!done.await(100,TimeUnit.MILLISECONDS)){
                OperationProgressV64.check()
                if(SystemClock.elapsedRealtime()>=until)return emptyList()
            }
            android.util.Log.d("OfficeOcrV694","ipc_wait_ms="+(SystemClock.elapsedRealtime()-ipcStart))
            OperationProgressV64.check()
            if(!success.get())return emptyList()
            val result=File(dir,"result")
            if(result.length() !in 4L..(6L*1024*1024))return emptyList()
            return DataInputStream(result.inputStream().buffered()).use{i->
                val count=i.readInt();require(count in 0..5000)
                List(count){val text=i.readUTF();val x=i.readDouble();val y=i.readDouble();val w=i.readDouble();val h=i.readDouble();val c=i.readDouble()
                    OcrFusionV679.Word(OfficeDocuments.PositionedText(text,x,y,w,h,h*.88,"Arial",false,false),c)}
            }.filter{val p=it.region;p.x>=0&&p.y>=0&&p.w>0&&p.h>0&&p.x+p.w<=bitmap.width&&p.y+p.h<=bitmap.height&&it.confidence.isFinite()}
        }catch(e:java.util.concurrent.CancellationException){throw e}
        catch(_:Exception){return emptyList()}
        finally{
            closed.set(true)
            if(!success.get())try{remote.get()?.send(Message.obtain(null,2).apply{data=Bundle().apply{putString("id",id)}})}catch(_:Exception){}
            if(bound)try{ctx.unbindService(connection)}catch(_:Exception){}
            try{dir.deleteRecursively()}finally{lease.close();reserved.set(false)}
            android.util.Log.d("OfficeOcrV694","client_ms="+(SystemClock.elapsedRealtime()-start)+" connected="+ready.get()+" success="+success.get())
        }
    }
}
