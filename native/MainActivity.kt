import android.Manifest
import android.accounts.AccountManager
import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.ColorMatrix
import android.graphics.ColorMatrixColorFilter
import android.graphics.Matrix
import android.graphics.Paint
import android.graphics.Typeface
import android.graphics.Rect
import android.graphics.pdf.PdfDocument
import android.graphics.pdf.PdfRenderer
import android.media.ExifInterface
import android.net.Uri
import android.os.Build
import android.os.SystemClock
import android.os.Handler
import android.os.Looper
import android.os.ParcelFileDescriptor
import android.provider.DocumentsContract
import android.provider.OpenableColumns
import android.util.Log
import android.view.View
import androidx.camera.core.AspectRatio
import androidx.camera.core.Camera
import androidx.camera.core.CameraSelector
import androidx.camera.core.FocusMeteringAction
import androidx.camera.core.ImageAnalysis
import androidx.camera.core.ImageCapture
import androidx.camera.core.ImageCaptureException
import androidx.camera.core.ImageProxy
import androidx.camera.core.UseCaseGroup
import androidx.camera.core.Preview
import androidx.camera.lifecycle.ProcessCameraProvider
import androidx.camera.view.PreviewView
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import androidx.core.content.FileProvider
import androidx.lifecycle.LifecycleOwner
import com.google.android.gms.tasks.Tasks
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.Text
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMessageCodec
import io.flutter.plugin.platform.PlatformView
import io.flutter.plugin.platform.PlatformViewFactory
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.FileInputStream
import java.io.FileOutputStream
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit
import java.util.zip.ZipInputStream
import kotlin.math.abs
import kotlin.math.hypot

private data class LiveDocumentState(
    val corners: List<List<Double>> = emptyList(),
    val stabilityCount: Int = 0,
    val lowLight: Boolean = false,
    val timestamp: Long = 0L,
    val stableSince: Long = 0L,
    val fresh: Boolean = false,
    val observedAt: Long = 0L,
    val imageAspectV669: Double = .75
)

private data class CodePreviewV698(val value:String,val format:String,val png:ByteArray)

private object CameraXBridge {
    var activeImageCapture: ImageCapture? = null
    @Volatile var activePreviewView: PreviewView? = null
    var activeCamera: Camera? = null
    var lastError: String? = null
    var currentFlashMode: Int = ImageCapture.FLASH_MODE_AUTO
    var autoCaptureEnabled: Boolean = false
    @Volatile var scanPausedV598 = false
    @Volatile var scanEpochV598 = 0L
    var autoEnabledAt: Long = 0L
    var lastTapAt: Long = 0L
    @Volatile var focusStartedV600: Long = 0L
    @Volatile var focusFinishedV600: Long = 0L
    @Volatile var lastFocusSuccessAt: Long = 0L
    var lastFocusX: Float = .5f
    var lastFocusY: Float = .5f
    var tapX: Float = .5f
    var tapY: Float = .5f
    @Volatile var scanState = LiveDocumentState()
    @Volatile var codeModeV677=false
    @Volatile var codesV677:List<String> = emptyList()
    @Volatile var codeFormatsV693:Map<String,String> = emptyMap()
    @Volatile var codePreviewV698:CodePreviewV698?=null
    @Volatile var codeFramesV695=0L
    @Volatile var codeLastMsV695=0L
}

private fun cornersDelta(a: List<List<Double>>, b: List<List<Double>>): Double {
    if (a.size != 4 || b.size != 4) return 1.0
    return (0 until 4).maxOf { i -> hypot(a[i][0] - b[i][0], a[i][1] - b[i][1]) }
}

// Manual crops need only be finite, ordered, convex and non-degenerate.
// Detection-specific minimum sizes must never silently override a manual crop.
private fun validCropQuad(pts: List<List<Double>>): Boolean {
    if (pts.size != 4 || pts.any { it.size != 2 || it.any { v -> !v.isFinite() || v !in 0.0..1.0 } }) return false
    var twiceArea = 0.0
    for (i in 0 until 4) {
        val a = pts[i]; val b = pts[(i+1)%4]; val c = pts[(i+2)%4]
        val cross = (b[0]-a[0])*(c[1]-b[1]) - (b[1]-a[1])*(c[0]-b[0])
        if (cross <= 0.00005 || hypot(b[0]-a[0], b[1]-a[1]) < 0.008) return false
        twiceArea += a[0]*b[1]-b[0]*a[1]
    }
    return twiceArea > 0.001
}


private class CameraXPreviewView(
    private val appContext: Context,
    private val owner: LifecycleOwner
) : PlatformView {
    private val previewView = PreviewView(appContext).apply {
        implementationMode = PreviewView.ImplementationMode.COMPATIBLE
        scaleType = PreviewView.ScaleType.FILL_CENTER
    }
    private val analysisExecutor = Executors.newSingleThreadExecutor()
    private var provider: ProcessCameraProvider? = null
    private var bound = false
    @Volatile private var disposed = false
    private var lastAnalysisMs = 0L
    private val tracker = LiveQuadTrackerV475()
    private var previousVerified = emptyArray<DoubleArray>()
    private var analysisSequence = 0
    // Owned by the analysis executor; reuse the offline scanner across frames.
    private var codeReaderV695:com.google.mlkit.vision.barcode.BarcodeScanner?=null
    private var codePendingV695:com.google.android.gms.tasks.Task<List<com.google.mlkit.vision.barcode.common.Barcode>>?=null
    private var codePendingEpochV695=-1L
    private var framePreviewV698:CodePreviewV698?=null

    init {
        CameraXBridge.activePreviewView = previewView
        CameraXBridge.lastTapAt = 0L
        CameraXBridge.lastFocusSuccessAt = 0L
        CameraXBridge.focusStartedV600=0L;CameraXBridge.focusFinishedV600=0L
        CameraXBridge.lastError = null
        CameraXBridge.scanState = LiveDocumentState()
        CameraXBridge.activeImageCapture = null
        CameraXBridge.activeCamera = null
        previewView.addOnLayoutChangeListener { _, _, _, _, _, _, _, _, _ -> bindIfReady() }
        previewView.addOnAttachStateChangeListener(object : View.OnAttachStateChangeListener {
            override fun onViewAttachedToWindow(v: View) { previewView.post { bindIfReady() } }
            override fun onViewDetachedFromWindow(v: View) {}
        })
        val future = ProcessCameraProvider.getInstance(appContext)
        future.addListener({
            if (!disposed && CameraXBridge.activePreviewView === previewView) {
                try {
                    provider = future.get()
                    bindIfReady()
                } catch (e: Exception) {
                    CameraXBridge.lastError = e.message ?: e.javaClass.simpleName
                }
            }
        }, ContextCompat.getMainExecutor(appContext))
        previewView.post { bindIfReady() }
    }

    private fun bindIfReady() {
        if (disposed || bound || CameraXBridge.activePreviewView !== previewView) return
        val p = provider ?: return
        // Preview, analysis and saved JPEG share the same visible sensor crop.
        val viewport = previewView.viewPort ?: return
        val rotation = previewView.display?.rotation ?: return
        try {
            val preview = Preview.Builder()
                .setTargetAspectRatio(AspectRatio.RATIO_4_3)
                .setTargetRotation(rotation).build()
                .also { it.setSurfaceProvider(previewView.surfaceProvider) }
            val capture = ImageCapture.Builder()
                .setTargetAspectRatio(AspectRatio.RATIO_4_3)
                .setTargetRotation(rotation)
                .setCaptureMode(ImageCapture.CAPTURE_MODE_MAXIMIZE_QUALITY)
                .setJpegQuality(100)
                .setFlashMode(CameraXBridge.currentFlashMode).build()
            val analysis = ImageAnalysis.Builder()
                .setTargetAspectRatio(AspectRatio.RATIO_4_3)
                .setTargetRotation(rotation)
                .setBackpressureStrategy(ImageAnalysis.STRATEGY_KEEP_ONLY_LATEST)
                .build()
            var analysisEpochV598 = -1L
            var meteredEpochV599 = -1L
            var meteredCornersV600=emptyList<List<Double>>()
            var meteredAtV600=0L
            var lastCodeV677=0L
            val codeConfirmationV696=BarcodeRulesV695.Confirmation()
            val codeSelectionV697=BarcodeRulesV695.LiveSelectionV697()
            analysis.setAnalyzer(analysisExecutor) { proxy ->
                try {
                    val now = SystemClock.elapsedRealtime()
                    val epoch = CameraXBridge.scanEpochV598
                    if (analysisEpochV598 != epoch) {
                        tracker.reset()
                        codeConfirmationV696.reset()
                        codeSelectionV697.reset(CameraXBridge.codeFormatsV693)
                        previousVerified = emptyArray()
                        analysisEpochV598 = epoch
                    }
                    if(CameraXBridge.codeModeV677){
                        if(!disposed&&!CameraXBridge.scanPausedV598&&now-lastCodeV677>=250L){
                            lastCodeV677=now
                            val codes=codeConfirmationV696.accept(readLiveCodesV677(proxy))
                            synchronized(CameraXBridge){
                                if(!disposed&&!CameraXBridge.scanPausedV598&&CameraXBridge.codeModeV677&&epoch==CameraXBridge.scanEpochV598&&CameraXBridge.activePreviewView===previewView){
                                    CameraXBridge.codeFramesV695++
                                    CameraXBridge.codeLastMsV695=SystemClock.elapsedRealtime()-now
                                    val selection=codeSelectionV697.update(codes,SystemClock.elapsedRealtime())
                                    // Blank frames retain the last result; a different confirmed code replaces it.
                                    if(selection!=CameraXBridge.codeFormatsV693){
                                        CameraXBridge.codeFormatsV693=selection;CameraXBridge.codesV677=selection.keys.toList()
                                        CameraXBridge.codePreviewV698=null
                                    }
                                    framePreviewV698?.let{sample->
                                        if(selection[sample.value]==sample.format&&QrActionsV698.previewAllowed(sample.value,sample.format))CameraXBridge.codePreviewV698=sample
                                    }
                                }
                            }
                        }
                        return@setAnalyzer
                    }
                    if (!disposed && !CameraXBridge.scanPausedV598 && now - lastAnalysisMs >= 60L) {
                        lastAnalysisMs = now
                        val (raw, lowLight, verified) = analyzeProxyCorners(proxy)
                        val tracked = tracker.update(
                            if (verified) raw.map { it.toDoubleArray() }.toTypedArray() else emptyArray<DoubleArray>(), now)
                        if (!disposed && !CameraXBridge.scanPausedV598 && epoch == CameraXBridge.scanEpochV598 && CameraXBridge.activePreviewView === previewView) {
                            CameraXBridge.scanState = LiveDocumentState(
                                tracked.corners.map { it.toList() }, tracked.count, lowLight,
                                tracked.timestamp, tracked.since, tracked.fresh, tracked.observedAt,
                                if(proxy.imageInfo.rotationDegrees%180==0)proxy.cropRect.width().toDouble()/maxOf(1,proxy.cropRect.height()) else proxy.cropRect.height().toDouble()/maxOf(1,proxy.cropRect.width()))
                            if(tracked.fresh && tracked.count>=2 && tracked.corners.size==4 && (meteredEpochV599!=epoch || (now-meteredAtV600>700L && cornersDelta(meteredCornersV600,CameraXBridge.scanState.corners)>.12)) && CameraXBridge.autoCaptureEnabled){
                                meteredEpochV599=epoch
                                meteredAtV600=now;meteredCornersV600=CameraXBridge.scanState.corners
                                val x=tracked.corners.map{it[0]}.average().toFloat()
                                val y=tracked.corners.map{it[1]}.average().toFloat()
                                previewView.post{
                                    if(!disposed && !CameraXBridge.scanPausedV598 && CameraXBridge.scanEpochV598==epoch && CameraXBridge.autoCaptureEnabled){
                                        val cam=CameraXBridge.activeCamera
                                        if(cam!=null && previewView.width>0 && previewView.height>0){
                                            try{
                                                val point=previewView.meteringPointFactory.createPoint(x*previewView.width,y*previewView.height)
                                                val action=FocusMeteringAction.Builder(point,FocusMeteringAction.FLAG_AF or FocusMeteringAction.FLAG_AE).setAutoCancelDuration(2,TimeUnit.SECONDS).build()
                                                if(cam.cameraInfo.isFocusMeteringSupported(action)){
                                                    val started=SystemClock.elapsedRealtime()
                                                    CameraXBridge.focusStartedV600=started
                                                    val future=cam.cameraControl.startFocusAndMetering(action)
                                                    future.addListener({
                                                        if(CameraXBridge.activePreviewView===previewView && CameraXBridge.focusStartedV600==started){
                                                            CameraXBridge.focusFinishedV600=SystemClock.elapsedRealtime()
                                                            if(try{future.get().isFocusSuccessful}catch(_:Exception){false})
                                                                CameraXBridge.lastFocusSuccessAt=CameraXBridge.focusFinishedV600
                                                        }
                                                    },ContextCompat.getMainExecutor(appContext))
                                                }
                                            }catch(_:Exception){}
                                        }
                                    }
                                }
                            }
                        }
                    }
                } catch (e: Exception) {
                    tracker.reset()
                    previousVerified = emptyArray()
                    if (!disposed && CameraXBridge.activePreviewView === previewView) CameraXBridge.scanState = LiveDocumentState()
                    Log.w("TospikCam", "Frame analysis failed", e)
                } finally { proxy.close() }
            }
            val group = UseCaseGroup.Builder().setViewPort(viewport)
                .addUseCase(preview).addUseCase(capture).addUseCase(analysis).build()
            p.unbindAll()
            val cam = p.bindToLifecycle(owner, CameraSelector.DEFAULT_BACK_CAMERA, group)
            bound = true
            CameraXBridge.activeImageCapture = capture
            CameraXBridge.activeCamera = cam
            CameraXBridge.lastError = null
            // CameraX continuous AF remains active during automatic scanning.
        } catch (e: Exception) {
            CameraXBridge.lastError = e.message ?: e.javaClass.simpleName
            CameraXBridge.activeImageCapture = null
            CameraXBridge.activeCamera = null
            Log.e("TospikCam", "bindToLifecycle failed", e)
        }
    }

    private fun analyzeProxyCorners(proxy: ImageProxy): Triple<List<List<Double>>, Boolean, Boolean> {
        val plane = proxy.planes.firstOrNull() ?: return Triple(emptyList(), false, false)
        val crop = proxy.cropRect
        val w = crop.width(); val h = crop.height()
        if (w < 32 || h < 32) return Triple(emptyList(), false, false)
        val scale = minOf(1.0, 288.0/maxOf(w,h))
        val sw = (w*scale).toInt().coerceAtLeast(32)
        val sh = (h*scale).toInt().coerceAtLeast(32)
        val luma = FloatArray(sw*sh)
        val blue = FloatArray(sw*sh)
        val red = FloatArray(sw*sh)
        val buf = plane.buffer
        val uPlane = proxy.planes.getOrNull(1)
        val vPlane = proxy.planes.getOrNull(2)
        val uBuf = uPlane?.buffer
        val vBuf = vPlane?.buffer
        var sum = 0.0
        val xs = IntArray(sw) { crop.left + it*(w-1)/(sw-1) }
        val ys = IntArray(sh) { crop.top + it*(h-1)/(sh-1) }
        for (y in 0 until sh) {
            val py = ys[y]
            for (x in 0 until sw) {
                val px = xs[x]
                val idx = buf.position() + py*plane.rowStride + px*plane.pixelStride
                val value = if (idx in 0 until buf.limit()) (buf.get(idx).toInt() and 255).toFloat() else 0f
                val k = y*sw+x
                luma[k] = value; sum += value
                if (uPlane != null && vPlane != null && uBuf != null && vBuf != null) {
                    val ui = uBuf.position() + py/2*uPlane.rowStride + px/2*uPlane.pixelStride
                    val vi = vBuf.position() + py/2*vPlane.rowStride + px/2*vPlane.pixelStride
                    if (ui in 0 until uBuf.limit() && vi in 0 until vBuf.limit()) {
                        blue[k] = 1.772f*((uBuf.get(ui).toInt() and 255)-128)
                        red[k] = 1.402f*((vBuf.get(vi).toInt() and 255)-128)
                    }
                }
            }
        }
        // Keep colour differences, rather than treating white as the only
        // possible document colour. Orient the planes BEFORE ranking edges.
        val orientation = proxy.imageInfo.rotationDegrees
        val tracked = if (++analysisSequence % 3 != 0 && previousVerified.size == 4)
            PageOutlineV476.trackLiveOriented(luma, blue, red, sw, sh, orientation, previousVerified) else null
        val found = if (tracked?.verified == true) tracked
            else OpenCvScanV603.analyzeOriented(luma, blue, red, sw, sh, proxy.imageInfo.rotationDegrees, true)
        previousVerified = if (found.verified) found.corners else emptyArray()
        return Triple(found.corners.map { it.toList() }, sum/(sw*sh) < 58.0, found.verified)
    }

    override fun getView(): View = previewView
    private fun readLiveCodesV677(proxy:androidx.camera.core.ImageProxy):Map<String,String>{
        framePreviewV698=null
        val plane=proxy.planes.firstOrNull()?:return emptyMap()
        val step=maxOf(1,(maxOf(proxy.width,proxy.height)+1919)/1920)
        val w=(proxy.width/step/2)*2;val h=(proxy.height/step/2)*2
        if(w<32||h<32)return emptyMap()
        val data=try{BarcodeRulesV695.nv21(plane.buffer,plane.rowStride,plane.pixelStride,proxy.width,proxy.height,step,w,h)}catch(_:Exception){return emptyMap()}
        val rotation=proxy.imageInfo.rotationDegrees
        fun decoded(codes:List<com.google.mlkit.vision.barcode.common.Barcode>):Map<String,String> = codes.mapNotNull{code->
            val value=code.rawValue?:return@mapNotNull null
            val format=codeFormatV693(code.format)
            if(BarcodeRulesV695.valid(value,format))value to format else null
        }.distinctBy{it.first}.take(30).toMap()
        val primary=try{
            val previous=codePendingV695
            val epoch=CameraXBridge.scanEpochV598
            val late=if(previous?.isSuccessful==true&&codePendingEpochV695==epoch)decoded(previous.result) else emptyMap()
            if(previous?.isComplete==true)codePendingV695=null
            if(late.isNotEmpty())late
            else if(previous?.isComplete==false)emptyMap()
            else {
                val reader=codeReaderV695?:com.google.mlkit.vision.barcode.BarcodeScanning.getClient().also{codeReaderV695=it}
                val task=reader.process(InputImage.fromByteArray(data,w,h,rotation,InputImage.IMAGE_FORMAT_NV21))
                codePendingV695=task;codePendingEpochV695=epoch
                val current=Tasks.await(task,1200,TimeUnit.MILLISECONDS)
                val result=decoded(current)
                codePendingV695=null
                // Only this frame's completed ML Kit result has trustworthy
                // matching geometry. Never crop a frame for a late result.
                val found=current.firstOrNull{c->
                    val raw=c.rawValue
                    raw!=null&&result[raw]==codeFormatV693(c.format)&&c.boundingBox!=null&&
                        QrActionsV698.previewAllowed(raw,codeFormatV693(c.format))&&
                        CameraXBridge.codePreviewV698?.value!=raw
                }
                if(found!=null&&current.size==1&&result.size==1)try{
                    val raw=found.rawValue!!;val rect=found.boundingBox!!
                    val angle=((rotation%360)+360)%360
                    val cw=rect.width();val ch=rect.height()
                    if(cw>=8&&ch>=8){
                        val scale=minOf(1.0,512.0/maxOf(cw,ch))
                        val ow=maxOf(1,(cw*scale).toInt());val oh=maxOf(1,(ch*scale).toInt())
                        val pixels=QrActionsV698.cropLuma(data,w,h,angle,rect.left,rect.top,rect.right,rect.bottom,ow,oh)
                        val thumb=Bitmap.createBitmap(pixels,ow,oh,Bitmap.Config.ARGB_8888)
                        try{val out=java.io.ByteArrayOutputStream();if(thumb.compress(Bitmap.CompressFormat.PNG,100,out)&&out.size()<=512*1024)
                            framePreviewV698=CodePreviewV698(raw,codeFormatV693(found.format),out.toByteArray())
                        }finally{thumb.recycle()}
                    }
                }catch(_:Exception){/* Optional preview; never change decoding. */}
                result
            }
        }catch(_:Exception){emptyMap<String,String>()}
        val matrixFormats=setOf("QR_CODE","DATA_MATRIX","AZTEC","PDF_417")
        if(primary.values.any{it in matrixFormats})return primary
        // A spurious linear detection must not prevent a QR-only fallback attempt.
        return BarcodeFallbackV678.frameDetailsV693(data,w,h,rotation,matrixOnly=primary.isNotEmpty())
            .filter{BarcodeRulesV695.valid(it.key,it.value)}.ifEmpty{primary}
    }

    private fun codeFormatV693(format:Int):String=when(format){
        1->"CODE_128";2->"CODE_39";4->"CODE_93";8->"CODABAR";16->"DATA_MATRIX"
        32->"EAN_13";64->"EAN_8";128->"ITF";256->"QR_CODE";512->"UPC_A";1024->"UPC_E";2048->"PDF_417";4096->"AZTEC";else->"CODE"
    }

    override fun dispose() {
        disposed = true
        if (CameraXBridge.activePreviewView === previewView) {
            CameraXBridge.activePreviewView = null
            CameraXBridge.codeModeV677=false
            CameraXBridge.codesV677=emptyList()
            CameraXBridge.codeFormatsV693=emptyMap()
            CameraXBridge.codePreviewV698=null
            CameraXBridge.activeImageCapture = null
            CameraXBridge.activeCamera = null
            CameraXBridge.scanState = LiveDocumentState()
            provider?.unbindAll()
        }
        // An in-flight owned frame can outlive a timeout. Close the recognizer
        // only after it has completed; do not retain the camera proxy.
        try{analysisExecutor.execute{
            val reader=codeReaderV695;val pending=codePendingV695
            if(reader!=null){if(pending!=null&&!pending.isComplete)pending.addOnCompleteListener{reader.close()}else reader.close()}
            codeReaderV695=null;codePendingV695=null
        }}catch(_:Exception){}
        analysisExecutor.shutdown()
    }
}

private class CameraXPreviewFactory(private val owner: LifecycleOwner) :
    PlatformViewFactory(StandardMessageCodec.INSTANCE) {
    override fun create(context: Context, viewId: Int, args: Any?): PlatformView =
        CameraXPreviewView(context, owner)
}

class MainActivity : FlutterFragmentActivity() {
    override fun onDestroy() {
        ttsV65?.stop(); ttsV65?.shutdown()
        previewExecutorV56.shutdown()
        readerCacheV7198.clear()
        readerFullV597.shutdown()
        readerThumbV597.shutdown()
        scanOcrExecutorV684.shutdown()
        countJobsV706.cancelAll()
        countExecutorV706.shutdownNow()
        super.onDestroy()
    }
    private var ttsV65: android.speech.tts.TextToSpeech? = null
    private var ttsReadyV65 = false
    private var ttsGenerationV65 = 0
    private val channelName = "tospik/saf_picker"
    private val googleAccountV59 by lazy { GoogleAccountV59(this) }
    private val facebookV600 by lazy { FacebookAccountV600(this) }
    private val reqPickFiles = 4091
    private val reqProfileV58 = 4581
    private val reqCertificateV682 = 4582
    private val reqSaveFile = 4092
    private val reqCamPerm = 4094
    private val reqGoogleAccount = 4095
    private val reqFolderV54 = 4096
    private val reqMediaV54 = 4097
    private val reqFilesV56 = 4098
    private var pendingFilesV56: MethodChannel.Result?=null
    private val previewExecutorV56=PreviewQueueV717.create(2,32)
    private val recentExecutorV56=Executors.newSingleThreadExecutor()
    private var pendingMediaV54: MethodChannel.Result? = null
    private val cloudV64 by lazy { CloudAccessV64(this) }
    private val cloudExecutorV64=Executors.newSingleThreadExecutor()
    private val cloudThumbExecutorV662=Executors.newFixedThreadPool(2)
    private val ioExecutor = Executors.newSingleThreadExecutor()
    private val countJobsV706=CountJobsV706()
    private val countExecutorV706 = java.util.concurrent.ThreadPoolExecutor(1,1,0L,java.util.concurrent.TimeUnit.MILLISECONDS,java.util.concurrent.ArrayBlockingQueue<Runnable>(1))
    private val scanOcrExecutorV684=Executors.newSingleThreadExecutor()
    private fun executeProgressV64(action:()->Unit){
        val job=OperationProgressV64.enqueue()
        ioExecutor.execute{OperationProgressV64.run(job,action)}
    }
    private fun readerBudgetV7198(): Long {
        val heap = Runtime.getRuntime().maxMemory()
        return try {
            val am = getSystemService(Context.ACTIVITY_SERVICE) as android.app.ActivityManager
            val info = android.app.ActivityManager.MemoryInfo()
            am.getMemoryInfo(info)
            if (info.lowMemory) 0L else PreviewQueueV717.previewBudget(info.totalMem, heap, info.availMem, am.isLowRamDevice)
        } catch (_: Exception) { minOf(8L * 1024 * 1024, heap / 8) }
    }
    private val readerCacheV7198 by lazy { PreviewQueueV717.Cache(readerBudgetV7198(), 128) }
    override fun onTrimMemory(level:Int) {
        super.onTrimMemory(level)
        // UI_HIDDEN (20) is not itself a low-memory signal.
        when {
            level >= 15 && level != 20 -> readerCacheV7198.resize(0L)
            level >= 5 && level < 15 -> readerCacheV7198.resize(readerCacheV7198.limit() / 2)
        }
        readerCacheV7198.clear()
    }
    override fun onLowMemory() {
        super.onLowMemory()
        readerCacheV7198.resize(0L)
        readerCacheV7198.clear()
    }
    private val readerFullV597 = PreviewQueueV717.create(1,8)
    private val readerThumbV597 = PreviewQueueV717.create(1,32)
    private val discoveryExecutorV54 = Executors.newSingleThreadExecutor()
    private var pendingResult: MethodChannel.Result? = null
    private var pendingPermResult: MethodChannel.Result? = null
    private var pendingSaveSourcePath: String? = null

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == reqMediaV54) {
            pendingMediaV54?.success(grantResults.any { it == PackageManager.PERMISSION_GRANTED })
            pendingMediaV54=null
        }
        if (requestCode == reqCamPerm) {
            val granted = grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED
            pendingPermResult?.success(granted)
            pendingPermResult = null
        }
    }

    private fun parseFlashMode(mode: String?): Int = when (mode?.lowercase()) {
        "on", "always" -> ImageCapture.FLASH_MODE_ON
        "off", "disabled" -> ImageCapture.FLASH_MODE_OFF
        else -> ImageCapture.FLASH_MODE_AUTO
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        flutterEngine.platformViewsController.registry.registerViewFactory(
            "tospik/camerax_preview",
            CameraXPreviewFactory(this)
        )
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "comparisonContentV685" -> {
                        val path=call.argument<String>("path").orEmpty()
                        ioExecutor.execute{
                            try{
                                val data=ComparisonV685.read(File(path))
                                runOnUiThread{result.success(data)}
                            }catch(e:Exception){runOnUiThread{result.error("COMPARISON",e.message,null)}}
                        }
                    }
                    "scanRecoveryV714" -> {
                        val args=call.arguments as? Map<*,*> ?: emptyMap<String,Any>()
                        ioExecutor.execute {
                            try{
                                val root=File(noBackupFilesDir,"scan_recovery_v714")
                                val value:Any=when(args["op"]){
                                    "read"->ScanRecoveryV714.read(root)
                                    "write"->{
                                        val paths=(args["paths"] as? List<*>)?.map{it as? String ?: error("Invalid scan media")}?:error("Missing scan media")
                                        ScanRecoveryV714.write(root,listOf(File(cacheDir,"scans"),File(cacheDir,"signatures")),args["payload"] as? String ?: error("Missing scan state"),paths)
                                        true
                                    }
                                    "clear"->{ScanRecoveryV714.clear(root);true}
                                    else->error("Unknown scan recovery operation")
                                }
                                runOnUiThread{result.success(value)}
                            }catch(_:Exception){runOnUiThread{result.error("SCAN_RECOVERY","Scan draft unavailable",null)}}
                        }
                    }
                    "officeDraftV700" -> {
                        val args=call.arguments as? Map<*,*> ?: emptyMap<String,Any>()
                        ioExecutor.execute {
                            try {
                                val source=File(args["sourcePath"] as? String ?: error("Missing document"))
                                val root=File(noBackupFilesDir,"office_drafts_v700")
                                val value:Any?=when(args["op"]){
                                    "open" -> OfficeDraftV700.open(root,source)
                                    "write" -> {OfficeDraftV700.write(root,source,args["token"] as? String ?: error("Missing draft identity"),args["payload"] as? String ?: error("Missing draft"));null}
                                    "clear" -> OfficeDraftV700.clear(root,source,args["token"] as? String,args["expectedPayload"] as? String)
                                    else -> error("Unknown draft operation")
                                }
                                runOnUiThread{result.success(value)}
                            }catch(e:Exception){runOnUiThread{result.error("OFFICE_DRAFT", "Office draft unavailable",null)}}
                        }
                    }
                    "officePreviewV679", "officeSaveV679", "officeMediaPageV689" -> {
                        val args=call.arguments as? Map<*,*> ?: emptyMap<String,Any>()
                        executeProgressV64 {
                            try{
                                OperationProgressV64.check()
                                val source=File(args["sourcePath"] as? String ?: error("Missing document"))
                                require(source.isFile && source.extension.lowercase() in listOf("docx","xlsx","pptx") )
                                val value:Any=if(call.method=="officePreviewV679")OfficeEditorV679.preview(source,false)else if(call.method=="officeMediaPageV689")OfficeMediaV689.page(source,(args["page"] as? Number)?.toInt()?:0,(args["part"] as? Number)?.toInt()?:0)else{
                                    (args["sourceTokenV700"] as? String)?.let{OfficeDraftV700.verifySource(source,it)}
                                    val target=File(File(cacheDir,"exports").apply{mkdirs()},"office_"+java.util.UUID.randomUUID()+"."+source.extension)
                                    OfficeEditorV679.save(source,target,args["changes"] as? Map<*,*> ?: error("Missing edits"))
                                    target.absolutePath
                                }
                                runOnUiThread{result.success(value)}
                            }catch(e:Exception){runOnUiThread{result.error("OFFICE679",e.message,null)}}
                        }
                    }
                    "convertV66" -> {
                        val args=call.arguments as? Map<*,*> ?: emptyMap<String,Any>()
                        executeProgressV64 {
                            try{
                                OperationProgressV64.check()
                                val paths=ConversionsV66(this,::decodeOrientedBitmap).run(args)
                                OperationProgressV64.finish()
                                runOnUiThread{result.success(paths)}
                            }catch(e:Exception){runOnUiThread{result.error("CONVERT66",e.message,null)}}
                            catch(e:OutOfMemoryError){runOnUiThread{result.error("CONVERT66_MEMORY","Dosya cihaz belleği için çok büyük.",null)}}
                        }
                    }
                    "vaultV669" -> {
                        val args=call.arguments as? Map<*,*> ?: emptyMap<String,Any>()
                        val action=args["action"] as? String ?: ""
                        if(android.os.Build.VERSION.SDK_INT<30){
                            result.error("VAULT669","Android 11+ required.",null)
                        }else{
                            val authenticators=android.hardware.biometrics.BiometricManager.Authenticators.BIOMETRIC_STRONG or android.hardware.biometrics.BiometricManager.Authenticators.DEVICE_CREDENTIAL
                            val manager=getSystemService(android.hardware.biometrics.BiometricManager::class.java)
                            if(manager==null||manager.canAuthenticate(authenticators)!=android.hardware.biometrics.BiometricManager.BIOMETRIC_SUCCESS){
                                result.error("VAULT669","Secure screen lock required.",null)
                            }else try{
                                val prompt=android.hardware.biometrics.BiometricPrompt.Builder(this)
                                    .setTitle("TospikPDF")
                                    .setSubtitle(when(java.util.Locale.getDefault().language){"tr"->"Şifreli kasa";"de"->"Verschlüsselter Tresor";else->"Encrypted vault"})
                                    .setAllowedAuthenticators(authenticators).build()
                                prompt.authenticate(android.os.CancellationSignal(),mainExecutor,object:android.hardware.biometrics.BiometricPrompt.AuthenticationCallback(){
                                    override fun onAuthenticationError(errorCode:Int,errString:CharSequence){result.error("VAULT669_AUTH",errString.toString(),null)}
                                    override fun onAuthenticationSucceeded(auth:android.hardware.biometrics.BiometricPrompt.AuthenticationResult){
                                        ioExecutor.execute{
                                            try{
                                                val v=SecureVaultV669(this@MainActivity)
                                                val value:Any=when(action){
                                                    "list"->v.list()
                                                    "add"->v.add(args["path"] as? String ?: "",args["name"] as? String ?: "")
                                                    "export"->v.export(args["id"] as? String ?: "")
                                                    "delete"->v.delete(args["id"] as? String ?: "")
                                                    else->error("Unknown vault action.")
                                                }
                                                runOnUiThread{result.success(value)}
                                            }catch(e:Exception){runOnUiThread{result.error("VAULT669",e.message,null)}}
                                        }
                                    }
                                })
                            }catch(e:Exception){result.error("VAULT669",e.message,null)}
                        }
                    }
                    "smartV669" -> {
                        val args=call.arguments as? Map<*,*> ?: emptyMap<String,Any>()
                        val action=args["action"] as? String ?: ""
                        val path=args["path"] as? String ?: ""
                        executeProgressV64 {
                            try{
                                OperationProgressV64.check()
                                val smart=SmartDocumentsV669(this,::decodeOrientedBitmap)
                                val value:Any=when(action){
                                    "analyze"->smart.analyze(path){ProRulesV65.receiptRows(canvasOcrV49(path,0))}
                                    "blankPages"->smart.blankPages(path)
                                    "removeBlank"->smart.removeBlank(path,(args["pages"] as? List<*>)?.map{(it as Number).toInt()}?:emptyList())
                                    "jobs"->smart.jobs()
                                    "prepare"->smart.prepare(path,args["stages"] as? List<*> ?: emptyList<Any>(),args["name"] as? String ?: File(path).name)
                                    "resume"->smart.resume(args["id"] as? String ?: "")
                                    "version"->smart.version(args["id"] as? String ?: "",(args["index"] as? Number)?.toInt() ?: 0)
                                    "deleteJob"->smart.deleteJob(args["id"] as? String ?: "")
                                    "templates"->smart.templates()
                                    "saveTemplate"->smart.saveTemplate(args["name"] as? String ?: "",args["stages"] as? List<*> ?: emptyList<Any>())
                                    "receipts"->smart.receipts()
                                    "deleteReceipt"->{smart.deleteReceipt(args["id"] as? String ?: "");true}
                                    "receiptReport"->smart.receiptReport(args["format"] as? String ?: "csv",args["language"] as? String ?: "tr")
                                    else->error("Unknown Smart Workflow action.")
                                }
                                OperationProgressV64.finish();runOnUiThread{result.success(value)}
                            }catch(e:Exception){runOnUiThread{result.error("SMART669",e.message,null)}}
                            catch(e:OutOfMemoryError){runOnUiThread{result.error("SMART669_MEMORY","Document too large for device memory.",null)}}
                        }
                    }
                    "professionalV65" -> {
                        val args=call.arguments as? Map<*,*> ?: emptyMap<String,Any>()
                        val action=args["action"] as? String ?: ""
                        val path=args["path"] as? String ?: ""
                        executeProgressV64 {
                            try{
                                OperationProgressV64.check()
                                val engine=ProfessionalV65(this)
                                val value:Any=when(action){
                                    "fields"->engine.fields(path)
                                    "detectFields"->{
                                        val page=(args["page"] as? Number)?.toInt()?:0
                                        val regions=try{canvasOcrV49(path,page,detail=true)}catch(_:Exception){emptyList<Map<String,Any>>()}
                                        val ocr=SmartRulesV669.formCandidates(regions,page)
                                        val png=renderReaderPage(path,page,1400)
                                        val bitmap=BitmapFactory.decodeByteArray(png,0,png.size)?:error("Page unavailable")
                                        try{
                                            val pixels=IntArray(bitmap.width*bitmap.height)
                                            bitmap.getPixels(pixels,0,bitmap.width,0,0,bitmap.width,bitmap.height)
                                            val geometry=SmartRulesV669.boxFieldsV673(pixels,bitmap.width,bitmap.height,page)
                                            val rules=SmartRulesV669.ruledFieldsV672(pixels,bitmap.width,bitmap.height,page)+
                                                SmartRulesV669.contrastFieldsV683(pixels,bitmap.width,bitmap.height,page)
                                            val detected=SmartRulesV669.validatedFormV683(ocr,geometry,rules,regions,page)
                                            if(detected.isNotEmpty())detected else {
                                                // Retain learned table recognition as a fallback, but
                                                // only show empty cells with independent nearby label evidence.
                                                val wordRegions=regions.mapNotNull{r->
                                                    val value=r["text"] as? String?:return@mapNotNull null
                                                    fun n(k:String)=(r[k] as? Number)?.toDouble()?:0.0
                                                    OfficeDocuments.PositionedText(value,n("x")*bitmap.width,n("y")*bitmap.height,n("width")*bitmap.width,n("height")*bitmap.height,n("height")*bitmap.height,"Arial",false,false)
                                                }
                                                val grid=TableModelV681.grid(this,bitmap,pixels,bitmap.width.toDouble(),bitmap.height.toDouble(),wordRegions)
                                                val candidates=grid?.let{g->g.cells.mapNotNull{c->
                                                    if(c.text.isNotBlank())return@mapNotNull null
                                                    val x=g.x[c.col].toDouble()/bitmap.width;val y=g.y[c.row].toDouble()/bitmap.height
                                                    val w=(g.x[c.col+c.cols]-g.x[c.col]).toDouble()/bitmap.width
                                                    val h=(g.y[c.row+c.rows]-g.y[c.row]).toDouble()/bitmap.height
                                                    if(w !in 0.03..0.55||h !in 0.009..0.065||c.borders==0)return@mapNotNull null
                                                    mapOf<String,Any>("name" to "grid/$page/${c.row}/${c.col}","kind" to "text","value" to "","options" to emptyList<String>(),"candidate" to true,"page" to page,"x" to x+.003,"y" to y+.002,"w" to w-.006,"h" to h-.004)
                                                }}?:emptyList()
                                                SmartRulesV669.validatedFormV683(emptyList(),emptyList(),candidates,regions,page)
                                            }
                                        }finally{bitmap.recycle()}
                                    }
                                    "fillDetected"->{
                                        val nativeValues=args["nativeValues"] as? Map<*,*> ?: emptyMap<String,String>()
                                        val base=if(nativeValues.isEmpty())path else engine.fill(path,nativeValues)
                                        try{SmartDocumentsV669(this,::decodeOrientedBitmap).fillDetected(base,args["entries"] as? List<*> ?: emptyList<Any>())}
                                        finally{if(base!=path)File(base).delete()}
                                    }
                                    "sensitive"->{
                                        val page=(args["page"] as? Number)?.toInt()?:0
                                        SmartRulesV669.sensitive(canvasOcrV49(path,page,detail=true),page)
                                    }
                                    "textDiff"->{
                                        val page=(args["page"] as? Number)?.toInt()?:0
                                        val other=args["other"] as? String ?: ""
                                        fun read(p:String):String=engine.text(p,page).ifBlank{
                                            ProRulesV65.receiptRows(canvasOcrV49(p,page,detail=true))
                                        }
                                        SmartRulesV669.diff(read(path),read(other))
                                    }
                                    "receiptHints"->{
                                        val page=(args["page"] as? Number)?.toInt() ?: 0
                                        val retry=args["enhanced"]==true
                                        val embedded=engine.text(path,page)
                                        val original=SmartRulesV669.receipt(embedded)
                                        fun complete(r:Map<String,Any>)=listOf("seller","date","total").all{!r[it]?.toString().isNullOrBlank()}
                                        if(!retry&&complete(original))original else {
                                            val passes=mutableListOf<Map<String,Any>>()
                                            if(embedded.isNotBlank())passes.add(original)
                                            val recognized=ProRulesV65.receiptRows(canvasOcrV49(path,page,detail=true,receiptMode=true))
                                            val first=SmartRulesV669.receipt(recognized);passes.add(first)
                                            if(retry||!complete(first)){
                                                try{
                                                    val enhanced=ProRulesV65.receiptRows(canvasOcrV49(path,page,detail=true,receiptMode=true,receiptEnhanced=true))
                                                    if(enhanced.isNotBlank()&&enhanced!=recognized)passes.add(SmartRulesV669.receipt(enhanced))
                                                }catch(_:Exception){/* Preserve successful first pass. */}
                                            }
                                            SmartRulesV669.mergeReceiptsV671(passes)
                                        }
                                    }
                                    "receipt"->{
                                        val values=args["values"] as? Map<*,*> ?: emptyMap<String,Any>()
                                        val out=engine.receipt(values)
                                        if(args["archive"]==true)SmartDocumentsV669(this,::decodeOrientedBitmap).saveReceipt(path,values,args["items"] as? List<*> ?: emptyList<Any>(),(args["page"] as? Number)?.toInt()?:0)
                                        out
                                    }
                                    "bookmark"->engine.bookmark(path,(args["page"] as? Number)?.toInt())
                                    "note"->engine.note(path,(args["page"] as? Number)?.toInt() ?: 0,args["text"] as? String ?: "")
                                    "fill"->engine.fill(path,args["values"] as? Map<*,*> ?: emptyMap<String,Any>())
                                    "text"->{
                                        val page=(args["page"] as? Number)?.toInt() ?: 0
                                        engine.text(path,page).ifBlank{
                                            canvasOcrV49(path,page).joinToString("\n"){it["text"]?.toString().orEmpty()}
                                        }
                                    }
                                    "target"->engine.target(path,(args["bytes"] as? Number)?.toLong() ?: 0L)
                                    "redact"->engine.redact(path,args["masks"] as? List<*> ?: emptyList<Any>())
                                    "images"->engine.images(path)
                                    "compare"->engine.compare(path,args["other"] as? String ?: "")
                                    "compareReport"->engine.compareReport(path,args["other"] as? String ?: "")
                                    else->error("Bilinmeyen profesyonel araç.")
                                }
                                OperationProgressV64.finish();runOnUiThread{result.success(value)}
                            }catch(e:Exception){runOnUiThread{result.error("PRO65",e.message ?: "İşlem tamamlanamadı.",null)}}
                            catch(e:OutOfMemoryError){runOnUiThread{result.error("PRO65_MEMORY","Belge cihaz belleği için çok büyük.",null)}}
                        }
                    }
                    "idQualityV675" -> {
                        val path=call.argument<String>("path").orEmpty()
                        ioExecutor.execute{
                            try{
                                val bitmap=decodeOrientedBitmap(path,480)
                                try{
                                    val w=bitmap.width;val h=bitmap.height
                                    val pixels=IntArray(w*h);bitmap.getPixels(pixels,0,w,0,0,w,h)
                                    var sum=0.0;var square=0.0;var n=0
                                    fun gray(i:Int):Int{val p=pixels[i];return (77*((p shr 16) and 255)+150*((p shr 8) and 255)+29*(p and 255)) shr 8}
                                    for(y in h/10+1 until h-h/10-1)for(x in w/10+1 until w-w/10-1){
                                        val i=y*w+x;val l=(4*gray(i)-gray(i-1)-gray(i+1)-gray(i-w)-gray(i+w)).toDouble()
                                        sum+=l;square+=l*l;n++
                                    }
                                    val variance=if(n>0)square/n-(sum/n)*(sum/n)else 0.0
                                    val response=mapOf("glare" to SmartRulesV669.glareV671(pixels,w,h),"lowDetail" to (variance<75.0),"small" to (minOf(w,h)<200))
                                    runOnUiThread{result.success(response)}
                                }finally{bitmap.recycle()}
                            }catch(e:Exception){runOnUiThread{result.error("ID_QUALITY",e.message,null)}}
                        }
                    }
                    "bookGutterLineV671", "idGlareV671" -> {
                        val path=call.argument<String>("path")?:""
                        val glare=call.method=="idGlareV671"
                        ioExecutor.execute{
                            try{
                                val value:Any=if(glare){
                                    val bmp=decodeOrientedBitmap(path,320)
                                    try{val pixels=IntArray(bmp.width*bmp.height);bmp.getPixels(pixels,0,bmp.width,0,0,bmp.width,bmp.height);SmartRulesV669.glareV671(pixels,bmp.width,bmp.height)}finally{bmp.recycle()}
                                }else ProfessionalV65(this).bookGutterLineV671(path)
                                runOnUiThread{result.success(value)}
                            }catch(e:Exception){runOnUiThread{result.error("SCAN_QUALITY",e.message,null)}}
                        }
                    }
                    "rotateBookV696", "bookSidewaysV696" -> {
                        val path=call.argument<String>("path").orEmpty()
                        val quarter=call.argument<Int>("quarter")?:0
                        ioExecutor.execute{
                            try{val pro=ProfessionalV65(this);val value:Any=if(call.method=="rotateBookV696")pro.rotateBookV696(path,quarter)else pro.bookSidewaysV696(path)
                                runOnUiThread{result.success(value)}
                            }catch(e:Exception){runOnUiThread{result.error("BOOK_ORIENTATION",e.message,null)}}
                        }
                    }
                    "bookGutterV670" -> {
                        val path=call.argument<String>("path")?:""
                        ioExecutor.execute{
                            try{val ratio=ProfessionalV65(this).bookGutterV670(path);runOnUiThread{result.success(ratio)}}
                            catch(e:Exception){runOnUiThread{result.error("BOOK_GUTTER",e.message,null)}}
                        }
                    }
                    "splitBookV65" -> {
                        val path=call.argument<String>("path").orEmpty()
                        ioExecutor.execute{
                            try{val paths=ProfessionalV65(this).splitBook(path,call.argument<Number>("ratio")?.toDouble(),call.argument<Number>("bottomRatio")?.toDouble(),call.argument<Boolean>("dewarpV675")==true);runOnUiThread{result.success(paths)}}
                            catch(e:Exception){runOnUiThread{result.error("BOOK65",e.message,null)}}
                        }
                    }
                    "ttsStopV65" -> { ttsGenerationV65++;ttsV65?.stop();result.success(null) }
                    "ttsSpeakV65" -> {
                        val text=call.argument<String>("text").orEmpty().take(40000)
                        val lang=call.argument<String>("lang") ?: "tr"
                        val generation=++ttsGenerationV65
                        fun speak(){
                            try{
                                val engine=ttsV65 ?: error("Ses motoru yok.")
                                val locale=java.util.Locale.forLanguageTag(lang)
                                val voice=engine.voices?.firstOrNull{!it.isNetworkConnectionRequired && it.locale.language==locale.language}
                                    ?: error("Bu dil için çevrimdışı Android ses paketi yükleyin.")
                                check(engine.setVoice(voice)==android.speech.tts.TextToSpeech.SUCCESS){"Ses seçilemedi."}
                                engine.stop()
                                val limit=minOf(2000,android.speech.tts.TextToSpeech.getMaxSpeechInputLength())
                                text.chunked(limit).forEachIndexed{i,chunk->
                                    check(engine.speak(chunk,if(i==0)android.speech.tts.TextToSpeech.QUEUE_FLUSH else android.speech.tts.TextToSpeech.QUEUE_ADD,null,"tospik65-$i")==android.speech.tts.TextToSpeech.SUCCESS){"Ses okunamadı."}
                                }
                                result.success(null)
                            }catch(e:Exception){result.error("TTS65",e.message,null)}
                        }
                        if(text.isBlank())result.error("TTS65","Okunabilir metin yok.",null)
                        else if(ttsReadyV65)speak()
                        else if(ttsV65!=null)result.error("TTS65","Ses motoru hazırlanıyor.",null)
                        else ttsV65=android.speech.tts.TextToSpeech(this){status->
                            runOnUiThread{
                                ttsReadyV65=status==android.speech.tts.TextToSpeech.SUCCESS
                                if(ttsReadyV65){if(generation==ttsGenerationV65)speak()else result.success(null)}else{ttsV65?.shutdown();ttsV65=null;result.error("TTS65","Android ses motoru kullanılamıyor.",null)}
                            }
                        }
                    }
                    "resetProgressV64" -> { OperationProgressV64.reset();result.success(null) }
                    "progressV64" -> result.success(OperationProgressV64.get())
                    "progressDetailV689" -> result.success(OperationProgressV64.detail())
                    "engineMetricsV699" -> result.success(EngineRuntimeV699.snapshot())
                    "cancelProgressV66" -> result.success(OperationProgressV64.cancel(call.argument<Number>("taskId")?.toLong()))
                    "cloudV64" -> {
                        val provider=call.argument<String>("provider").orEmpty()
                        val action=call.argument<String>("action").orEmpty()
                        val accountId=call.argument<String>("accountId").orEmpty()
                        val folder=call.argument<String>("folder").orEmpty()
                        val site=call.argument<String>("site").orEmpty()
                        val id=call.argument<String>("id").orEmpty()
                        val name=call.argument<String>("name").orEmpty()
                        val path=call.argument<String>("path").orEmpty()
                        if(action in listOf("connect","status","cancel")){
                            try{
                                if(action=="connect")cloudV64.connect(provider,call.argument<Boolean>("fullRead")!=false,accountId,call.argument<Boolean>("fullWrite")==true,call.argument<String>("clientId").orEmpty())
                                if(action=="cancel")cloudV64.cancel(provider)
                                result.success(cloudV64.status(provider,accountId))
                            }catch(e:Exception){result.error("CLOUD_V64",e.message,null)}
                        }else (if(action in listOf("thumbnail","avatar"))cloudThumbExecutorV662 else cloudExecutorV64).execute{
                            try{
                                val value:Any?=if(action=="accounts")cloudV64.accounts(provider) else cloudV64.withAccount(provider,accountId){
                                    when(action){
                                        "account"->cloudV64.account(provider)
                                        "list"->cloudV64.list(provider,folder,site,call.argument<String>("cursor").orEmpty())
                                        "download"->cloudV64.download(provider,id,name,site)
                                        "thumbnail"->cloudV64.thumbnail(provider,id,name,site,call.argument<String>("modified").orEmpty(),(call.argument<Number>("size"))?.toLong()?:-1L,call.argument<String>("mime").orEmpty(),call.argument<String>("thumbnail").orEmpty())
                                        "avatar"->cloudV64.avatar(provider)
                                        "upload"->{cloudV64.upload(provider,folder,site,path,name);true}
                                        "mkdir"->{cloudV64.createFolder(provider,folder,site,name);true}
                                        "favorite"->{cloudV64.favorite(provider,id,call.argument<Boolean>("value")==true);true}
                                        "disconnect"->{cloudV64.disconnect(provider);true}
                                        "rename","delete","move","copy"->{cloudV64.mutate(provider,action,id,name,folder,site,call.argument<String>("target").orEmpty());true}
                                        else->error("Bilinmeyen bulut işlemi.")
                                    }
                                }
                                runOnUiThread{result.success(value)}
                            }catch(e:Exception){runOnUiThread{result.error("CLOUD_V64",e.message?:"Bulut işlemi tamamlanamadı.",null)}}
                            catch(e:OutOfMemoryError){runOnUiThread{result.error("CLOUD_V64","Önizleme cihaz belleği için çok büyük.",null)}}
                        }
                    }
                    "cloudIconV58" -> {
                        val pkg=when(call.argument<String>("provider")){
                            "Google Drive"->"com.google.android.apps.docs"
                            "Dropbox"->"com.dropbox.android"
                            "OneDrive"->"com.microsoft.skydrive"
                            "SharePoint"->"com.microsoft.sharepoint"
                            else->null
                        }
                        try{
                            require(pkg!=null)
                            val icon=packageManager.getApplicationIcon(pkg)
                            val bitmap=Bitmap.createBitmap(96,96,Bitmap.Config.ARGB_8888)
                            try{icon.setBounds(0,0,96,96);icon.draw(Canvas(bitmap))
                                result.success(ByteArrayOutputStream().use{bitmap.compress(Bitmap.CompressFormat.PNG,100,it);it.toByteArray()})
                            }finally{bitmap.recycle()}
                        }catch(_:Exception){result.success(null)}
                    }
                    "facebookSignInV600" -> facebookV600.signIn(result)
                    "facebookClearV600" -> facebookV600.clear(result)
                    "openCloudAccountV600" -> {
                        val pkg=when(call.argument<String>("provider")){
                            "Google Drive"->"com.google.android.apps.docs"
                            "Dropbox"->"com.dropbox.android"
                            "OneDrive"->"com.microsoft.skydrive"
                            "SharePoint"->"com.microsoft.sharepoint"
                            else->null
                        }
                        try{
                            val intent=pkg?.let{packageManager.getLaunchIntentForPackage(it)}
                            if(intent==null)result.success(false)
                            else{startActivity(intent);result.success(true)}
                        }catch(_:Exception){result.success(false)}
                    }
                    "googleSignInV59" -> googleAccountV59.signIn(call.argument<String>("clientId") ?: "", result)
                    "googleClearV59" -> googleAccountV59.clear(result)
                    "accountPhotoV591" -> {
                        val owner=call.argument<String>("owner") ?: ""
                        val action=call.argument<String>("action") ?: ""
                        val value=call.argument<String>("value") ?: ""
                        ioExecutor.execute{
                            try{
                                require(owner.isNotBlank() && owner.length<=512)
                                val slot=java.security.MessageDigest.getInstance("SHA-256").digest(owner.toByteArray(Charsets.UTF_8)).joinToString("") { "%02x".format(it.toInt() and 255) }
                                val vault=AccountVaultV58(this,slot)
                                val out=when(action){"read"->vault.read();"write"->{require(value.length<=1000000);vault.write(value);null};"clear"->{vault.clear();null};else->error("Invalid action")}
                                runOnUiThread{result.success(out)}
                            }catch(_:Exception){runOnUiThread{result.error("PHOTO_VAULT","Photo storage unavailable",null)}}
                        }
                    }
                    "accountVaultV58" -> {
                        val action=call.argument<String>("action") ?: ""
                        val value=call.argument<String>("value") ?: ""
                        ioExecutor.execute{
                            try{
                                val vault=AccountVaultV58(this)
                                val out=when(action){"read"->vault.read();"write"->{vault.write(value);null};"clear"->{vault.clear();null};else->error("Invalid action")}
                                runOnUiThread{result.success(out)}
                            }catch(e:Exception){runOnUiThread{result.error("VAULT","Secure storage unavailable",null)}}
                        }
                    }
                    "profileCameraV58" -> {
                        if(pendingResult!=null){result.error("BUSY","Picker active",null);return@setMethodCallHandler}
                        try{pendingResult=result;startActivityForResult(Intent(android.provider.MediaStore.ACTION_IMAGE_CAPTURE),reqProfileV58)}
                        catch(e:Exception){pendingResult=null;result.error("CAMERA",e.message,null)}
                    }
                    "openHttpsV58" -> {
                        try {
                            val uri=Uri.parse(call.argument<String>("url") ?: "")
                            require(uri.scheme=="https" && !uri.host.isNullOrBlank())
                            startActivity(Intent(Intent.ACTION_VIEW,uri))
                            result.success(null)
                        }catch(e:Exception){result.error("BROWSER",e.message,null)}
                    }
                    "runExtraTool" -> {
                        val args = call.arguments as? Map<*, *> ?: emptyMap<String, Any>()
                        val tool = args["tool"] as? String ?: ""
                        executeProgressV64 {
                            try {
                                OperationProgressV64.check()
                                val outputs = ExtraTools(this, { path, size -> decodeOrientedBitmap(path, size) },
                                    { uri -> readMetaAndCache(Uri.parse(uri))["cachedPath"] as String }).run(tool,args)
                                OperationProgressV64.finish(); runOnUiThread { result.success(outputs) }
                            } catch (e: Exception) {
                                Log.e("TospikTools", tool, e)
                                runOnUiThread { result.error("TOOL_ERR", e.message ?: "İşlem başarısız.", null) }
                            }
                        }
                    }
                    "requestCameraPermission" -> {
                        if (ContextCompat.checkSelfPermission(this, Manifest.permission.CAMERA)
                            == PackageManager.PERMISSION_GRANTED
                        ) {
                            result.success(true)
                        } else {
                            pendingPermResult = result
                            ActivityCompat.requestPermissions(this, arrayOf(Manifest.permission.CAMERA), reqCamPerm)
                        }
                    }
                    "setFlashMode" -> {
                        val modeStr = call.argument<String>("mode") ?: "auto"
                        val flashMode = parseFlashMode(modeStr)
                        CameraXBridge.currentFlashMode = flashMode
                        CameraXBridge.activeImageCapture?.flashMode = flashMode
                        result.success(true)
                    }
                    "setAutoCaptureEnabled" -> {
                        val enabled = call.argument<Boolean>("enabled") == true
                        CameraXBridge.autoCaptureEnabled = enabled
                        CameraXBridge.autoEnabledAt = SystemClock.elapsedRealtime()
                        result.success(true)
                    }
                    "setLiveScanPausedV598" -> {
                        synchronized(CameraXBridge){
                            CameraXBridge.scanPausedV598 = call.argument<Boolean>("paused") == true
                            CameraXBridge.scanEpochV598++
                            CameraXBridge.scanState = LiveDocumentState()
                        }
                        result.success(null)
                    }
                    "setLiveCodeModeV677" -> {
                        synchronized(CameraXBridge){
                            CameraXBridge.codeModeV677=call.argument<Boolean>("enabled")==true
                            CameraXBridge.codeFramesV695=0L;CameraXBridge.codeLastMsV695=0L
                            CameraXBridge.codesV677=emptyList()
                            CameraXBridge.codeFormatsV693=emptyMap()
                            CameraXBridge.codePreviewV698=null
                            CameraXBridge.scanEpochV598++
                            CameraXBridge.scanState=LiveDocumentState()
                        }
                        result.success(null)
                    }
                    "getLiveScanState" -> {
                        val state = CameraXBridge.scanState
                        val now = SystemClock.elapsedRealtime()
                        val ready = CameraXBridge.activeImageCapture != null &&
                            CameraXBridge.activePreviewView?.previewStreamState?.value == PreviewView.StreamState.STREAMING
                        val detected = ready && state.corners.size == 4 && now >= state.timestamp &&
                            now - state.timestamp < (if (state.fresh) 650L else LiveQuadTrackerV475.HOLD_MS)
                        val stable = detected && state.fresh && LiveScanRulesV472.stableV594(state.stabilityCount, state.stableSince, state.timestamp, now)
                        val autoOk = !CameraXBridge.scanPausedV598 && CameraXBridge.autoCaptureEnabled && stable && now - CameraXBridge.autoEnabledAt >= 170L
                        val statusText = when {
                            !ready -> "Kamera hazırlanıyor..."
                            !detected && state.lowLight -> "Işık yetersiz. Belgeyi aydınlatın."
                            !detected -> "Dört köşesi görünen belgeyi yaklaştırın."
                            !stable -> "Belge bulundu. Hazırlanıyor..."
                            else -> "Belge sabitlendi."
                        }
                        val (codes,codeEpoch)=synchronized(CameraXBridge){CameraXBridge.codeFormatsV693 to CameraXBridge.scanEpochV598}
                        result.success(mapOf(
                            "ready" to ready, "error" to CameraXBridge.lastError,
                            "codesV677" to codes.keys.toList(),
                            "codeFormatsV693" to codes,
                            "codeEpochV697" to codeEpoch,
                            "codeFramesV695" to CameraXBridge.codeFramesV695,
                            "codeLastMsV695" to CameraXBridge.codeLastMsV695,
                            "zoomV695" to (CameraXBridge.activeCamera?.cameraInfo?.zoomState?.value?.zoomRatio?:1f),
                            "minZoomV695" to (CameraXBridge.activeCamera?.cameraInfo?.zoomState?.value?.minZoomRatio?:1f),
                            "maxZoomV695" to (CameraXBridge.activeCamera?.cameraInfo?.zoomState?.value?.maxZoomRatio?:1f),
                            "detected" to detected, "stable" to stable,
                            "freshDetection" to (detected && state.fresh), "frameTimestamp" to state.observedAt,
                            "stabilityCount" to state.stabilityCount, "imageAspectV669" to state.imageAspectV669,
                            "lowLight" to state.lowLight,
                            "autoCaptureEnabled" to CameraXBridge.autoCaptureEnabled,
                            "shouldAutoCapture" to autoOk, "statusText" to statusText,
                            "corners" to if (detected) state.corners else emptyList<List<Double>>()
                        ))
                    }
                    "scanTextV675" -> {
                        val path=call.argument<String>("path").orEmpty()
                        scanOcrExecutorV684.execute{
                            try{
                                val bitmap=decodeOrientedBitmap(path,2200)
                                val reader=TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)
                                try{
                                    // Await ML Kit completion before releasing its input.
                                    fun recognize(input:Bitmap):com.google.mlkit.vision.text.Text{
                                        val owned=input.copy(Bitmap.Config.ARGB_8888,false)?:error("OCR bitmap copy failed")
                                        val task=try{reader.process(InputImage.fromBitmap(owned,0))}catch(e:Exception){owned.recycle();throw e}
                                        try{return Tasks.await(task,12,java.util.concurrent.TimeUnit.SECONDS)}
                                        finally{if(task.isComplete)owned.recycle()else task.addOnCompleteListener{owned.recycle()}}
                                    }
                                    fun confidence(t:com.google.mlkit.vision.text.Text)=t.textBlocks.flatMap{it.lines}.flatMap{it.elements}.map{it.confidence.toDouble()}.average()
                                    fun score(t:com.google.mlkit.vision.text.Text)=OcrQualityV684.score(t.text,confidence(t))
                                    var bestBitmap=bitmap
                                    var best=recognize(bitmap)
                                    try{
                                        val count=best.textBlocks.flatMap{it.lines}.sumOf{it.elements.size}
                                        if(!OcrQualityV684.reliable(best.text,confidence(best),count)){
                                            for(angle in listOf(90f,270f,180f)){
                                                val rotated=Bitmap.createBitmap(bitmap,0,0,bitmap.width,bitmap.height,android.graphics.Matrix().apply{postRotate(angle)},true)
                                                try{
                                                    val trial=recognize(rotated)
                                                    if(score(trial)>score(best)*1.12){
                                                        if(bestBitmap!==bitmap)bestBitmap.recycle()
                                                        bestBitmap=rotated;best=trial
                                                    }
                                                }finally{if(rotated!==bestBitmap)rotated.recycle()}
                                                if(OcrQualityV684.reliable(best.text,confidence(best),best.textBlocks.flatMap{it.lines}.sumOf{it.elements.size}))break
                                            }
                                        }
                                        if(!OcrQualityV684.reliable(best.text,confidence(best),best.textBlocks.flatMap{it.lines}.sumOf{it.elements.size})){
                                            OcrRetryV678.contrast(bestBitmap)?.let{alt->
                                                try{val trial=recognize(alt);if(score(trial)>score(best)*1.08){if(bestBitmap!==bitmap)bestBitmap.recycle();bestBitmap=alt;best=trial}}finally{if(alt!==bestBitmap)alt.recycle()}
                                            }
                                        }
                                        val output=best.text
                                        runOnUiThread{result.success(output)}
                                    }finally{if(bestBitmap!==bitmap)bestBitmap.recycle()}
                                }finally{reader.close();bitmap.recycle()}
                            }catch(e:Exception){runOnUiThread{result.error("SCAN_OCR",e.message,null)}}
                            catch(e:OutOfMemoryError){runOnUiThread{result.error("SCAN_OCR_MEMORY","Document too large for device memory.",null)}}
                        }
                    }
                    "exportExtractedTextV685" -> {
                        val text=call.argument<String>("text").orEmpty()
                        val format=call.argument<String>("format").orEmpty()
                        ioExecutor.execute{
                            try{
                                require(text.isNotBlank()&&text.length<=100000&&format in setOf("txt","docx","pdf"))
                                val path=if(format=="txt"){
                                    File(File(cacheDir,"exports").apply{mkdirs()},"ocr_${java.util.UUID.randomUUID()}.txt").apply{writeText(text,Charsets.UTF_8)}.absolutePath
                                }else{
                                    PdfToolsV45(this,::decodeOrientedBitmap).run(mapOf("operation" to if(format=="pdf")"create" else "docx","title" to "","body" to text,"name" to "ocr"))["path"] as String
                                }
                                runOnUiThread{result.success(path)}
                            }catch(e:Exception){runOnUiThread{result.error("OCR_EXPORT",e.message,null)}}
                        }
                    }
                    "loadCodeHistoryV694" -> {
                        val file=File(noBackupFilesDir,"code_history694.json")
                        val raw=try{android.util.AtomicFile(file).openRead().use{if(it.available()<1024*1024)it.reader(Charsets.UTF_8).readText()else "[]"}}catch(_:Exception){"[]"}
                        val list=mutableListOf<Map<String,Any>>()
                        try{
                            val array=org.json.JSONArray(raw)
                            for(i in 0 until minOf(array.length(),100)){
                                val item=array.getJSONObject(i)
                                val v=item.optString("value");val f=item.optString("format")
                                if(CodeHistoryV694.persistable(v,f))list.add(mapOf("value" to v,"format" to f,"time" to item.optLong("time"),"name" to item.optString("name").take(80)))
                            }
                        }catch(_:Exception){}
                        result.success(list)
                    }
                    "saveCodeHistoryV694" -> {
                        val records=call.argument<List<*>>("codes").orEmpty().take(100)
                        val arr=org.json.JSONArray()
                        for(item in records){
                            val m=item as? Map<*,*>?:continue
                            val v=m["value"] as? String?:continue;val f=m["format"] as? String?:continue
                            if(!CodeHistoryV694.persistable(v,f))continue
                            arr.put(org.json.JSONObject().put("value",v).put("format",f).put("time",(m["time"] as? Number)?.toLong()?:0L).put("name",(m["name"] as? String).orEmpty().take(80)))
                        }
                        try{
                            val atomic=android.util.AtomicFile(File(noBackupFilesDir,"code_history694.json"))
                            val out=atomic.startWrite()
                            try{out.write(arr.toString().toByteArray(Charsets.UTF_8));atomic.finishWrite(out)}catch(e:Exception){atomic.failWrite(out);throw e}
                            result.success(null)
                        }catch(_:Exception){result.error("CODE_HISTORY","History could not be saved",null)}
                    }
                    "codePreviewV698" -> {
                        val raw=call.argument<String>("value").orEmpty()
                        val format=call.argument<String>("format").orEmpty()
                        val sample=synchronized(CameraXBridge){CameraXBridge.codePreviewV698?.takeIf{
                            it.value==raw&&it.format==format&&CameraXBridge.codeFormatsV693[raw]==format&&QrActionsV698.previewAllowed(raw,format)
                        }}
                        result.success(sample?.png)
                    }
                    "openCodeProviderV698" -> {
                        try{
                            // Accept ONLY a provider identifier. Never a token, URL, or user-controlled package.
                            val packages=QrActionsV698.providerPackages(call.argument<String>("provider").orEmpty())
                            require(packages.isNotEmpty())
                            val launch=packages.asSequence().mapNotNull{packageManager.getLaunchIntentForPackage(it)}.firstOrNull()
                                ?:error("Provider not installed")
                            startActivity(launch);result.success(null)
                        }catch(_:Exception){result.error("CODE_PROVIDER","Provider unavailable",null)}
                    }
                    "openCodeWifiSettingsV698" -> {
                        try{startActivity(Intent(android.provider.Settings.ACTION_WIFI_SETTINGS));result.success(null)}
                        catch(_:Exception){result.error("CODE_ACTION","Action unavailable",null)}
                    }
                    "codeActionV683" -> {
                        try{
                            val raw=call.argument<String>("value").orEmpty().trim()
                            require(raw.isNotBlank()&&raw.length<=8192&&!CodeHistoryV694.sensitive(raw))
                            if(call.argument<String>("action")!="share")require(raw.none{Character.isISOControl(it)})
                            val uri=Uri.parse(raw)
                            val intent=when(call.argument<String>("action")){
                                "url"->{val target=QrActionsV698.webTarget(raw);require(target.isNotEmpty());Intent(Intent.ACTION_VIEW,Uri.parse(target)).addCategory(Intent.CATEGORY_BROWSABLE)}
                                "tel"->{require(uri.scheme=="tel");Intent(Intent.ACTION_DIAL,uri)}
                                "mail"->{require(uri.scheme=="mailto");Intent(Intent.ACTION_SENDTO,uri)}
                                "sms"->{require(uri.scheme in setOf("sms","smsto"));Intent(Intent.ACTION_SENDTO,uri)}
                                "geo"->{require(uri.scheme=="geo");Intent(Intent.ACTION_VIEW,uri)}
                                "product"->{require(QrActionsV698.retail(raw,call.argument<String>("format").orEmpty()));Intent(Intent.ACTION_VIEW,Uri.parse("https://www.google.com/search").buildUpon().appendQueryParameter("q",raw).build())}
                                "share"->Intent.createChooser(Intent(Intent.ACTION_SEND).setType("text/plain").putExtra(Intent.EXTRA_TEXT,raw),null)
                                else->error("Unsupported action")
                            }
                            startActivity(intent);result.success(null)
                        }catch(_:Exception){result.error("CODE_ACTION","Action unavailable",null)}
                    }
                    "readScanCodesV674" -> {
                        val path=call.argument<String>("path") ?: ""
                        ioExecutor.execute {
                            try{
                                val bitmap=decodeOrientedBitmap(path,2400)
                                try{
                                    val reader=com.google.mlkit.vision.barcode.BarcodeScanning.getClient()
                                    try{
                                        val primary=try{
                                            Tasks.await(reader.process(InputImage.fromBitmap(bitmap,0)),25,TimeUnit.SECONDS)
                                                .mapNotNull{code->code.rawValue?.take(8192)}.distinct().take(30)
                                        }catch(e:Exception){
                                            val fallback=BarcodeFallbackV678.bitmap(bitmap)
                                            if(fallback.isEmpty())throw e
                                            fallback
                                        }
                                        val values=primary.ifEmpty{BarcodeFallbackV678.bitmap(bitmap)}
                                        runOnUiThread{result.success(values)}
                                    }finally{reader.close()}
                                }finally{bitmap.recycle()}
                            }catch(e:Exception){runOnUiThread{result.error("SCAN_CODE_ERR",e.message,null)}}
                        }
                    }
                    "cancelCountV706" -> result.success(countJobsV706.cancel(call.argument<String>("requestIdV706") ?: ""))
                    "prepareCountV705", "countObjectsV705", "exportCountV705" -> {
                        val path=call.argument<String>("path") ?: ""
                        val method=call.method
                        val selection=call.argument<List<*>>("selection") ?: emptyList<Any>()
                        val threshold=(call.argument<Number>("threshold") ?: .91).toDouble()
                        val shapeV706=call.argument<Boolean>("shapeV706")==true
                        val contourV711=call.argument<Boolean>("contourV711")==true
                        val regionV711=call.argument<List<*>>("regionV711") ?: emptyList<Any>()
                        val regionQuadV712=call.argument<List<*>>("regionQuadV712") ?: emptyList<Any>()
                        val sampleQuadV712=call.argument<List<*>>("sampleQuadV712") ?: emptyList<Any>()
                        val automaticV712=call.argument<Boolean>("automaticV712")==true
                        val marks=call.argument<List<*>>("marks") ?: emptyList<Any>()
                        val format=call.argument<String>("format") ?: "PNG"
                        val label=call.argument<String>("label") ?: "Total"
                        val requestId=call.argument<String>("requestIdV706") ?: java.util.UUID.randomUUID().toString()
                        val countJob=try{if(method=="countObjectsV705")countJobsV706.register(requestId) else null}catch(e:Exception){result.error("COUNT_REQUEST_V706","Invalid count request",null);return@setMethodCallHandler}
                        try { countExecutorV706.execute {
                            try {
                                countJob?.attach()
                                require(File(path).isFile) { "Image not found." }
                                val bitmap=decodeOrientedBitmap(path,when(method){"countObjectsV705"->720;"prepareCountV705"->1600;else->2400})
                                try {
                                    val value=when(method){
                                        "prepareCountV705"->CountStudioV705.preview(bitmap,File(cacheDir,"scans/count"))
                                        "countObjectsV705"->EngineRuntimeV699.begin("object_count",bitmap.allocationByteCount.toLong()+5L*bitmap.width*bitmap.height).use{countJob?.check();CountStudioV705.count(bitmap,selection,threshold,shapeV706,contourV711,regionV711,regionQuadV712,sampleQuadV712,automaticV712).also{countJob?.check()}}
                                        else->CountStudioV705.export(bitmap,marks,format,label,File(cacheDir,"exports"))
                                    }
                                    runOnUiThread{result.success(value)}
                                } finally {bitmap.recycle()}
                            } catch(e:Exception){runOnUiThread{result.error("COUNT_V705",e.message,null)}}
                            catch(e:OutOfMemoryError){runOnUiThread{result.error("COUNT_MEMORY_V705","Image is too large for device memory.",null)}}
                            finally{if(countJob!=null){countJob.detach();countJobsV706.remove(requestId,countJob)}}
                        } } catch(e:java.util.concurrent.RejectedExecutionException){if(countJob!=null)countJobsV706.remove(requestId,countJob);result.error("COUNT_BUSY_V706","Count worker busy.",null)}
                    }
                    "normalizeScanImage" -> {
                        val path = call.argument<String>("path") ?: ""
                        ioExecutor.execute {
                            try {
                                val bitmap = decodeOrientedBitmap(path, 3600)
                                val out = File(File(cacheDir, "scans").apply { mkdirs() }, "import_${System.nanoTime()}.jpg")
                                try {
                                    FileOutputStream(out).use { check(bitmap.compress(Bitmap.CompressFormat.JPEG, 98, it)) }
                                } finally { bitmap.recycle() }
                                runOnUiThread { result.success(out.absolutePath) }
                            } catch (e: Exception) {
                                runOnUiThread { result.error("SCAN_IMAGE_ERR", e.message, null) }
                            }
                        }
                    }
                    "detectDocumentCorners" -> {
                        val path = call.argument<String>("path") ?: ""
                        val seed = parseCaptureQuad(call.argument<List<*>>("seed"))
                        ioExecutor.execute {
                            try {
                                val pts = detectCornersFromPath(path, seed, allowFallback = false, partialGallery = call.argument<Boolean>("partialGallery") ?: false)
                                runOnUiThread { result.success(pts) }
                            } catch (e: Exception) {
                                runOnUiThread { result.error("EDGE_ERR", e.message, null) }
                            }
                        }
                    }
                    "cropPreviewPage" -> {
                        val path = call.argument<String>("path") ?: ""
                        val filter = call.argument<String>("filter") ?: "original"
                        val rotateDeg = call.argument<Int>("rotateDeg") ?: 0
                        val contrast = (call.argument<Number>("contrast") ?: 1.0f).toFloat()
                        val brightness = (call.argument<Number>("brightness") ?: 0.0f).toFloat()
                        val perspective = call.argument<Boolean>("distortionEnabled") ?: true
                        val maxSide = (call.argument<Int>("maxSide") ?: 2000).coerceIn(240,2200)
                        val rawCorners = call.argument<List<*>>("corners") ?: emptyList<Any>()
                        ioExecutor.execute {
                            try {
                                val src = decodeOrientedBitmap(path, maxSide)
                                val corners = rawCorners.mapNotNull { corner ->
                                    val pair = corner as? List<*> ?: return@mapNotNull null
                                    val x = (pair.getOrNull(0) as? Number)?.toDouble() ?: return@mapNotNull null
                                    val y = (pair.getOrNull(1) as? Number)?.toDouble() ?: return@mapNotNull null
                                    listOf(x, y)
                                }
                                val processed = try { applyPerspectiveAndFilter(src, corners, filter, rotateDeg, contrast, brightness, perspective, call.argument<Boolean>("sharpenV675")==true) } finally { src.recycle() }
                                val outDir = File(cacheDir, "scans/cropped_previews").apply { mkdirs() }
                                val outFile = File(outDir, "crop_${filter}_${System.nanoTime()}.jpg")
                                try {
                                    if(call.argument<Boolean>("sharpenV675")==true)ScanStudioV675.sharpen(processed)
                                    ScanCleanupV674.apply(processed,call.argument<List<*>>("eraseRegionsV674"),call.argument<Boolean>("inkOnlyV675")==true,call.argument<List<*>>("eraseBrushV683"))
                                    ScanCleanupV674.stamp(processed,call.argument<String>("stampV674"))
                                    ScanStudioV675.decorationsV715(processed,call.argument<String>("watermarkText"),call.argument<List<*>>("textOverlaysV715"))
                                    ScanStudioV675.signature(processed,call.argument<String>("signaturePath"),call.argument<Number>("signatureXV675")?.toDouble()?:.85,call.argument<Number>("signatureYV675")?.toDouble()?:.85,call.argument<Number>("signatureWidthV675")?.toDouble()?:.30,call.argument<Number>("signatureAngleV701")?.toDouble()?:0.0)
                                    FileOutputStream(outFile).use { check(processed.compress(Bitmap.CompressFormat.JPEG, 98, it)) }
                                } finally { processed.recycle() }
                                runOnUiThread { result.success(outFile.absolutePath) }
                            } catch (e: Exception) {
                                runOnUiThread { result.error("CROP_ERR", e.message, null) }
                            }
                        }
                    }
                    "selectGoogleAccount" -> {
                        if (pendingResult != null) {
                            result.error("BUSY", "Auth picker active", null)
                            return@setMethodCallHandler
                        }
                        try {
                            val intent = AccountManager.newChooseAccountIntent(
                                null, null, arrayOf("com.google"), null, null, null, null
                            )
                            pendingResult = result
                            startActivityForResult(intent, reqGoogleAccount)
                        } catch (e: Exception) {
                            pendingResult = null
                            result.error("GOOGLE_AUTH_ERR", e.message, null)
                        }
                    }
                    "shareText" -> {
                        val text = call.argument<String>("text") ?: ""
                        try {
                            val intent = Intent(Intent.ACTION_SEND).apply {
                                type = "text/plain"
                                putExtra(Intent.EXTRA_TEXT, text)
                            }
                            startActivity(Intent.createChooser(intent, "Paylas"))
                            result.success(null)
                        } catch (e: Exception) {
                            result.error("SHARE_TEXT_ERR", e.message, null)
                        }
                    }
                    "openMailTo" -> {
                        val to = call.argument<String>("to") ?: ""
                        val subject = call.argument<String>("subject") ?: ""
                        val body = call.argument<String>("body") ?: ""
                        try {
                            val uri = Uri.parse(
                                "mailto:${Uri.encode(to)}?subject=${Uri.encode(subject)}&body=${Uri.encode(body)}"
                            )
                            startActivity(Intent(Intent.ACTION_SENDTO, uri))
                            result.success(null)
                        } catch (e: Exception) {
                            result.error("MAIL_ERR", e.message, null)
                        }
                    }
                    "loadSettingsPrefs" -> {
                        val sp = getSharedPreferences("tospik_prefs", Context.MODE_PRIVATE)
                        val langs = sp.getString("ocrLangs", "tr,en")
                            ?.split(",")?.map { it.trim() }?.filter { it.isNotEmpty() }
                            ?: listOf("tr", "en")
                        result.success(
                            mapOf(
                                "isSignedIn" to sp.getBoolean("isSignedIn", false),
                                "provider" to (sp.getString("provider", "none") ?: "none"),
                                "profileName" to (sp.getString("profileName", "") ?: ""),
                                "profileEmail" to (sp.getString("profileEmail", "") ?: ""),
                                "askBeforeMobileData" to sp.getBoolean("askBeforeMobileData", true),
                                "appLang" to (sp.getString("appLang", "") ?: ""),
                                "theme" to PreferencesV47.theme(sp.getString("theme", null), sp.getBoolean("darkMode", false), sp.contains("darkMode")),
                                "scanQuality" to PreferencesV47.quality(sp.getString("scanQuality", "high")),
                                "scanFormat" to PreferencesV47.format(sp.getString("scanFormat", "PDF")),
                                "ocrLangs" to langs,
                                "darkMode" to sp.getBoolean("darkMode", false)
                            )
                        )
                    }
                    "saveSettingsPrefs" -> {
                        val sp = getSharedPreferences("tospik_prefs", Context.MODE_PRIVATE)
                        val langs = (call.argument<List<*>>("ocrLangs") ?: emptyList<Any>())
                            .mapNotNull { it as? String }.joinToString(",")
                        sp.edit()
                            .putBoolean("isSignedIn", call.argument<Boolean>("isSignedIn") ?: false)
                            .putString("provider", call.argument<String>("provider") ?: "none")
                            .putString("profileName", call.argument<String>("profileName") ?: "")
                            .putString("profileEmail", call.argument<String>("profileEmail") ?: "")
                            .putBoolean("askBeforeMobileData", call.argument<Boolean>("askBeforeMobileData") ?: true)
                            .putString("appLang", call.argument<String>("appLang") ?: "tr")
                            .putString("theme", PreferencesV47.theme(call.argument<String>("theme"), false, false))
                            .putString("scanQuality", PreferencesV47.quality(call.argument<String>("scanQuality")))
                            .putString("scanFormat", PreferencesV47.format(call.argument<String>("scanFormat")))
                            .putString("ocrLangs", langs)
                            .putBoolean("darkMode", call.argument<Boolean>("darkMode") ?: false)
                            .apply()
                        result.success(null)
                    }
                    "appInfoV47" -> {
                        val info = packageManager.getPackageInfo(packageName, 0)
                        result.success(mapOf("version" to (info.versionName ?: ""), "build" to
                            (if(Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) info.longVersionCode else info.versionCode.toLong())))
                    }
                    "storageInfoV47" -> {
                        ioExecutor.execute {
                            try {
                                fun bytes(dir: File): Long = if(!dir.exists()) 0L else dir.walkTopDown().filter { it.isFile }.sumOf { it.length() }
                                val storage = mapOf("documents" to bytes(File(filesDir, "documents")),
                                    "temporary" to tospikCacheTargets().sumOf { bytes(it) },
                                    "available" to filesDir.usableSpace)
                                runOnUiThread { result.success(storage) }
                            } catch(e: Exception) { runOnUiThread { result.error("STORAGE_ERR",e.message,null) } }
                        }
                    }
                    "listDeviceV54" -> {
                        discoveryExecutorV54.execute {
                            try {
                                val files=DeviceFilesV55(this)
                                val rows=if(call.argument<Boolean>("grantedScopeOnly")==true&&!DeviceFilesV55.granted()) {
                                    DeviceFilesV54(this).list(includeMedia=false).filter{it["source"]=="folder"}
                                } else files.list()
                                files.saveCache(rows); runOnUiThread { result.success(rows) }
                            }
                            catch(e:Exception){runOnUiThread{result.error("DEVICE_FILES",e.message,null)}}
                        }
                    }
                    "cachedDeviceV56" -> {
                        recentExecutorV56.execute {
                            val rows=DeviceFilesV55(this).cached()
                            runOnUiThread{result.success(rows)}
                        }
                    }
                    "recentDeviceV56" -> {
                        recentExecutorV56.execute {
                            val rows=DeviceFilesV55(this).recent()
                            runOnUiThread{result.success(rows)}
                        }
                    }
                    "deviceAccessV55" -> {
                        val prefs=getSharedPreferences("tospik_prefs",Context.MODE_PRIVATE)
                        result.success(mapOf("supported" to (Build.VERSION.SDK_INT>=30 && packageManager.getPackageInfo(packageName,PackageManager.GET_PERMISSIONS).requestedPermissions?.contains("android.permission.MANAGE_EXTERNAL_STORAGE")==true),
                            "granted" to DeviceFilesV55.granted(),"folderGranted" to contentResolver.persistedUriPermissions.any{it.isReadPermission&&android.provider.DocumentsContract.isTreeUri(it.uri)},"prompted" to prefs.getBoolean("device_prompt_v55",false)))
                    }
                    "rememberDevicePromptV55" -> {
                        getSharedPreferences("tospik_prefs",Context.MODE_PRIVATE).edit().putBoolean("device_prompt_v55",true).apply()
                        result.success(true)
                    }
                    "requestDeviceAccessV55" -> {
                        if(pendingFilesV56!=null){result.error("BUSY","File permission active",null);return@setMethodCallHandler}
                        if(Build.VERSION.SDK_INT<30||DeviceFilesV55.granted()){result.success(DeviceFilesV55.granted());return@setMethodCallHandler}
                        pendingFilesV56=result
                        try{
                            startActivityForResult(Intent(android.provider.Settings.ACTION_MANAGE_APP_ALL_FILES_ACCESS_PERMISSION,Uri.parse("package:$packageName")),reqFilesV56)
                        }catch(e:Exception){pendingFilesV56=null;result.error("DEVICE_ACCESS",e.message,null)}
                    }
                    "deviceThumbnailV55" -> {
                        val raw=call.argument<String>("uri")?:""
                        val name=call.argument<String>("name")?:""
                        try { previewExecutorV56.execute {
                            val bytes=try{DeviceFilesV55(this).thumbnail(raw,name)}catch(_:Exception){null}catch(_:OutOfMemoryError){null}
                            runOnUiThread{result.success(bytes)}
                        } } catch(_:java.util.concurrent.RejectedExecutionException){result.success(null)}
                    }
                    "guideCoverV55" -> {
                        val lang=call.argument<String>("lang")?:"tr"
                        try{require(lang in setOf("tr","en","de"));result.success(assets.open("tospik_v54/cover_$lang.jpg").use{it.readBytes()})}
                        catch(_:Exception){result.success(null)}
                    }
                    "grantMediaV54" -> {
                        if(pendingMediaV54!=null){result.error("BUSY","Permission request active",null);return@setMethodCallHandler}
                        val permissions=if(Build.VERSION.SDK_INT>=34)arrayOf("android.permission.READ_MEDIA_IMAGES","android.permission.READ_MEDIA_VISUAL_USER_SELECTED")
                            else if(Build.VERSION.SDK_INT>=33)arrayOf("android.permission.READ_MEDIA_IMAGES")
                            else arrayOf(Manifest.permission.READ_EXTERNAL_STORAGE)
                        if(permissions.any{ContextCompat.checkSelfPermission(this,it)==PackageManager.PERMISSION_GRANTED})result.success(true)
                        else {pendingMediaV54=result;try{ActivityCompat.requestPermissions(this,permissions,reqMediaV54)}
                            catch(e:Exception){pendingMediaV54=null;result.error("PERMISSION",e.message,null)}}
                    }
                    "connectFolderV54" -> {
                        if(pendingResult!=null){result.error("BUSY","Picker active",null);return@setMethodCallHandler}
                        pendingResult=result
                        try{
                            startActivityForResult(Intent(Intent.ACTION_OPEN_DOCUMENT_TREE).apply {
                                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION)
                            },reqFolderV54)
                        }catch(e:Exception){pendingResult=null;result.error("FOLDER",e.message,null)}
                    }
                    "builtinPdfV54" -> {
                        val kind=call.argument<String>("kind")?:"guide"
                        val lang=call.argument<String>("lang")?:"tr"
                        ioExecutor.execute {
                            try {
                                require(kind in setOf("guide","quick","notes","checklist") && lang in setOf("tr","en","de"))
                                val directory=File(cacheDir,"builtin_v597").apply{mkdirs()}
                                val asset="tospik_v54/${kind}_$lang.pdf"
                                val out=File(directory,"${kind}_$lang.pdf")
                                if(!out.exists()||out.length()==0L){
                                    val tmp=File(directory,"${kind}_$lang.tmp")
                                    try{
                                        assets.open(asset).use{input->FileOutputStream(tmp).use{input.copyTo(it)}}
                                        require(tmp.length()>0&&tmp.renameTo(out))
                                    }finally{tmp.delete()}
                                }
                                runOnUiThread{result.success(out.absolutePath)}
                            }catch(e:Exception){runOnUiThread{result.error("BUILTIN",e.message,null)}}
                        }
                    }
                    "pickFiles" -> {
                        if (pendingResult != null) {
                            result.error("BUSY", "Picker already active", null)
                            return@setMethodCallHandler
                        }
                        val mime = call.argument<String>("mimeType") ?: "*/*"
                        val allowMultiple = call.argument<Boolean>("allowMultiple") ?: false
                        val startLocation = call.argument<String>("startLocation") ?: "default"
                        pendingResult = result
                        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                            addCategory(Intent.CATEGORY_OPENABLE)
                            type = mime
                            putExtra(Intent.EXTRA_ALLOW_MULTIPLE, allowMultiple)
                            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION)
                            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                                val initialUri = when (startLocation) {
                                    "internal" -> DocumentsContract.buildDocumentUri("com.android.externalstorage.documents", "primary:")
                                    "downloads" -> DocumentsContract.buildDocumentUri("com.android.externalstorage.documents", "primary:Download")
                                    else -> null
                                }
                                initialUri?.let { putExtra(DocumentsContract.EXTRA_INITIAL_URI, it) }
                            }
                        }
                        try {
                            // Android photo picker grants only selected media, no broad gallery permission.
                            if(startLocation=="gallery"&&mime=="image/*"&&Build.VERSION.SDK_INT>=33&&!allowMultiple){
                                try{
                                    val photoPicker=Intent("android.provider.action.PICK_IMAGES").apply{
                                        type="image/*"
                                        addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                                    }
                                    startActivityForResult(photoPicker,reqPickFiles)
                                }catch(_:android.content.ActivityNotFoundException){startActivityForResult(intent,reqPickFiles)}
                            }else startActivityForResult(intent, reqPickFiles)
                        } catch (e: Exception) {
                            pendingResult = null
                            result.error("PICKER_ERR", e.message ?: "Dosya seçici açılamadı.", null)
                        }
                    }
                    "cameraControlsV693" -> {
                        val cam=CameraXBridge.activeCamera
                        val zoom=cam?.cameraInfo?.zoomState?.value
                        val exp=cam?.cameraInfo?.exposureState
                        result.success(mapOf("zoom" to (zoom?.zoomRatio?:1f),"minZoom" to (zoom?.minZoomRatio?:1f),"maxZoom" to (zoom?.maxZoomRatio?:1f),
                            "exposure" to (exp?.exposureCompensationIndex?:0),"minExposure" to (if(exp?.isExposureCompensationSupported==true)exp.exposureCompensationRange.lower else 0),
                            "maxExposure" to (if(exp?.isExposureCompensationSupported==true)exp.exposureCompensationRange.upper else 0)))
                    }
                    "setCameraControlsV693" -> {
                        val cam=CameraXBridge.activeCamera
                        if(cam==null){result.error("CAMERA_CONTROL","Camera unavailable",null)}else{
                            try{
                                val zoom=call.argument<Number>("zoom")?.toFloat()
                                val exposure=call.argument<Number>("exposure")?.toInt()
                                val z=cam.cameraInfo.zoomState.value
                                val exp=cam.cameraInfo.exposureState
                                val future=when{
                                    zoom!=null&&zoom.isFinite()&&z!=null->cam.cameraControl.setZoomRatio(zoom.coerceIn(z.minZoomRatio,z.maxZoomRatio))
                                    exposure!=null&&exp.isExposureCompensationSupported->cam.cameraControl.setExposureCompensationIndex(exposure.coerceIn(exp.exposureCompensationRange.lower,exp.exposureCompensationRange.upper))
                                    else->null
                                }
                                CameraXBridge.scanEpochV598++;CameraXBridge.scanState=LiveDocumentState()
                                if(future==null)result.success(null)else future.addListener({
                                    try{future.get();result.success(null)}catch(_:Exception){result.error("CAMERA_CONTROL","Camera control unavailable",null)}
                                },ContextCompat.getMainExecutor(this))
                            }catch(_:Exception){result.error("CAMERA_CONTROL","Camera control unavailable",null)}
                        }
                    }
                    "focusLiveCameraAt" -> {
                        val view = CameraXBridge.activePreviewView
                        val cam = CameraXBridge.activeCamera
                        val x = (call.argument<Number>("x")?.toFloat() ?: 0.5f).coerceIn(0f,1f)
                        val y = (call.argument<Number>("y")?.toFloat() ?: 0.5f).coerceIn(0f,1f)
                        if (view != null && cam != null) {
                            CameraXBridge.tapX = x
                            CameraXBridge.tapY = y
                            CameraXBridge.lastTapAt = SystemClock.elapsedRealtime()
                                CameraXBridge.lastFocusSuccessAt = 0L
                            try {
                                val point = view.meteringPointFactory.createPoint(x*view.width, y*view.height)
                                val action = FocusMeteringAction.Builder(point, FocusMeteringAction.FLAG_AF or FocusMeteringAction.FLAG_AE)
                                    .setAutoCancelDuration(4, TimeUnit.SECONDS).build()
                                if (cam.cameraInfo.isFocusMeteringSupported(action)) cam.cameraControl.startFocusAndMetering(action)
                            } catch (_: Exception) {}
                        }
                        result.success(null)
                    }
                    "captureLiveCameraFrame" -> {
                        if (ContextCompat.checkSelfPermission(this, Manifest.permission.CAMERA)
                            != PackageManager.PERMISSION_GRANTED
                        ) {
                            pendingPermResult = null
                            ActivityCompat.requestPermissions(this, arrayOf(Manifest.permission.CAMERA), reqCamPerm)
                            result.error("CAM_PERM", "Kamera izni istendi, tekrar dene.", null)
                            return@setMethodCallHandler
                        }
                        val capture = CameraXBridge.activeImageCapture
                        if (capture == null) {
                            val detail = CameraXBridge.lastError
                            val msg = if (detail.isNullOrBlank()) "Kamera hazir degil." else "Kamera hazir degil: $detail"
                            result.error("CAM_NOT_READY", msg, detail)
                            return@setMethodCallHandler
                        }
                        val reqFlash = call.argument<String>("flashMode")
                        if (!reqFlash.isNullOrBlank()) {
                            val mode = parseFlashMode(reqFlash)
                            CameraXBridge.currentFlashMode = mode
                            capture.flashMode = mode
                        } else {
                            capture.flashMode = CameraXBridge.currentFlashMode
                        }
                        val dir = File(cacheDir, "scans").apply { mkdirs() }
                        val outFile = File(dir, "live_${System.nanoTime()}.jpg")
                        val opts = ImageCapture.OutputFileOptions.Builder(outFile).build()
                        val cameraSession = CameraXBridge.activePreviewView
                        val camera = CameraXBridge.activeCamera
                        val automatic = call.argument<Boolean>("automatic") == true
                        val screenModeV601 = call.argument<Boolean>("screenModeV601") == true
                        val objectModeV602 = call.argument<Boolean>("objectModeV602") == true
                        val textFullFrameV684=!automatic&&call.argument<Boolean>("textFullFrameV684")==true
                        val initialState = CameraXBridge.scanState
                        val initialAge = SystemClock.elapsedRealtime() - initialState.timestamp
                        val initialCorners = initialState.corners
                        if (automatic && (CameraXBridge.scanPausedV598 || !CameraXBridge.autoCaptureEnabled || !initialState.fresh ||
                            initialCorners.size != 4 || !LiveScanRulesV472.stableV594(initialState.stabilityCount,
                                initialState.stableSince, initialState.timestamp, SystemClock.elapsedRealtime()))) {
                            result.error("SCAN_MOVED", "Belgeyi sabit tutun.", null)
                            return@setMethodCallHandler
                        }
                        val handler = Handler(Looper.getMainLooper())
                        var started = false
                        var shutterRetries = 0
                        fun takeFocusedPicture() {
                            if (started) return
                            started = true
                            if (CameraXBridge.activePreviewView !== cameraSession || CameraXBridge.activeImageCapture !== capture) {
                                result.error("CAM_NOT_READY", "Kamera kapatıldı.", null)
                                return
                            }
                            val shutterState = CameraXBridge.scanState
                            val shutterAge = SystemClock.elapsedRealtime() - shutterState.timestamp
                            if (automatic) {
                                if (CameraXBridge.scanPausedV598 || !shutterState.fresh || !LiveScanRulesV472.shutterAfterLockV594(CameraXBridge.autoCaptureEnabled,
                                    shutterState.fresh, shutterState.corners.size, shutterState.timestamp,
                                    SystemClock.elapsedRealtime(), if (shutterState.corners.size == 4)
                                        cornersDelta(initialCorners, shutterState.corners) else Double.POSITIVE_INFINITY)) {
                                    // A single missed analysis during AF is common. Wait briefly
                                    // for a newly verified matching frame; never shoot a held outline.
                                    if (CameraXBridge.autoCaptureEnabled && !shutterState.fresh &&
                                        shutterState.stabilityCount >= 3 && shutterAge in 0L..300L && shutterRetries < 2) {
                                        shutterRetries++
                                        started = false
                                        handler.postDelayed({ takeFocusedPicture() }, 100L)
                                        return
                                    }
                                    result.error("SCAN_MOVED", "Netlerken belge hareket etti.", null)
                                    return
                                }
                            }
                            // Freeze the geometry that corresponds to THIS shutter request,
                            // before the asynchronous camera callback can reset the live state.
                            val shutterQuad = if (shutterState.fresh) shutterState.corners.map { it.toDoubleArray() }.toTypedArray() else emptyArray<DoubleArray>()
                            val initialQuad = if (initialState.fresh) initialCorners.map { it.toDoubleArray() }.toTypedArray() else emptyArray<DoubleArray>()
                            val stableAtShutter = if (shutterState.fresh && LiveScanRulesV472.stableV594(
                                shutterState.stabilityCount, shutterState.stableSince, shutterState.timestamp,
                                SystemClock.elapsedRealtime())) shutterState.stabilityCount else 0
                            val previewWidth = cameraSession?.width ?: 0
                            val previewHeight = cameraSession?.height ?: 0
                            try { capture.takePicture(
                            opts,
                            ContextCompat.getMainExecutor(this),
                            object : ImageCapture.OnImageSavedCallback {
                                override fun onImageSaved(outputFileResults: ImageCapture.OutputFileResults) {
                                    if (CameraXBridge.activePreviewView === cameraSession) {
                                        CameraXBridge.scanState = LiveDocumentState()
                                    }
                                    ioExecutor.execute {
                                        try {
                                            normalizeExifInPlace(outFile)
                                            val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
                                            BitmapFactory.decodeFile(outFile.absolutePath, bounds)
                                            val trusted = CaptureGeometry.usableSeed(shutterQuad, shutterAge, stableAtShutter,
                                                previewWidth, previewHeight, bounds.outWidth, bounds.outHeight)
                                            val hint = when {
                                                CaptureGeometry.usableHint(shutterQuad, shutterAge, previewWidth, previewHeight,
                                                    bounds.outWidth,bounds.outHeight) -> shutterQuad.map { it.toList() }
                                                CaptureGeometry.usableHint(initialQuad, initialAge, previewWidth, previewHeight,
                                                    bounds.outWidth,bounds.outHeight) -> initialQuad.map { it.toList() }
                                                else -> emptyList()
                                            }
                                            // Even a manually captured, not-yet-stable live outline
                                            // guides the still-image search. Only a fresh stable
                                            // shutter outline may be used without photo evidence.
                                            val points = try { if (objectModeV602||textFullFrameV684) listOf(listOf(0.0,0.0),listOf(1.0,0.0),listOf(1.0,1.0),listOf(0.0,1.0)) else detectCornersFromPath(outFile.absolutePath, hint, trusted, partialGallery = !automatic && !screenModeV601, autoReview = automatic) }
                                                catch (e: Exception) {
                                                    Log.w("TospikCam", "Captured edge review failed", e)
                                                    if (trusted) hint else emptyList()
                                                }
                                            val source = when {
                                                points.size != 4 -> "none"
                                                trusted && hint.isNotEmpty() && points == hint -> "live"
                                                else -> "photo"
                                            }
                                            val softFocus=try { softFocusV600(outFile.absolutePath) } catch (_:Exception){ false }
                                            runOnUiThread { result.success(mapOf(
                                                "path" to outFile.absolutePath,
                                                "softFocusV600" to softFocus,
                                                "imageAspectV667" to (if(bounds.outHeight>0) bounds.outWidth.toDouble()/bounds.outHeight else 0.0),
                                                "corners" to points,
                                                "liveCorners" to (if (shutterAge in 0L..650L)
                                                    shutterQuad.map { it.toList() } else emptyList<List<Double>>()),
                                                "source" to source
                                            )) }
                                        } catch (e: Exception) {
                                            outFile.delete()
                                            runOnUiThread { result.error("CAM_IMAGE_ERR", e.message, null) }
                                        }
                                    }
                                }
                                override fun onError(exception: ImageCaptureException) {
                                    val err = exception.message ?: "Capture error"
                                    if (CameraXBridge.activePreviewView === cameraSession) CameraXBridge.lastError = err
                                    Log.e("TospikCam", "takePicture failed: $err", exception)
                                    result.error("CAM_CAPTURE", err, null)
                                }
                            }
                        ) } catch (e: Exception) { result.error("CAM_CAPTURE", e.message ?: "Fotoğraf çekilemedi.", null) }
                        }
                        try {
                            if (automatic) {
                                // Allow the already requested AF/AE to settle briefly.
                                // Do not block on a device that never reports AF success.
                                val deadline=SystemClock.elapsedRealtime()+480L
                                fun waitFocusV600(){
                                    val now=SystemClock.elapsedRealtime()
                                    val pending=CameraXBridge.focusStartedV600>CameraXBridge.focusFinishedV600 &&
                                        now-CameraXBridge.focusStartedV600 in 0L..900L
                                    if(pending&&now<deadline)handler.postDelayed({waitFocusV600()},60L)
                                    else takeFocusedPicture()
                                }
                                waitFocusV600()
                            } else if (camera != null && cameraSession != null) {
                                val tapped = !automatic && CameraXBridge.lastTapAt > 0 && SystemClock.elapsedRealtime() - CameraXBridge.lastTapAt < 5000L
                                val x = if (tapped) CameraXBridge.tapX else if (initialCorners.size == 4) initialCorners.map { it[0] }.average().toFloat() else .5f
                                val y = if (tapped) CameraXBridge.tapY else if (initialCorners.size == 4) initialCorners.map { it[1] }.average().toFloat() else .5f
                                val point = cameraSession.meteringPointFactory.createPoint(x * cameraSession.width, y * cameraSession.height)
                                val action = FocusMeteringAction.Builder(point, FocusMeteringAction.FLAG_AF or FocusMeteringAction.FLAG_AE)
                                    .setAutoCancelDuration(5, TimeUnit.SECONDS).build()
                                if (camera.cameraInfo.isFocusMeteringSupported(action)) {
                                    CameraXBridge.lastFocusSuccessAt = 0L
                                    val focus = camera.cameraControl.startFocusAndMetering(action)
                                    focus.addListener({
                                        val focused = try { focus.get().isFocusSuccessful } catch (_: Exception) { false }
                                        if (focused && !started && CameraXBridge.activePreviewView === cameraSession) {
                                            CameraXBridge.lastFocusSuccessAt = SystemClock.elapsedRealtime()
                                            CameraXBridge.lastFocusX = x
                                            CameraXBridge.lastFocusY = y
                                        }
                                        // Some CameraX devices report AF failure even with a usable image.
                                        // Recheck the locked geometry at shutter; crop review remains available.
                                        handler.postDelayed({ takeFocusedPicture() }, if (focused) 30L else 120L)
                                    }, ContextCompat.getMainExecutor(this))
                                    handler.postDelayed({
                                        takeFocusedPicture()
                                    }, 1800L)
                                } else takeFocusedPicture()
                            } else takeFocusedPicture()
                        } catch (_: Exception) {
                            if (automatic && !started) {
                                started = true
                                result.error("SCAN_FOCUS", "Netlik sağlanamadı. Belgeye dokunup manuel çekin.", null)
                            } else if (!automatic) takeFocusedPicture()
                        }
                    }
                    "exportScannedOfficeV688" -> {
                        val pages=call.argument<List<*>>("pages")?:emptyList<Any>()
                        val name=call.argument<String>("docName")?:"Tospik"
                        val format=call.argument<String>("format")?:"DOCX"
                        val quality=PreferencesV47.quality(call.argument<String>("scanQuality"))
                        executeProgressV64 {
                            var previews:List<String> = emptyList()
                            var visualSources:List<String> = emptyList()
                            try{
                                OperationProgressV64.check()
                                require(format in setOf("DOCX","XLSX","PPTX")&&pages.size in 1..100)
                                require(format!="PPTX"||pages.size<=50){"En fazla 50 slayt."}
                                OperationProgressV64.phase("source")
                                val data=buildPerspectiveScannedPdf(pages,name,false,quality,"PNG","separate",false,0,pages.size*5)
                                previews=(data["previewPaths"] as List<*>).map{it as String}
                                // Original paths stay immutable. Generate OCR rasters with
                                // the same crop/rotation/retouch, but independent tonal settings.
                                visualSources=previews
                                val neutralPages=pages.map{raw->
                                    val p=raw as? Map<*,*>?:error("Geçersiz sayfa.")
                                    p.entries.associate{it.key to it.value}+mapOf("filter" to "original","contrast" to 1.0,"brightness" to 0.0,"sharpenV675" to false,"watermarkText" to null,"textOverlaysV715" to emptyList<Any>())
                                }
                                OperationProgressV64.check()
                                val neutral=buildPerspectiveScannedPdf(neutralPages,name,false,quality,"PNG","separate",false,pages.size,pages.size*5)
                                previews=(neutral["previewPaths"] as List<*>).map{it as String}
                                val out=OfficeConversionV688.fromImages(this,previews,format,visualSources)
                                OperationProgressV64.finish();runOnUiThread{result.success(out)}
                            }catch(e:Exception){runOnUiThread{result.error("SCAN_OFFICE688",e.message,null)}}
                            catch(e:OutOfMemoryError){runOnUiThread{result.error("SCAN_OFFICE688_MEMORY","Dosya cihaz belleği için çok büyük.",null)}}
                            finally{previews.firstOrNull()?.let{File(it).parentFile?.deleteRecursively()};if(visualSources!==previews)visualSources.firstOrNull()?.let{File(it).parentFile?.deleteRecursively()}}
                        }
                    }
                    "exportScannedPdf" -> {
                        val rawPages = call.argument<List<*>>("pages") ?: emptyList<Any>()
                        val docName = call.argument<String>("docName") ?: "Tospik_Tarama"
                        executeProgressV64 {
                            try {
                                OperationProgressV64.check()
                                val out = buildPerspectiveScannedPdf(rawPages, docName, call.argument<Boolean>("saveAsPdf") ?: true,
                                    PreferencesV47.quality(call.argument<String>("scanQuality")), PreferencesV47.format(call.argument<String>("imageFormat")), call.argument<String>("idLayout") ?: "separate")
                                OperationProgressV64.finish(); runOnUiThread { result.success(out) }
                            } catch (e: Exception) {
                                runOnUiThread { result.error("SCAN_PDF_ERR", e.message, null) }
                            }
                        }
                    }
                    "loadFileIndex" -> {
                        result.success(getSharedPreferences("tospik_files_v41", Context.MODE_PRIVATE).getString("index", ""))
                    }
                    "saveFileIndex" -> {
                        val index = call.argument<String>("index") ?: ""
                        ioExecutor.execute {
                            try {
                                check(getSharedPreferences("tospik_files_v41", Context.MODE_PRIVATE).edit().putString("index", index).commit()) {
                                    "Dosya listesi kaydedilemedi."
                                }
                                runOnUiThread { result.success(null) }
                            } catch (e: Exception) {
                                runOnUiThread { result.error("INDEX_ERR", e.message, null) }
                            }
                        }
                    }
                    "archiveDocuments" -> {
                        val paths = call.argument<List<String>>("paths") ?: emptyList()
                        val names = call.argument<List<String>>("names") ?: emptyList()
                        ioExecutor.execute {
                            val batch = File(filesDir, "documents/" + java.util.UUID.randomUUID().toString())
                            try {
                                check(batch.mkdirs()) { "Belge klasörü oluşturulamadı." }
                                val archived = paths.mapIndexed { i, path ->
                                    val src = File(path)
                                    require(src.isFile && src.length() > 0) { "Dosya bulunamadı." }
                                    val destDir = File(batch, i.toString()).apply { mkdirs() }
                                    val requested = names.getOrNull(i) ?: src.name
                                    val clean = requested.substringAfterLast('/').substringAfterLast('\\')
                                        .takeIf { it.isNotBlank() && it != "." && it != ".." } ?: src.name
                                    val dest = File(destDir, clean)
                                    require(dest.canonicalFile.parentFile==destDir.canonicalFile) {"Geçersiz dosya adı."}
                                    PdfEditorV50Rules.copyVerified(src,dest)
                                    dest.absolutePath
                                }
                                runOnUiThread { result.success(archived) }
                            } catch (e: Exception) {
                                batch.deleteRecursively()
                                runOnUiThread { result.error("ARCHIVE_ERR", e.message, null) }
                            }
                        }
                    }
                    "deleteArchivedDocuments" -> {
                        val paths = call.argument<List<String>>("paths") ?: emptyList()
                        ioExecutor.execute {
                            try {
                                val root = File(filesDir, "documents").canonicalFile
                                val targets = paths.map { File(it).canonicalFile }.distinct()
                                require(targets.all { it.path.startsWith(root.path + File.separator) && !it.isDirectory }) {
                                    "Yalnızca Tospik içindeki belge kopyaları silinebilir."
                                }
                                val failed = targets.filter { it.exists() && !it.delete() }.map { it.path }
                                for(target in targets)if(!target.exists())try{OfficeDraftV700.purgeDeleted(File(noBackupFilesDir,"office_drafts_v700"),target)}catch(_:Exception){/* private draft remains inaccessible without matching source */}
                                runOnUiThread { result.success(failed) }
                            } catch (e: Exception) {
                                runOnUiThread { result.error("DELETE_ERR", e.message, null) }
                            }
                        }
                    }
                    "pdfReaderInfo" -> {
                        val path = call.argument<String>("path") ?: ""
                        ioExecutor.execute {
                            try {
                                val count = ParcelFileDescriptor.open(File(path), ParcelFileDescriptor.MODE_READ_ONLY).use { fd ->
                                    PdfRenderer(fd).use { it.pageCount }
                                }
                                runOnUiThread { result.success(count) }
                            } catch (e: Exception) {
                                runOnUiThread { result.error("PDF_READER", e.message, null) }
                            }
                        }
                    }
                    "pdfReaderPage" -> {
                        val path = call.argument<String>("path") ?: ""
                        val index = call.argument<Int>("page") ?: 0
                        val maxSide = (call.argument<Int>("maxSide") ?: 1800).coerceIn(160, 2200)
                        val readerQueue = if (maxSide <= 320) readerThumbV597 else readerFullV597
                        try { readerQueue.execute {
                            try {
                                val source=File(path)
                                val key=PreviewQueueV717.Cache.key(source,index,maxSide)
                                val epoch=readerCacheV7198.generation()
                                val bytes=readerCacheV7198.get(key) ?: renderReaderPage(path,index,maxSide).also {
                                    if(key==PreviewQueueV717.Cache.key(source,index,maxSide))readerCacheV7198.put(key,it,epoch)
                                }
                                runOnUiThread { result.success(bytes) }
                            } catch (e: Exception) {
                                runOnUiThread { result.error("PDF_READER", e.message, null) }
                            } catch(_:OutOfMemoryError) {
                                runOnUiThread { result.error("PDF_READER", "Preview exceeds available memory", null) }
                            }
                        } } catch(_:java.util.concurrent.RejectedExecutionException) {
                            if(maxSide<=320)result.success(null) else result.error("PDF_READER_BUSY","Preview queue full; retry",null)
                        }
                    }
                    "pdfReaderSizeV50" -> {
                        val path=call.argument<String>("path") ?: ""
                        val index=call.argument<Int>("page") ?: 0
                        ioExecutor.execute {
                            try {
                                val size=ParcelFileDescriptor.open(File(path),ParcelFileDescriptor.MODE_READ_ONLY).use { fd ->
                                    PdfRenderer(fd).use { pdf ->
                                        require(index in 0 until pdf.pageCount)
                                        pdf.openPage(index).use { page -> listOf(page.width,page.height) }
                                    }
                                }
                                runOnUiThread { result.success(size) }
                            }catch(e:Exception){runOnUiThread{result.error("PDF_READER",e.message,null)}}
                        }
                    }
                    "pdfCanvasTextV598", "pdfCanvasImagesV598" -> {
                        val path=call.argument<String>("path") ?: ""
                        val index=call.argument<Int>("page") ?: 0
                        val images=call.method=="pdfCanvasImagesV598"
                        ioExecutor.execute {
                            try {
                                val engine=PdfToolsV44(this,::decodeOrientedBitmap)
                                val regions=if(images)engine.nativeImagesV598(path,index) else engine.nativeTextV598(path,index)
                                runOnUiThread { result.success(regions) }
                            } catch(e:Exception) {
                                runOnUiThread { result.error("PDF_OBJECT",e.message ?: e.javaClass.simpleName,null) }
                            }
                        }
                    }
                    "pdfCanvasOcrV49" -> {
                        val path = call.argument<String>("path") ?: ""
                        val index = call.argument<Int>("page") ?: 0
                        val detail = call.argument<Boolean>("detail") ?: false
                        ioExecutor.execute {
                            try {
                                val regions = canvasOcrV49(path,index,detail,call.argument<Boolean>("words") ?: false)
                                runOnUiThread { result.success(regions) }
                            } catch(e: Exception) {
                                runOnUiThread { result.error("PDF_OCR",e.message ?: e.javaClass.simpleName,null) }
                            }
                        }
                    }
                    "pdfReaderSearch" -> {
                        val path = call.argument<String>("path") ?: ""
                        val query = call.argument<String>("query") ?: ""
                        ioExecutor.execute {
                            try {
                                val pages = searchReaderPdf(path, query)
                                runOnUiThread { result.success(pages) }
                            } catch (e: Exception) {
                                runOnUiThread { result.error("PDF_SEARCH", e.message, null) }
                            }
                        }
                    }
                    "getFileMeta" -> {
                        val uriStr = call.argument<String>("uri")
                        if (uriStr.isNullOrBlank()) {
                            result.error("INVALID_URI", "URI missing", null)
                            return@setMethodCallHandler
                        }
                        ioExecutor.execute {
                            try {
                                val data = readMetaAndCache(Uri.parse(uriStr))
                                runOnUiThread { result.success(data) }
                            } catch (e: Exception) {
                                runOnUiThread { result.error("META_ERR", e.message, null) }
                            }
                        }
                    }
                    "saveLogoV599" -> {
                        val bytes=call.argument<ByteArray>("bytes")
                        val format=call.argument<String>("format") ?: "PNG"
                        ioExecutor.execute {
                            try {
                                require(bytes!=null && bytes.size in 1..16000000 && format in listOf("PNG","JPG","PDF","SVG"))
                                if(format=="SVG"){
                                    val svg=bytes.toString(Charsets.UTF_8)
                                    require(svg.startsWith("<svg xmlns=")&&svg.endsWith("</svg>"))
                                    val file=File(File(cacheDir,"exports").apply{mkdirs()},"Logo_${System.currentTimeMillis()}.svg")
                                    file.writeBytes(bytes)
                                    runOnUiThread{result.success(file.absolutePath)}
                                    return@execute
                                }
                                val bmp=BitmapFactory.decodeByteArray(bytes,0,bytes.size) ?: error("Logo görüntüsü geçersiz.")
                                try {
                                    require(bmp.width in 1..2048 && bmp.height in 1..2048)
                                    val f=File(File(cacheDir,"exports").apply{mkdirs()},"Logo_${System.currentTimeMillis()}.${format.lowercase()}")
                                    if(format=="PDF"){
                                        val doc=PdfDocument()
                                        try {
                                            val page=doc.startPage(PdfDocument.PageInfo.Builder(bmp.width,bmp.height,1).create())
                                            page.canvas.drawColor(Color.WHITE)
                                            page.canvas.drawBitmap(bmp,0f,0f,null)
                                            doc.finishPage(page)
                                            FileOutputStream(f).use{doc.writeTo(it)}
                                        }finally{doc.close()}
                                    }else if(format=="PNG")FileOutputStream(f).use{it.write(bytes)}
                                    else FileOutputStream(f).use{require(bmp.compress(Bitmap.CompressFormat.JPEG,96,it))}
                                    runOnUiThread{result.success(f.absolutePath)}
                                }finally{bmp.recycle()}
                            }catch(e:Exception){runOnUiThread{result.error("LOGO_EXPORT",e.message,null)}}
                        }
                    }
                    "signatureV671" -> {
                        val action=call.argument<String>("action")?:""
                        val id=call.argument<String>("id")?:""
                        val path=call.argument<String>("path")?:""
                        ioExecutor.execute{
                            try{
                                val vault=SignatureVaultV671(this)
                                val response:Any=when(action){
                                    "list"->vault.list()
                                    "store"->vault.store(path)
                                    "use"->vault.use(id)
                                    "delete"->vault.delete(id)
                                    "transparent"->vault.transparent(path)
                                    else->error("Unsupported signature action")
                                }
                                runOnUiThread{result.success(response)}
                            }catch(e:Exception){runOnUiThread{result.error("SIGNATURE",e.message,null)}}
                        }
                    }
                    "saveSignaturePng" -> {
                        val bytes = call.argument<ByteArray>("bytes")
                        if (bytes == null || bytes.isEmpty()) {
                            result.error("NO_SIG", "Signature bytes missing", null)
                            return@setMethodCallHandler
                        }
                        ioExecutor.execute {
                            try {
                                val dir = File(cacheDir, "signatures").apply { mkdirs() }
                                val f = File(dir, "sig_${System.currentTimeMillis()}.png")
                                FileOutputStream(f).use { it.write(bytes) }
                                runOnUiThread { result.success(f.absolutePath) }
                            } catch (e: Exception) {
                                runOnUiThread { result.error("SIG_ERR", e.message, null) }
                            }
                        }
                    }
                    "pickCertificateV682" -> {
                        if(pendingResult!=null){result.error("BUSY","Picker active",null);return@setMethodCallHandler}
                        try {
                            pendingResult=result
                            startActivityForResult(Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                                type="*/*";addCategory(Intent.CATEGORY_OPENABLE)
                                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                            },reqCertificateV682)
                        } catch(e:Exception){pendingResult=null;result.error("CERT_PICK","Certificate picker unavailable",null)}
                    }
                    "signCertificateV682" -> {
                        val path=call.argument<String>("path") ?: ""
                        val uri=call.argument<String>("uri") ?: ""
                        val password=(call.argument<String>("password") ?: "").toCharArray()
                        ioExecutor.execute {
                            try {
                                val cert=Uri.parse(uri)
                                require(cert.scheme=="content")
                                com.tom_roush.pdfbox.android.PDFBoxResourceLoader.init(applicationContext)
                                val out=File(File(cacheDir,"exports").apply{mkdirs()},"signed_${java.util.UUID.randomUUID()}.pdf")
                                val input=contentResolver.openInputStream(cert) ?: error("Certificate cannot be opened")
                                input.use { CertificateSignV682.sign(File(path),out,it,password,cacheDir) }
                                runOnUiThread { result.success(out.absolutePath) }
                            } catch(e:Exception){runOnUiThread { result.error("CERT_SIGN","Signature failed: check certificate, password and PDF",null) }}
                            catch(e:LinkageError){runOnUiThread {result.error("CERT_ENGINE","Signature engine unavailable",null)}}
                            finally {password.fill('\u0000')}
                        }
                    }
                    "verifySignatureV682" -> {
                        val path=call.argument<String>("path") ?: ""
                        ioExecutor.execute {
                            try {
                                com.tom_roush.pdfbox.android.PDFBoxResourceLoader.init(applicationContext)
                                val reports=CertificateSignV682.verify(File(path),cacheDir)
                                runOnUiThread { result.success(reports) }
                            } catch(e:Exception){runOnUiThread {result.error("CERT_VERIFY","Signature verification unavailable",null)}}
                            catch(e:LinkageError){runOnUiThread {result.error("CERT_ENGINE","Signature engine unavailable",null)}}
                        }
                    }
                    "editPdfV44", "editPdfV44Preview" -> {
                        val args = call.arguments as? Map<*, *> ?: emptyMap<String, Any>()
                        val preview = call.method == "editPdfV44Preview"
                        val index = (args["previewPage"] as? Number)?.toInt() ?: 0
                        ioExecutor.execute {
                            var temporary: String? = null
                            try {
                                val path = PdfToolsV44(this, ::decodeOrientedBitmap).run(args, if(preview) index else null)
                                if(preview) {
                                    temporary = path
                                    val bytes = renderReaderPage(path, index, 1000)
                                    runOnUiThread { result.success(bytes) }
                                } else runOnUiThread { result.success(path) }
                            } catch(e: Exception) {
                                runOnUiThread { result.error("PDF_EDIT", e.message ?: e.javaClass.simpleName, null) }
                            } finally { temporary?.let { File(it).delete() } }
                        }
                    }
                    "ocrPdfExtract" -> {
                        val path = call.argument<String>("cachedPath") ?: ""
                        val name = call.argument<String>("sourceName") ?: "belge.pdf"
                        ioExecutor.execute {
                            try {
                                val out = PdfToolsV45(this, ::decodeOrientedBitmap).run(
                                    mapOf("operation" to "txt", "path" to path, "name" to name,
                                        "script" to "latin", "mode" to "auto"))
                                val txtPath = out["path"] as String
                                val text = File(txtPath).readText(Charsets.UTF_8)
                                runOnUiThread { result.success(mapOf("txtPath" to txtPath, "text" to text)) }
                            } catch(e: Exception) {
                                runOnUiThread { result.error("OCR_ERR", e.message ?: e.javaClass.simpleName, null) }
                            }
                        }
                    }
                    "templateV57" -> {
                        val args=call.arguments as? Map<*,*> ?: emptyMap<String,Any>()
                        executeProgressV64 {
                            try {
                                OperationProgressV64.check()
                                val path=TemplateStudioV57(this).create(args)
                                runOnUiThread { result.success(path) }
                            } catch(e:Exception){runOnUiThread { result.error("TEMPLATE_V57",e.message,null) }}
                        }
                    }
                    "documentV45" -> {
                        val args = call.arguments as? Map<*, *> ?: emptyMap<String, Any>()
                        executeProgressV64 {
                            try {
                                OperationProgressV64.check()
                                val out = PdfToolsV45(this, ::decodeOrientedBitmap).run(args)
                                OperationProgressV64.finish(); runOnUiThread { result.success(out) }
                            } catch(e: Exception) {
                                runOnUiThread { result.error("DOCUMENT_V45", e.message ?: e.javaClass.simpleName, null) }
                            }
                        }
                    }
                    "compressPdf" -> {
                        val cachedPath = call.argument<String>("cachedPath") ?: ""
                        val level = call.argument<String>("level") ?: "medium"
                        val sourceName = call.argument<String>("sourceName") ?: "belge.pdf"
                        executeProgressV64 {
                            try {
                                OperationProgressV64.check()
                                val out = PdfToolsV42(this).compress(cachedPath, sourceName, level, call.argument<Int>("quality")?:80, call.argument<Int>("maxSide")?:1800)
                                OperationProgressV64.finish(); runOnUiThread { result.success(out) }
                            } catch (e: Exception) {
                                runOnUiThread { result.error("COMP_PDF_ERR", e.message, null) }
                            }
                        }
                    }
                    "imagesToPdf" -> {
                        val uris = call.argument<List<String>>("uris") ?: emptyList()
                        if (uris.isEmpty()) {
                            result.error("NO_FILES", "No image URI provided", null)
                            return@setMethodCallHandler
                        }
                        executeProgressV64 {
                            try {
                                OperationProgressV64.check()
                                val out = buildPdfFromImages(uris)
                                OperationProgressV64.finish(); runOnUiThread { result.success(out) }
                            } catch (e: Exception) {
                                runOnUiThread { result.error("PDF_ERR", e.message, null) }
                            }
                        }
                    }
                    "pdfToJpg" -> {
                        val cachedPath = call.argument<String>("cachedPath")
                        if (cachedPath.isNullOrBlank()) {
                            result.error("NO_FILE", "cachedPath missing", null)
                            return@setMethodCallHandler
                        }
                        executeProgressV64 {
                            try {
                                OperationProgressV64.check()
                                val out = renderPdfToJpgs(cachedPath)
                                OperationProgressV64.finish(); runOnUiThread { result.success(out) }
                            } catch (e: Exception) {
                                runOnUiThread { result.error("RENDER_ERR", e.message, null) }
                            }
                        }
                    }
                    "mergePdfs" -> {
                        val uris = call.argument<List<String>>("uris") ?: emptyList()
                        if (uris.size < 2) {
                            result.error("NO_FILES", "At least 2 PDFs required", null)
                            return@setMethodCallHandler
                        }
                        executeProgressV64 {
                            try {
                                OperationProgressV64.check()
                                val out = mergePdfUris(uris)
                                OperationProgressV64.finish(); runOnUiThread { result.success(out) }
                            } catch (e: Exception) {
                                runOnUiThread { result.error("MERGE_ERR", e.message, null) }
                            }
                        }
                    }
                    "splitPdf" -> {
                        val cachedPath = call.argument<String>("cachedPath") ?: ""
                        val name = call.argument<String>("sourceName") ?: "belge.pdf"
                        val mode = call.argument<String>("mode") ?: "ranges"
                        val range = call.argument<String>("range") ?: ""
                        val chunk = call.argument<Int>("chunk") ?: 1
                        val combine = call.argument<Boolean>("combine") ?: false
                        val selected = call.argument<List<Int>>("selected") ?: emptyList()
                        val cap = call.argument<Number>("capBytes")?.toLong() ?: 0L
                        executeProgressV64 {
                            try {
                                OperationProgressV64.check()
                                val paths = PdfToolsV42(this).split(cachedPath, name, mode, range, chunk, combine, selected, cap)
                                OperationProgressV64.finish(); runOnUiThread { result.success(paths) }
                            } catch (e: Exception) {
                                runOnUiThread { result.error("SPLIT_ERR", e.message ?: e.javaClass.simpleName, null) }
                            }
                        }
                    }
                    "organizePdf" -> {
                        val name = call.argument<String>("sourceName") ?: "belge.pdf"
                        val entries = call.argument<List<*>>("entries") ?: emptyList<Any>()
                        executeProgressV64 {
                            try {
                                OperationProgressV64.check()
                                val path = PdfToolsV42(this).organize(name, entries)
                                runOnUiThread { result.success(path) }
                            } catch (e: Exception) {
                                runOnUiThread { result.error("ORGANIZE_ERR", e.message ?: e.javaClass.simpleName, null) }
                            }
                        }
                    }
                    "decoratePdf", "pdfDecorPreview" -> {
                        val args = call.arguments as? Map<*, *> ?: emptyMap<String, Any>()
                        val preview = call.method == "pdfDecorPreview"
                        val index = (args["previewPage"] as? Number)?.toInt() ?: 0
                        val task:()->Unit = {
                            var temporary: String? = null
                            try {
                                val path = PdfToolsV43(this).run(args, if (preview) index else null)
                                if (preview) {
                                    temporary = path
                                    val bytes = renderReaderPage(path, index, 1000)
                                    runOnUiThread { result.success(bytes) }
                                } else {OperationProgressV64.finish();runOnUiThread { result.success(path) }}
                            } catch (e: Exception) {
                                runOnUiThread { result.error("PDF_DECOR", e.message ?: e.javaClass.simpleName, null) }
                            } finally {
                                temporary?.let { File(it).delete() }
                            }
                        }
                        if(preview)ioExecutor.execute{task()} else executeProgressV64(task)
                    }
                    "compressImages" -> {
                        val uris = call.argument<List<String>>("uris") ?: emptyList()
                        val quality = (call.argument<Int>("quality") ?: 75).coerceIn(20, 95)
                        executeProgressV64 {
                            try {
                                OperationProgressV64.check()
                                val out = compressImageUris(uris, quality)
                                OperationProgressV64.finish(); runOnUiThread { result.success(out) }
                            } catch (e: Exception) {
                                runOnUiThread { result.error("COMPRESS_ERR", e.message, null) }
                            }
                        }
                    }
                    "pdfToDocx" -> {
                        val cachedPath = call.argument<String>("cachedPath") ?: ""
                        val sourceName = call.argument<String>("sourceName") ?: "belge.pdf"
                        val mode = call.argument<String>("mode") ?: "smart688"
                        executeProgressV64 {
                            try {
                                OperationProgressV64.check()
                                val out = extractPdfTextToDocx(cachedPath, sourceName, mode)
                                OperationProgressV64.finish(); runOnUiThread { result.success(out) }
                            } catch (e: Exception) {
                                runOnUiThread { result.error("DOCX_ERR", e.message ?: e.javaClass.simpleName, null) }
                            }
                        }
                    }
                    "docxToPdf" -> {
                        val cachedPath = call.argument<String>("cachedPath") ?: ""
                        val sourceName = call.argument<String>("sourceName") ?: "belge.docx"
                        executeProgressV64 {
                            try {
                                OperationProgressV64.check()
                                val out = convertDocxToPdf(cachedPath, sourceName)
                                OperationProgressV64.finish(); runOnUiThread { result.success(out) }
                            } catch (e: Exception) {
                                runOnUiThread { result.error("DOCX_PDF_ERR", e.message, null) }
                            }
                        }
                    }
                    "clearCache" -> {
                        ioExecutor.execute {
                            try {
                                val count = clearTospikCache()
                                runOnUiThread { result.success(count) }
                            } catch (e: Exception) {
                                runOnUiThread { result.error("CACHE_ERR", e.message, null) }
                            }
                        }
                    }
                    "saveFile" -> {
                        if (pendingResult != null) {
                            result.error("BUSY", "Another operation active", null)
                            return@setMethodCallHandler
                        }
                        val sourcePath = call.argument<String>("sourcePath")
                        val fileName = call.argument<String>("fileName") ?: "cikti"
                        val mimeType = call.argument<String>("mimeType") ?: "application/octet-stream"
                        if (sourcePath.isNullOrBlank() || !File(sourcePath).exists()) {
                            result.error("NO_SOURCE", "Source file not found", null)
                            return@setMethodCallHandler
                        }
                        pendingResult = result
                        pendingSaveSourcePath = sourcePath
                        val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                            addCategory(Intent.CATEGORY_OPENABLE)
                            type = mimeType
                            putExtra(Intent.EXTRA_TITLE, fileName)
                        }
                        startActivityForResult(intent, reqSaveFile)
                    }
                    "openFile" -> {
                        val sourcePath = call.argument<String>("sourcePath")
                        val mimeType = call.argument<String>("mimeType") ?: "application/octet-stream"
                        if (sourcePath.isNullOrBlank() || !File(sourcePath).exists()) {
                            result.error("NO_SOURCE", "Source file not found", null)
                            return@setMethodCallHandler
                        }
                        try {
                            val uri = uriForCacheFile(File(sourcePath))
                            val viewIntent = Intent(Intent.ACTION_VIEW).apply {
                                setDataAndType(uri, mimeType)
                                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                            }
                            startActivity(Intent.createChooser(viewIntent, "Dosyayi Ac"))
                            result.success(null)
                        } catch (e: Exception) {
                            result.error("OPEN_ERR", e.message, null)
                        }
                    }
                    "shareFile" -> {
                        val sourcePath = call.argument<String>("sourcePath")
                        val mimeType = call.argument<String>("mimeType") ?: "application/octet-stream"
                        if (sourcePath.isNullOrBlank() || !File(sourcePath).exists()) {
                            result.error("NO_SOURCE", "Source file not found", null)
                            return@setMethodCallHandler
                        }
                        try {
                            val uri = uriForCacheFile(File(sourcePath))
                            val shareIntent = Intent(Intent.ACTION_SEND).apply {
                                type = mimeType
                                putExtra(Intent.EXTRA_STREAM, uri)
                                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                            }
                            startActivity(Intent.createChooser(shareIntent, "Paylas"))
                            result.success(null)
                        } catch (e: Exception) {
                            result.error("SHARE_ERR", e.message, null)
                        }
                    }
                    "shareFiles" -> {
                        val sourcePaths = call.argument<List<String>>("sourcePaths") ?: emptyList()
                        val mimeType = call.argument<String>("mimeType") ?: "image/jpeg"
                        val uris = ArrayList<Uri>()
                        for (p in sourcePaths) {
                            val f = File(p)
                            if (f.exists()) uris.add(uriForCacheFile(f))
                        }
                        if (uris.isEmpty()) {
                            result.error("NO_SOURCE", "No files to share", null)
                            return@setMethodCallHandler
                        }
                        try {
                            val shareIntent = Intent(Intent.ACTION_SEND_MULTIPLE).apply {
                                type = mimeType
                                putParcelableArrayListExtra(Intent.EXTRA_STREAM, uris)
                                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                            }
                            startActivity(Intent.createChooser(shareIntent, "Paylas"))
                            result.success(null)
                        } catch (e: Exception) {
                            result.error("SHARE_ERR", e.message, null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun exifOrientation(path: String): Int = try {
        ExifInterface(path).getAttributeInt(ExifInterface.TAG_ORIENTATION, ExifInterface.ORIENTATION_NORMAL)
    } catch (_: Exception) { ExifInterface.ORIENTATION_NORMAL }

    // Conservative post-capture advisory, never blocks or discards a photo.
    // Compare fine-scale gradients with wider gradients in the central area.
    private fun softFocusV600(path:String):Boolean {
        val bitmap=decodeOrientedBitmap(path,640)
        try {
            val w=bitmap.width;val h=bitmap.height
            if(w<64||h<64)return false
            val pixels=IntArray(w*h);bitmap.getPixels(pixels,0,w,0,0,w,h)
            fun gray(x:Int,y:Int):Int {val c=pixels[y*w+x];return (77*Color.red(c)+150*Color.green(c)+29*Color.blue(c)) shr 8}
            var fine=0L;var wide=0L;var count=0L
            for(y in h/5 until h-h/5 step 3)for(x in w/5 until w-w/5 step 3){
                fine+=abs(gray(x+1,y)-gray(x-1,y))+abs(gray(x,y+1)-gray(x,y-1))
                wide+=abs(gray(x+3,y)-gray(x-3,y))+abs(gray(x,y+3)-gray(x,y-3))
                count++
            }
            return count>0 && wide>count*10 && fine*100<wide*24
        }finally{bitmap.recycle()}
    }

    private fun decodeOrientedBitmap(path: String, maxSide: Int): Bitmap {
        val file=File(path)
        if(TiffEngineV681.isTiff(file))return TiffEngineV681.decode(file,0,maxSide)
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeFile(path, bounds)
        require(bounds.outWidth > 0 && bounds.outHeight > 0) { "Görsel okunamadı." }
        var sample = 1
        val fullQuality = maxSide >= 3600
        while (maxOf(bounds.outWidth,bounds.outHeight)/sample > maxSide*(if(fullQuality) 1.65 else 1.35) ||
            (fullQuality && (bounds.outWidth.toLong()/sample)*(bounds.outHeight.toLong()/sample)>16_000_000L)) sample *= 2
        val bmp = BitmapFactory.decodeFile(path, BitmapFactory.Options().apply {
            inSampleSize = sample; inPreferredConfig = Bitmap.Config.ARGB_8888
        }) ?: error("Görsel okunamadı.")
        val matrix = Matrix()
        when (exifOrientation(path)) {
            ExifInterface.ORIENTATION_FLIP_HORIZONTAL -> matrix.setScale(-1f, 1f)
            ExifInterface.ORIENTATION_ROTATE_180 -> matrix.setRotate(180f)
            ExifInterface.ORIENTATION_FLIP_VERTICAL -> matrix.setScale(1f, -1f)
            ExifInterface.ORIENTATION_TRANSPOSE -> { matrix.setRotate(90f); matrix.postScale(-1f, 1f) }
            ExifInterface.ORIENTATION_ROTATE_90 -> matrix.setRotate(90f)
            ExifInterface.ORIENTATION_TRANSVERSE -> { matrix.setRotate(270f); matrix.postScale(-1f, 1f) }
            ExifInterface.ORIENTATION_ROTATE_270 -> matrix.setRotate(270f)
        }
        val oriented = if (matrix.isIdentity) bmp else Bitmap.createBitmap(bmp, 0, 0, bmp.width, bmp.height, matrix, true).also {
            if (it !== bmp) bmp.recycle()
        }
        val scale = minOf(1f, maxSide.toFloat()/maxOf(oriented.width,oriented.height))
        if (scale >= 1f) return oriented
        return Bitmap.createScaledBitmap(oriented, (oriented.width*scale).toInt().coerceAtLeast(1),
            (oriented.height*scale).toInt().coerceAtLeast(1), true).also { if (it !== oriented) oriented.recycle() }
    }

    private fun normalizeExifInPlace(file: File) {
        if (exifOrientation(file.absolutePath) in setOf(ExifInterface.ORIENTATION_NORMAL, ExifInterface.ORIENTATION_UNDEFINED)) return
        val bmp = decodeOrientedBitmap(file.absolutePath, 3600)
        val temp = File(file.parentFile, "${file.name}.normalized")
        try {
            FileOutputStream(temp).use { check(bmp.compress(Bitmap.CompressFormat.JPEG, 98, it)) }
            check(temp.renameTo(file)) { "Fotoğraf yönü kaydedilemedi." }
        } finally { bmp.recycle(); temp.delete() }
    }

    private fun parseCaptureQuad(raw: List<*>?): List<List<Double>> {
        val points = raw?.mapNotNull { item ->
            val pair = item as? List<*> ?: return@mapNotNull null
            val x = (pair.getOrNull(0) as? Number)?.toDouble() ?: return@mapNotNull null
            val y = (pair.getOrNull(1) as? Number)?.toDouble() ?: return@mapNotNull null
            listOf(x, y)
        } ?: emptyList()
        return if (validCropQuad(points)) points else emptyList()
    }

    private data class DetectionImage(
        val width: Int, val height: Int, val luma: FloatArray,
        val blue: FloatArray, val red: FloatArray, val neutral: FloatArray
    )

    private fun detectionImage(bitmap: Bitmap): DetectionImage {
        val w = bitmap.width; val h = bitmap.height
        val pixels = IntArray(w*h)
        bitmap.getPixels(pixels, 0, w, 0, 0, w, h)
        val luma = FloatArray(pixels.size)
        val blue = FloatArray(pixels.size)
        val red = FloatArray(pixels.size)
        val neutral = FloatArray(pixels.size)
        for (i in pixels.indices) {
            val c = pixels[i]
            val r = Color.red(c); val g = Color.green(c); val b = Color.blue(c)
            val v = 0.299f*r + 0.587f*g + 0.114f*b
            luma[i] = v; blue[i] = b-v; red[i] = r-v
            neutral[i] = (v-.8f*(maxOf(r,g,b)-minOf(r,g,b))).coerceIn(0f,255f)
        }
        return DetectionImage(w,h,luma,blue,red,neutral)
    }

    private fun detectImageQuad(image: DetectionImage): PageOutlineV476.Result =
        OpenCvScanV603.analyzeOriented(image.luma,image.blue,image.red,image.width,image.height,0,false)

    private fun detectCornersFromPath(path: String, seed: List<List<Double>> = emptyList(), allowFallback: Boolean = true, partialGallery: Boolean = false, autoReview: Boolean = false): List<List<Double>> {
        val seedArray = seed.map { it.toDoubleArray() }.toTypedArray().let {
            if (CaptureGeometry.valid(it)) it else emptyArray()
        }
        // Keep live CameraX at 288 for responsiveness; use finer sampling
        // only after capture, while preserving the trusted live outline check.
        val bitmap = decodeOrientedBitmap(path, 512)
        try {
            val image = detectionImage(bitmap)
            // First try to re-fit the actual shutter outline against the saved image.
            // This preserves the chosen sheet when a larger backing sheet is also visible.
            if (seedArray.isNotEmpty()) {
                val guided = PageOutlineV476.trackLiveOriented(image.luma,image.blue,image.red,image.width,image.height,0,seedArray)
                if (guided.verified && CaptureGeometry.valid(guided.corners) &&
                    PageOutlineV476.sameDocument(seedArray,guided.corners))
                    return guided.corners.map { it.toList() }
            }
            var detected = detectImageQuad(image)
            // A second pass on low-contrast stills only. It never arms auto
            // capture and every suggested corner still needs crop confirmation.
            if (!autoReview && !detected.verified && seedArray.isEmpty()) {
                val histogram=IntArray(256)
                var samples=0
                for(i in image.luma.indices step 3){
                    histogram[image.luma[i].toInt().coerceIn(0,255)]++
                    samples++
                }
                fun percentile(target:Int):Int{
                    var n=0
                    for(i in histogram.indices){n+=histogram[i];if(n>=target)return i}
                    return 255
                }
                val lo=percentile((samples*.05).toInt().coerceAtLeast(1))
                val hi=percentile((samples*.95).toInt().coerceAtLeast(1))
                if(hi-lo in 24..155 && hi>=80){
                    val gain=minOf(1.7f,200f/(hi-lo))
                    val enhanced=FloatArray(image.luma.size){((image.luma[it]-lo)*gain+20f).coerceIn(0f,255f)}
                    val retry=PageOutlineV476.analyze(enhanced,image.blue,image.red,image.width,image.height)
                    if(retry.verified && CaptureGeometry.valid(retry.corners))detected=retry
                }
            }
            val photo = detected.corners
            if (autoReview) {
                if (detected.verified && CaptureGeometry.valid(photo) &&
                    (seedArray.isEmpty() || PageOutlineV476.sameDocument(seedArray, photo)))
                    return photo.map { it.toList() }
                // A fresh, viewport-matched verified shutter outline is an editable
                // suggestion only. The crop page explicitly asks the user to confirm it.
                return if (allowFallback && seedArray.isNotEmpty()) seedArray.map { it.toList() } else emptyList()
            }
            if (CaptureGeometry.valid(photo)) {
                if (seedArray.isEmpty() || !allowFallback) return photo.map { it.toList() }
                // Compare independently detected JPEG geometry with the live
                // lock. Never let a locally fitted edge drag a verified live
                // document onto a neighbouring sheet or address window.
                if (detected.verified && PageOutlineV476.sameDocument(seedArray,photo))
                    return photo.map { it.toList() }
                // A verified, viewport-matched live outline remains the most
                // useful editable crop when the saved photo disagrees.
                return seedArray.map { it.toList() }
            }
            if (seedArray.isNotEmpty() && allowFallback) return seedArray.map { it.toList() }
            if (partialGallery && seedArray.isEmpty()) {
                val partial = DocumentDetector.partialPage(image.neutral,image.width,image.height)
                if (CaptureGeometry.valid(partial)) return partial.map { it.toList() }
            }
            return emptyList()
        } finally { bitmap.recycle() }
    }

    private fun tospikCacheTargets(): List<File> {
        val targets = mutableListOf(
            File(cacheDir, "saf_imports"),
            File(cacheDir, "exports"),
            File(cacheDir, "exports_docx"),
            File(cacheDir, "merge_tmp"),
            File(cacheDir, "signatures"),
            File(cacheDir, "scans"),
            File(cacheDir, "cloud_thumb_v662")
        )
        cacheDir.listFiles()?.filter { it.name.startsWith("exports_jpg_") || it.name.startsWith("ppt_") }?.let { targets.addAll(it) }
        return targets
    }
    private fun clearTospikCache(): Int {
        readerCacheV7198.clear()
        var deleted = 0
        val targets = tospikCacheTargets()
        for (dir in targets) {
            if (dir.exists()) {
                val items = dir.listFiles()?.size ?: 0
                if (dir.deleteRecursively()) deleted += items
            }
        }
        return deleted
    }

    private fun uriForCacheFile(file: File): Uri =
        FileProvider.getUriForFile(this, "${applicationContext.packageName}.fileprovider", file)

    private fun readMetaAndCache(uri: Uri): Map<String, Any?> {
        if (uri.scheme == "file") {
            val file = File(requireNotNull(uri.path))
            require(file.isFile) { "Dosya bulunamadı." }
            return mapOf("name" to file.name, "size" to file.length(), "cachedPath" to file.absolutePath)
        }
        var displayName = "dosya"
        var sizeBytes: Long? = null
        contentResolver.query(uri, null, null, null, null)?.use { cursor ->
            val nameIdx = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
            val sizeIdx = cursor.getColumnIndex(OpenableColumns.SIZE)
            if (cursor.moveToFirst()) {
                if (nameIdx >= 0) displayName = cursor.getString(nameIdx) ?: displayName
                if (sizeIdx >= 0 && !cursor.isNull(sizeIdx)) sizeBytes = cursor.getLong(sizeIdx)
            }
        }
        val importDir = File(cacheDir, "saf_imports").apply { mkdirs() }
        val safeDisplayName = displayName.substringAfterLast('/').substringAfterLast('\\')
        val outFile = File(importDir, "${System.nanoTime()}_$safeDisplayName")
        try {
            val input = contentResolver.openInputStream(uri) ?: error("Dosya okunamadı.")
            input.use { source -> FileOutputStream(outFile).use { output -> source.copyTo(output) } }
            require(outFile.length() > 0) { "Dosya boş." }
        } catch (e: Exception) {
            outFile.delete()
            throw e
        }
        return mapOf("name" to displayName, "size" to (sizeBytes ?: outFile.length()), "cachedPath" to outFile.absolutePath)
    }

    private fun applyPerspectiveAndFilter(
        src: Bitmap,
        corners: List<List<Double>>,
        filter: String,
        rotateDeg: Int,
        contrast: Float,
        brightness: Float,
        perspective: Boolean,
        sharpenDetail:Boolean=false
    ): Bitmap {
        val w = src.width.coerceAtLeast(1)
        val h = src.height.coerceAtLeast(1)
        require(validCropQuad(corners)) { "Geçersiz belge kenarları." }
        val isFullFrame = corners == listOf(listOf(0.0,0.0), listOf(1.0,0.0), listOf(1.0,1.0), listOf(0.0,1.0))

        val quadBmp = if (isFullFrame) {
            src
        } else if (!perspective) {
            val left = (corners.minOf { it[0] } * w).toInt().coerceIn(0, w-1)
            val top = (corners.minOf { it[1] } * h).toInt().coerceIn(0, h-1)
            val right = kotlin.math.ceil(corners.maxOf { it[0] } * w).toInt().coerceIn(left+1, w)
            val bottom = kotlin.math.ceil(corners.maxOf { it[1] } * h).toInt().coerceIn(top+1, h)
            Bitmap.createBitmap(right-left, bottom-top, Bitmap.Config.ARGB_8888).also { target ->
                val c = Canvas(target)
                c.drawColor(Color.TRANSPARENT)
                val clip = android.graphics.Path()
                corners.forEachIndexed { index, p ->
                    val x = (p[0]*w-left).toFloat(); val y = (p[1]*h-top).toFloat()
                    if (index == 0) clip.moveTo(x,y) else clip.lineTo(x,y)
                }
                clip.close()
                c.clipPath(clip)
                c.drawBitmap(src, -left.toFloat(), -top.toFloat(), Paint(Paint.ANTI_ALIAS_FLAG or Paint.FILTER_BITMAP_FLAG))
            }
        } else {
            val sx = corners.map { (it[0].coerceIn(0.0, 1.0) * w).toFloat() }
            val sy = corners.map { (it[1].coerceIn(0.0, 1.0) * h).toFloat() }
            val topW = hypot((sx[1] - sx[0]).toDouble(), (sy[1] - sy[0]).toDouble())
            val botW = hypot((sx[2] - sx[3]).toDouble(), (sy[2] - sy[3]).toDouble())
            val leftH = hypot((sx[3] - sx[0]).toDouble(), (sy[3] - sy[0]).toDouble())
            val rightH = hypot((sx[2] - sx[1]).toDouble(), (sy[2] - sy[1]).toDouble())
            val cropW = maxOf(topW, botW)
            val cropH = maxOf(leftH, rightH)
            val scale = minOf(1.0, 3600.0/maxOf(cropW,cropH))
            val outW = (cropW*scale).toInt().coerceAtLeast(2)
            val outH = (cropH*scale).toInt().coerceAtLeast(2)

            val target = Bitmap.createBitmap(outW, outH, Bitmap.Config.ARGB_8888)
            val qCanvas = Canvas(target)
            qCanvas.drawColor(Color.WHITE)
            val srcPoly = floatArrayOf(sx[0], sy[0], sx[1], sy[1], sx[2], sy[2], sx[3], sy[3])
            val dstPoly = floatArrayOf(0f, 0f, outW.toFloat(), 0f, outW.toFloat(), outH.toFloat(), 0f, outH.toFloat())
            val pm = Matrix()
            if (!pm.setPolyToPoly(srcPoly, 0, dstPoly, 0, 4)) {
                target.recycle()
                error("Perspektif düzeltilemedi. Kenarları yeniden ayarlayın.")
            }
            qCanvas.drawBitmap(src, pm, Paint(Paint.ANTI_ALIAS_FLAG or Paint.FILTER_BITMAP_FLAG))
            target
        }

        val normRot = ((rotateDeg % 360) + 360) % 360
        val rotated = if (normRot != 0) {
            val m = Matrix().apply { postRotate(normRot.toFloat()) }
            Bitmap.createBitmap(quadBmp, 0, 0, quadBmp.width, quadBmp.height, m, true).also {
                if (it !== quadBmp && quadBmp !== src) quadBmp.recycle()
            }
        } else quadBmp

        val out = Bitmap.createBitmap(rotated.width, rotated.height, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(out)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG)
        // The adaptive paper filters must operate on the oriented crop, not
        // on the full frame or a previously processed preview.
        if (filter in setOf("paper", "paper_gray", "document", "bw", "mono", "whiteboard")) {
            canvas.drawBitmap(rotated, 0f, 0f, paint)
            if (rotated !== src) rotated.recycle()
            try {
                // Normalize illumination before applying the filter-specific tonal curve.
                // Preview and final export use this exact same path at their respective resolutions.
                enhancePaper(out, filter != "paper" && filter != "whiteboard", 1f, 0f)
                // Recover edges before the paper tone curve can clip them.
                if(sharpenDetail)ScanStudioV675.sharpen(out,preTone=true)
                if (filter == "paper") sharpenDocument(out, ink = true)
                ScanToneV49.enhance(out.width,out.height,filter,contrast.toDouble(),brightness.toDouble(),
                    object : ScanToneV49.Rows {
                        override fun read(y:Int,row:IntArray) { out.getPixels(row,0,out.width,0,y,out.width,1) }
                        override fun write(y:Int,row:IntArray) { out.setPixels(row,0,out.width,0,y,out.width,1) }
                    })
                if (filter == "paper_gray" || filter == "document") sharpenDocument(out)
                return out
            } catch (e: Exception) {
                out.recycle()
                throw e
            }
        }
        if (!perspective && !isFullFrame) enhancePaper(rotated, false, 1f, 0f, fillOnly = true)
        val cm = ColorMatrix()
        when (filter) {
            "original" -> Unit
            "screen" -> {
                cm.postConcat(ColorMatrix(floatArrayOf(
                    1.10f,0f,0f,0f,-10f, 0f,1.10f,0f,0f,-10f,
                    0f,0f,1.10f,0f,-10f, 0f,0f,0f,1f,0f
                )))
            }
            "photo" -> {
                cm.postConcat(ColorMatrix(floatArrayOf(
                    1.06f, 0f, 0f, 0f, -8f,
                    0f, 1.06f, 0f, 0f, -8f,
                    0f, 0f, 1.06f, 0f, -8f,
                    0f, 0f, 0f, 1f, 0f
                )))
            }
            "gray" -> {
                cm.setSaturation(0f)
                cm.postConcat(ColorMatrix(floatArrayOf(
                    1.18f, 0f, 0f, 0f, -14f,
                    0f, 1.18f, 0f, 0f, -14f,
                    0f, 0f, 1.18f, 0f, -14f,
                    0f, 0f, 0f, 1f, 0f
                )))
            }
            "bw" -> {
                cm.setSaturation(0f)
                cm.postConcat(ColorMatrix(floatArrayOf(
                    2.10f, 0f, 0f, 0f, -168f,
                    0f, 2.10f, 0f, 0f, -168f,
                    0f, 0f, 2.10f, 0f, -168f,
                    0f, 0f, 0f, 1f, 0f
                )))
            }
            "mono" -> {
                cm.setSaturation(0f)
                cm.postConcat(ColorMatrix(floatArrayOf(
                    2.85f, 0f, 0f, 0f, -245f,
                    0f, 2.85f, 0f, 0f, -245f,
                    0f, 0f, 2.85f, 0f, -245f,
                    0f, 0f, 0f, 1f, 0f
                )))
            }
            else -> {
                cm.setSaturation(0.15f)
                cm.postConcat(ColorMatrix(floatArrayOf(
                    1.25f, 0f, 0f, 0f, -22f,
                    0f, 1.25f, 0f, 0f, -22f,
                    0f, 0f, 1.25f, 0f, -22f,
                    0f, 0f, 0f, 1f, 0f
                )))
            }
        }
        val c = contrast.coerceIn(0.6f, 2.0f)
        val b = (brightness * 255f).coerceIn(-64f, 64f)
        cm.postConcat(ColorMatrix(floatArrayOf(
            c, 0f, 0f, 0f, b,
            0f, c, 0f, 0f, b,
            0f, 0f, c, 0f, b,
            0f, 0f, 0f, 1f, 0f
        )))
        paint.colorFilter = ColorMatrixColorFilter(cm)
        canvas.drawBitmap(rotated, 0f, 0f, paint)
        if (rotated !== src) rotated.recycle()
        if (filter in setOf("document", "bw", "mono", "gray")) sharpenDocument(out)
        return out
    }

    private fun enhancePaper(bitmap: Bitmap, gray: Boolean, contrast: Float, brightness: Float, fillOnly: Boolean = false) {
        val w = bitmap.width; val h = bitmap.height
        val scale = minOf(1.0, 288.0/maxOf(w,h))
        val sw = (w*scale).toInt().coerceAtLeast(1)
        val sh = (h*scale).toInt().coerceAtLeast(1)
        val sample = Bitmap.createScaledBitmap(bitmap, sw, sh, true)
        val pixels = IntArray(sw*sh)
        try { sample.getPixels(pixels, 0, sw, 0, 0, sw, sh) }
        finally { if (sample !== bitmap) sample.recycle() }
        val model = DocumentEnhancement.PaperModel.fromSample(pixels, sw, sh)
        val row = IntArray(w)
        val c = contrast.coerceIn(0.6f,2.0f)
        val b = brightness.coerceIn(-0.25f,0.25f)
        for (y in 0 until h) {
            bitmap.getPixels(row, 0, w, 0, y, w, 1)
            if (fillOnly) model.fillRow(row,y,w,h) else model.enhanceRow(row,y,w,h,gray,c,b)
            bitmap.setPixels(row, 0, w, 0, y, w, 1)
        }
    }

    // Three-row bounded-memory unsharp mask; leaves the original/photo filters untouched.
    private fun sharpenDocument(bitmap: Bitmap, ink: Boolean = false) {
        val w = bitmap.width; val h = bitmap.height
        if (w < 3 || h < 3) return
        var prev = IntArray(w); var mid = IntArray(w); var next = IntArray(w)
        val out = IntArray(w)
        bitmap.getPixels(prev, 0, w, 0, 0, w, 1)
        bitmap.getPixels(mid, 0, w, 0, 1, w, 1)
        for (y in 1 until h-1) {
            bitmap.getPixels(next, 0, w, 0, y+1, w, 1)
            if (ink) DocumentEnhancement.inkRow(prev, mid, next, out)
            else DocumentEnhancement.sharpenRow(prev, mid, next, out)
            bitmap.setPixels(out, 0, w, 0, y, w, 1)
            val reuse = prev; prev = mid; mid = next; next = reuse
        }
    }

    private fun buildPerspectiveScannedPdf(pages: List<*>, docName: String, saveAsPdf: Boolean = true, scanQuality: String = "high", imageFormat: String = "PDF", idLayout: String = "separate", reportProgress:Boolean=true,progressOffset:Int=0,progressTotal:Int=pages.size*4): Map<String, Any> {
        require(pages.isNotEmpty()) { "Taranacak sayfa yok." }
        com.tom_roush.pdfbox.android.PDFBoxResourceLoader.init(applicationContext)
        val doc = com.tom_roush.pdfbox.pdmodel.PDDocument(com.tom_roush.pdfbox.io.MemoryUsageSetting.setupTempFileOnly().setTempDir(cacheDir))
        val previewDir = File(cacheDir, "scans/previews_${System.nanoTime()}").apply { mkdirs() }
        val previewPaths = mutableListOf<String>()

        try {
        val pairedPage = if(saveAsPdf && ((pages.size==2 && idLayout in setOf("vertical","horizontal","passport")) || (pages.size==1 && idLayout in setOf("portrait35x45","passportSingle"))))
            com.tom_roush.pdfbox.pdmodel.PDPage(com.tom_roush.pdfbox.pdmodel.common.PDRectangle.A4).also { doc.addPage(it) }
            else null
        pages.forEachIndexed { idx, rawPage ->
            OperationProgressV64.check()
            val p = rawPage as? Map<*, *> ?: error("Geçersiz sayfa.")
            val path = p["path"] as? String ?: error("Sayfa dosyası yok.")
            val src = decodeOrientedBitmap(path, if(saveAsPdf) PreferencesV47.pdfMaxSide(scanQuality) else PreferencesV47.maxSide(scanQuality))
            val filter = p["filter"] as? String ?: "document"
            val rotateDeg = (p["rotateDeg"] as? Number)?.toInt() ?: 0
            val contrast = (p["contrast"] as? Number)?.toFloat() ?: 1.15f
            val brightness = (p["brightness"] as? Number)?.toFloat() ?: 0f
            val perspective = p["distortionEnabled"] as? Boolean ?: true
            val rawCorners = p["corners"] as? List<*> ?: emptyList<Any>()
            val corners = rawCorners.mapNotNull { corner ->
                val pair = corner as? List<*> ?: return@mapNotNull null
                val x = (pair.getOrNull(0) as? Number)?.toDouble() ?: return@mapNotNull null
                val y = (pair.getOrNull(1) as? Number)?.toDouble() ?: return@mapNotNull null
                listOf(x, y)
            }
            val processed = try { applyPerspectiveAndFilter(src, corners, filter, rotateDeg, contrast, brightness, perspective, p["sharpenV675"]==true) } finally { src.recycle() }

            try {
                if(p["sharpenV675"]==true)ScanStudioV675.sharpen(processed)
                ScanCleanupV674.apply(processed,p["eraseRegionsV674"] as? List<*>,p["inkOnlyV675"]==true,p["eraseBrushV683"] as? List<*>)
                ScanCleanupV674.stamp(processed,p["stampV674"] as? String)
                ScanStudioV675.decorationsV715(processed,p["watermarkText"] as? String,p["textOverlaysV715"] as? List<*>)
                ScanStudioV675.signature(processed,p["signaturePath"] as? String,(p["signatureXV675"] as? Number)?.toDouble()?:.85,(p["signatureYV675"] as? Number)?.toDouble()?:.85,(p["signatureWidthV675"] as? Number)?.toDouble()?:.30,(p["signatureAngleV701"] as? Number)?.toDouble()?:0.0)
                val imageName = docName.filter { it.isLetterOrDigit() || it in setOf('_', '-', ' ') }.trim().ifBlank { "Belge" }
                val png = !saveAsPdf && imageFormat == "PNG"
                val ext = if(png) "png" else "jpg"
                val previewFile = File(previewDir, "${imageName}_${idx + 1}.$ext")
                FileOutputStream(previewFile).use { check(processed.compress(if(png) Bitmap.CompressFormat.PNG else Bitmap.CompressFormat.JPEG, if(saveAsPdf) PreferencesV47.pdfJpegQuality(scanQuality) else PreferencesV47.jpegQuality(scanQuality), it)) }
                previewPaths.add(previewFile.absolutePath)

                if (saveAsPdf) {
                // A standard-sized page with original high-resolution JPEG embedded once.
                val scale = 842f / maxOf(processed.width, processed.height).coerceAtLeast(1)
                val pw = (processed.width * scale).coerceAtLeast(1f)
                val ph = (processed.height * scale).coerceAtLeast(1f)
                val page = com.tom_roush.pdfbox.pdmodel.PDPage(com.tom_roush.pdfbox.pdmodel.common.PDRectangle(pw, ph))
                if(pairedPage==null)doc.addPage(page)
                val image = FileInputStream(previewFile).use {
                    com.tom_roush.pdfbox.pdmodel.graphics.image.JPEGFactory.createFromStream(doc, it)
                }
                if(pairedPage==null) {
                    com.tom_roush.pdfbox.pdmodel.PDPageContentStream(doc, page).use { it.drawImage(image, 0f, 0f, pw, ph) }
                } else {
                    val portrait=idLayout=="portrait35x45"
                    val bw=(if(portrait)35f else if(idLayout.startsWith("passport"))125f else 85.6f)*72f/25.4f
                    val bh=(if(portrait)45f else if(idLayout.startsWith("passport"))88f else 53.98f)*72f/25.4f
                    val factor=minOf(bw/processed.width,bh/processed.height)
                    val iw=processed.width*factor
                    val ih=processed.height*factor
                    val cx=pairedPage.mediaBox.width/2 + if(idLayout=="horizontal") (idx*2-1)*(bw+24f)/2 else 0f
                    val cy=pairedPage.mediaBox.height/2 + if(idLayout=="vertical"||idLayout=="passport") (1-idx*2)*(bh+24f)/2 else 0f
                    com.tom_roush.pdfbox.pdmodel.PDPageContentStream(doc,pairedPage,com.tom_roush.pdfbox.pdmodel.PDPageContentStream.AppendMode.APPEND,true,true).use { stream ->
                        if(portrait){
                            val cropped=ScanStudioV675.portrait(processed)
                            try{
                                val photo=ByteArrayOutputStream().use{buffer->check(cropped.compress(Bitmap.CompressFormat.JPEG,96,buffer));com.tom_roush.pdfbox.pdmodel.graphics.image.JPEGFactory.createFromStream(doc,buffer.toByteArray().inputStream())}
                                for(row in 0..1)for(col in 0..2)stream.drawImage(photo,55f+col*(bw+18f),pairedPage.mediaBox.height-85f-(row+1)*bh-row*18f,bw,bh)
                            }finally{if(cropped!==processed)cropped.recycle()}
                        }else stream.drawImage(image,cx-iw/2,cy-ih/2,iw,ih)
                    }
                }
                }
            } finally { processed.recycle() }
            if(reportProgress)OperationProgressV64.units(idx+1,pages.size) else OperationProgressV64.stage(progressOffset+idx+1,progressTotal,0,1)
        }
        if (!saveAsPdf) return mapOf("pdfPath" to "", "previewPaths" to previewPaths)
        val safeName = docName.filter { it.isLetterOrDigit() || it in setOf('.', '_', '-', ' ') }.trim().ifBlank { "Tospik_Tarama" }
        val finalName = if (safeName.lowercase().endsWith(".pdf")) safeName else "$safeName.pdf"
        val dir = File(cacheDir, "exports").apply { mkdirs() }
        var outFile = File(dir, finalName)
        if (outFile.exists()) outFile = File(dir, "${finalName.substringBeforeLast('.')}_${System.nanoTime()}.pdf")
        try { doc.save(outFile) } catch (e: Exception) { outFile.delete(); throw e }
        return mapOf(
            "pdfPath" to outFile.absolutePath,
            "previewPaths" to previewPaths
        )
        } catch (e: Exception) { previewDir.deleteRecursively(); throw e } catch(e:OutOfMemoryError){previewDir.deleteRecursively();throw e} finally { doc.close() }
    }

    private fun buildPdfFromImages(uris: List<String>): String {
        val doc = PdfDocument()
        var pageNum = 0
        for (raw in uris) {
            val bitmap = contentResolver.openInputStream(Uri.parse(raw))?.use { BitmapFactory.decodeStream(it) } ?: continue
            pageNum += 1
            val page = doc.startPage(PdfDocument.PageInfo.Builder(bitmap.width, bitmap.height, pageNum).create())
            page.canvas.drawBitmap(bitmap, 0f, 0f, null)
            doc.finishPage(page)
            bitmap.recycle()
            OperationProgressV64.units(pageNum,uris.size)
        }
        val outFile = File(File(cacheDir, "exports").apply { mkdirs() }, "tospik_export_${System.currentTimeMillis()}.pdf")
        FileOutputStream(outFile).use { doc.writeTo(it) }
        doc.close()
        return outFile.absolutePath
    }

    private fun renderPdfToJpgs(cachedPath: String): List<String> {
        val srcFile = File(cachedPath)
        require(srcFile.exists()) { "Dosya bulunamadi: $cachedPath" }
        val outDir = File(cacheDir, "exports_jpg_${System.currentTimeMillis()}").apply { mkdirs() }
        val outPaths = mutableListOf<String>()
        ParcelFileDescriptor.open(srcFile, ParcelFileDescriptor.MODE_READ_ONLY).use { pfd ->
            PdfRenderer(pfd).use { renderer ->
                for (i in 0 until renderer.pageCount) {
                    renderer.openPage(i).use { page ->
                        val width = (page.width * 2).coerceAtMost(4096)
                        val height = (page.height * 2).coerceAtMost(4096)
                        val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888).apply { eraseColor(Color.WHITE) }
                        page.render(bitmap, null, Matrix().apply {
                            setScale(width.toFloat() / page.width.coerceAtLeast(1), height.toFloat() / page.height.coerceAtLeast(1))
                        }, PdfRenderer.Page.RENDER_MODE_FOR_PRINT)
                        val outFile = File(outDir, "page_${i + 1}.jpg")
                        FileOutputStream(outFile).use { bitmap.compress(Bitmap.CompressFormat.JPEG, 90, it) }
                        bitmap.recycle()
                        outPaths.add(outFile.absolutePath)
                        OperationProgressV64.units(i+1,renderer.pageCount)
                    }
                }
            }
        }
        return outPaths
    }

    // Keep PDF objects, searchable text and vector graphics rather than rasterizing.
    private fun mergePdfUris(uris: List<String>): String {
        require(uris.size >= 2) { "En az iki PDF gerekli." }
        com.tom_roush.pdfbox.android.PDFBoxResourceLoader.init(applicationContext)
        val tempDir = File(cacheDir, "merge_tmp/" + java.util.UUID.randomUUID().toString()).apply { mkdirs() }
        val outFile = File(File(cacheDir, "exports").apply { mkdirs() }, "tospik_merged_${System.nanoTime()}.pdf")
        try {
            val merger = com.tom_roush.pdfbox.multipdf.PDFMergerUtility()
            uris.forEachIndexed { index, raw ->
                val uri = Uri.parse(raw)
                val source = if (uri.scheme == "file") {
                    File(requireNotNull(uri.path))
                } else {
                    val temp = File(tempDir, "source_$index.pdf")
                    val input = contentResolver.openInputStream(uri) ?: error("PDF okunamadı.")
                    input.use { from -> temp.outputStream().use { to -> from.copyTo(to) } }
                    temp
                }
                require(source.isFile && source.length() > 0) { "PDF dosyası okunamadı." }
                merger.addSource(source)
                OperationProgressV64.units(index+1,uris.size*2)
            }
            merger.destinationFileName = outFile.absolutePath
            merger.mergeDocuments(com.tom_roush.pdfbox.io.MemoryUsageSetting.setupTempFileOnly().setTempDir(cacheDir))
            check(outFile.isFile && outFile.length() > 0) { "Birleştirilmiş PDF oluşmadı." }
            return outFile.absolutePath
        } catch (e: Exception) {
            outFile.delete()
            throw e
        } finally {
            tempDir.deleteRecursively()
        }
    }

    private fun renderReaderPage(path: String, index: Int, maxSide: Int): ByteArray {
        val bitmap=renderReaderBitmapV7198(path,index,maxSide)
        try { return ByteArrayOutputStream().use { out ->
            check(bitmap.compress(Bitmap.CompressFormat.PNG,100,out));out.toByteArray()
        } } finally { bitmap.recycle() }
    }

    private fun renderReaderBitmapV7198(path: String, index: Int, maxSide: Int): Bitmap {
        ParcelFileDescriptor.open(File(path), ParcelFileDescriptor.MODE_READ_ONLY).use { fd ->
            PdfRenderer(fd).use { pdf ->
                require(index in 0 until pdf.pageCount) { "Geçersiz sayfa." }
                pdf.openPage(index).use { page ->
                    val scale = maxSide.toFloat() / maxOf(page.width, page.height).coerceAtLeast(1)
                    val w = (page.width * scale).toInt().coerceAtLeast(1)
                    val h = (page.height * scale).toInt().coerceAtLeast(1)
                    val bitmap = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
                    try {
                        bitmap.eraseColor(Color.WHITE)
                        page.render(bitmap, null, Matrix().apply { setScale(scale, scale) }, PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY)
                        return bitmap
                    } catch(t:Throwable) { bitmap.recycle(); throw t }
                }
            }
        }
    }

    /** On-device OCR; normalized rectangles are measured in the exact displayed page. */
    private fun canvasOcrV49(path:String,index:Int,detail:Boolean=false,words:Boolean=false,receiptMode:Boolean=false,receiptEnhanced:Boolean=false):List<Map<String,Any>> {
        val bmp=renderReaderBitmapV7198(path,index,if(receiptEnhanced)4200 else if(receiptMode)3400 else 2200)
        val recognizer=TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)
        var pendingInput:Bitmap?=null
        try {
            val w=bmp.width;val h=bmp.height
            val regions=mutableListOf<Map<String,Any>>()
            val boxes=mutableListOf<IntArray>()
            fun read(input:Bitmap,ox:Int,oy:Int,timeout:Long) {
                val task=recognizer.process(InputImage.fromBitmap(input,0))
                val recognized=try {
                    Tasks.await(task,timeout,java.util.concurrent.TimeUnit.SECONDS)
                } catch(e:java.util.concurrent.TimeoutException) {
                    // A timed-out ML task may still read its input. Release only after completion.
                    pendingInput=input
                    task.addOnCompleteListener { input.recycle(); recognizer.close() }
                    throw e
                }
                fun addRegion(rect:android.graphics.Rect?,rawValue:String){
                    if(rect==null)return
                    val value=rawValue.trim()
                    if(value.isEmpty()||regions.size>=600)return
                    val pad=(rect.height()/12).coerceIn(1,4)
                    val left=(ox+rect.left-pad).coerceIn(0,w-1)
                    val top=(oy+rect.top-pad).coerceIn(0,h-1)
                    val right=(ox+rect.right+pad).coerceIn(left+1,w)
                    val bottom=(oy+rect.bottom+pad).coerceIn(top+1,h)
                    val box=intArrayOf(left,top,right,bottom)
                    if(boxes.any{PdfEditorV50Rules.overlaps(it,box)})return
                    val samples=mutableListOf<Int>()
                    for(i in 0..8){
                        val x=(left+(right-left-1)*i/8).coerceIn(0,w-1)
                        samples.add(bmp.getPixel(x,(top-2).coerceAtLeast(0)))
                        samples.add(bmp.getPixel(x,(bottom+1).coerceAtMost(h-1)))
                    }
                    val red=samples.map{Color.red(it)}.sorted()[samples.size/2]
                    val green=samples.map{Color.green(it)}.sorted()[samples.size/2]
                    val blue=samples.map{Color.blue(it)}.sorted()[samples.size/2]
                    val candidates=mutableListOf<Pair<Int,Int>>()
                    val step=maxOf(1,minOf(right-left,bottom-top)/28)
                    for(yy in top until bottom step step)for(xx in left until right step step){
                        val c=bmp.getPixel(xx,yy)
                        val delta=kotlin.math.abs(Color.red(c)-red)+kotlin.math.abs(Color.green(c)-green)+kotlin.math.abs(Color.blue(c)-blue)
                        if(delta>=35)candidates.add(Pair(delta,c))
                    }
                    val strong=candidates.sortedByDescending{it.first}.take(maxOf(1,candidates.size/4)).map{it.second}
                    val ink=if(strong.isEmpty())0x111111 else {
                        fun median(channel:(Int)->Int)=strong.map(channel).sorted()[strong.size/2]
                        (median{Color.red(it)} shl 16) or (median{Color.green(it)} shl 8) or median{Color.blue(it)}
                    }
                    boxes.add(box)
                    regions.add(mapOf("text" to value.take(500),"x" to left.toDouble()/w,
                        "y" to top.toDouble()/h,"width" to (right-left).toDouble()/w,
                        "height" to (bottom-top).toDouble()/h,
                        "background" to ((red shl 16) or (green shl 8) or blue),"inkColor" to ink))
                }
                // Fuse the whole page once, or explicit receipt bands; keep the existing
                // bounded detail pass on the primary engine for responsive word selection.
                if(input===bmp||receiptMode||regions.isEmpty()){
                    val fused=DocumentOcrV680.fromVision(this,input,recognized,latin=receiptMode,fastIfReliable=true)
                    for(region in if(words)fused.words else fused.lines)addRegion(DocumentOcrV680.rect(region),region.text)
                }else for(block in recognized.textBlocks) for(line in block.lines){
                    if(words) line.elements.forEach{addRegion(it.boundingBox,it.text)}
                    else addRegion(line.boundingBox,line.text)
                }
            }
            if(!receiptEnhanced)read(bmp,0,0,25)
            // Enhanced receipt retry starts with contrast-corrected strips so
            // an incorrect full-page rectangle cannot suppress a better read.
            // Opt-in detail pass: bounded overlapping tiles, same local OCR model.
            // Retain full-page results and add only non-overlapping missed lines.
            if(detail&&w>=300&&h>=300){
                val deadline=System.nanoTime()+java.util.concurrent.TimeUnit.SECONDS.toNanos(25)
                for(box in if(receiptMode){
                    val band=(h/3).coerceAtLeast(1);val overlap=(band/6).coerceAtLeast(1)
                    (0 until 3).map{n->intArrayOf(0,maxOf(0,n*band-overlap),w,if(n==2)h else minOf(h,(n+1)*band+overlap))}
                }else PdfEditorV50Rules.tiles(w,h).toList()){
                    val remaining=java.util.concurrent.TimeUnit.NANOSECONDS.toSeconds(deadline-System.nanoTime())
                    if(remaining<2||regions.size>=600)break
                    val rawTile=Bitmap.createBitmap(bmp,box[0],box[1],box[2]-box[0],box[3]-box[1])
                    val tile=if(receiptMode){
                        val tw=rawTile.width;val th=rawTile.height
                        val pixels=IntArray(tw*th)
                        rawTile.getPixels(pixels,0,tw,0,0,tw,th)
                        // Mild luminance contrast stretch; never applied to the user's saved file.
                        for(i in pixels.indices){
                            val c=pixels[i];val gray=(Color.red(c)*30+Color.green(c)*59+Color.blue(c)*11)/100
                            val v=((gray-145)*1.30+170).toInt().coerceIn(0,255)
                            pixels[i]=Color.rgb(v,v,v)
                        }
                        Bitmap.createBitmap(pixels,tw,th,Bitmap.Config.ARGB_8888).also{if(rawTile!==bmp)rawTile.recycle()}
                    }else rawTile
                    try { read(tile,box[0],box[1],minOf(remaining,10L)) }
                    catch(_:java.util.concurrent.TimeoutException){break}
                    finally { if(tile!==bmp&&tile!==pendingInput)tile.recycle() }
                }
            }
            if(receiptEnhanced&&regions.isEmpty()&&pendingInput==null)read(bmp,0,0,15)
            if(regions.isEmpty()&&pendingInput==null){
                val retry=OcrRetryV678.contrast(bmp)
                if(retry!=null){
                    try{read(retry,0,0,15)}
                    catch(_:java.util.concurrent.TimeoutException){}
                    finally{if(retry!==pendingInput)retry.recycle()}
                }
            }
            return regions
        } finally { if(pendingInput==null)recognizer.close(); if(bmp!==pendingInput)bmp.recycle() }
    }

    private fun searchReaderPdf(path: String, query: String): List<Int> {
        require(query.isNotBlank()) { "Aranacak sözcüğü yazın." }
        com.tom_roush.pdfbox.android.PDFBoxResourceLoader.init(applicationContext)
        val matches = mutableListOf<Int>()
        var allowExtraSearch=false
        com.tom_roush.pdfbox.pdmodel.PDDocument.load(File(path),
            com.tom_roush.pdfbox.io.MemoryUsageSetting.setupTempFileOnly().setTempDir(cacheDir)).use { doc ->
            allowExtraSearch=!doc.isEncrypted && doc.currentAccessPermission.canExtractContent()
            val stripper = com.tom_roush.pdfbox.text.PDFTextStripper()
            for (page in 1..doc.numberOfPages) {
                stripper.startPage = page
                stripper.endPage = page
                if (stripper.getText(doc).contains(query.trim(), ignoreCase = true)) matches.add(page - 1)
            }
        }
        if(allowExtraSearch && Build.VERSION.SDK_INT>=35){
            matches.addAll(PdfiumSearchV682.additionalMatches(File(path),query.trim(),matches))
        }
        return matches.distinct().sorted()
    }

    private fun compressImageUris(uris: List<String>, quality: Int): List<String> {
        val outDir = File(cacheDir, "exports_jpg_${System.currentTimeMillis()}").apply { mkdirs() }
        val outPaths = mutableListOf<String>()
        uris.forEachIndexed { idx, raw ->
            val bmp = contentResolver.openInputStream(Uri.parse(raw))?.use { BitmapFactory.decodeStream(it) } ?: return@forEachIndexed
            val outFile = File(outDir, "compressed_${idx + 1}.jpg")
            FileOutputStream(outFile).use { bmp.compress(Bitmap.CompressFormat.JPEG, quality, it) }
            bmp.recycle()
            outPaths.add(outFile.absolutePath)
            OperationProgressV64.units(idx+1,uris.size)
        }
        return outPaths
    }

    private fun extractPdfTextToDocx(cachedPath: String, sourceName: String, mode: String = "smart688"): String = OfficeOcrV679.withSessionV688 {
        val src=File(cachedPath);require(src.isFile){"Dosya bulunamadı."}
        if(mode=="smart688"){val out=File(File(cacheDir,"exports_docx").apply{mkdirs()},"tospik_${System.nanoTime()}.docx");return@withSessionV688 OfficeConversionV688.pdfToRich(this,src,out)}
        val editable=mode=="editable"
        val recognizer=if(editable)TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS) else null
        val outFile=File(File(cacheDir,"exports_docx").apply{mkdirs()},"tospik_${System.nanoTime()}.docx")
        com.tom_roush.pdfbox.android.PDFBoxResourceLoader.init(applicationContext)
        val nativeText=if(editable)com.tom_roush.pdfbox.pdmodel.PDDocument.load(src,
            com.tom_roush.pdfbox.io.MemoryUsageSetting.setupTempFileOnly().setTempDir(cacheDir)) else null
        val stripper=if(editable)com.tom_roush.pdfbox.text.PDFTextStripper().apply{setSortByPosition(true)} else null
        var hasText=false
        try{
            if(nativeText!=null)require(nativeText.currentAccessPermission.canExtractContent()){ "Belge metin çıkarmaya izin vermiyor." }
            ParcelFileDescriptor.open(src,ParcelFileDescriptor.MODE_READ_ONLY).use{fd->
                PdfRenderer(fd).use{renderer->
                    OfficeDocuments.writePdfDocx(outFile,renderer.pageCount,editable){i,sink->
                        val native=if(nativeText!=null&&stripper!=null){
                            stripper.startPage=i+1;stripper.endPage=i+1;stripper.getText(nativeText).trim()
                        }else ""
                        renderer.openPage(i).use{page->
                            val scale=minOf(2f,1800f/page.width,2546f/page.height)
                            val width=(page.width*scale).toInt().coerceAtLeast(1)
                            val height=(page.height*scale).toInt().coerceAtLeast(1)
                            val bitmap=Bitmap.createBitmap(width,height,Bitmap.Config.ARGB_8888)
                            try{
                                bitmap.eraseColor(Color.WHITE)
                                page.render(bitmap,null,Matrix().apply{setScale(width.toFloat()/page.width,height.toFloat()/page.height)},PdfRenderer.Page.RENDER_MODE_FOR_PRINT)
                                if(recognizer==null)sink.image(page.width,page.height){stream->
                                    check(bitmap.compress(Bitmap.CompressFormat.JPEG,90,stream)){"Sayfa yazılamadı."}
                                }else if(native.isNotBlank()&&nativeText!=null){
                                    hasText=true
                                    val glyphs=PdfLayoutV669.gridGlyphs(nativeText,i,width,height)
                                    val grid=PdfLayoutV669.grid(bitmap,page.width,page.height,glyphs,this,"word")
                                    if(grid!=null)sink.table674(grid)else{
                                        val layout=PdfLayoutV669.page(nativeText,i)
                                        if(layout.text.isNotEmpty()&&DocumentEngineV685.sameText(native,layout.text.map{it.text}))sink.positioned(layout)else sink.text(native.lines())
                                    }
                                }else{
                                    val vision=OcrRetryV678.read(recognizer,bitmap,60)
                                    val words=OfficeOcrV679.words(this,bitmap,vision)
                                    val layout=OfficeOcrV679.layout(bitmap,vision,words)
                                    if(layout.text.any{it.text.isNotBlank()}||words.any{it.text.isNotBlank()})hasText=true
                                    val grid=PdfLayoutV669.grid(bitmap,page.width,page.height,words,this,"word")
                                    if(grid!=null)sink.table674(grid)else sink.positioned(layout)
                                }
                            }finally{bitmap.recycle()}
                        }
                        OperationProgressV64.units(i+1,renderer.pageCount)
                    }
                }
            }
            require(!editable||hasText){"PDF içinde okunabilir metin bulunamadı. Görünümü koru seçeneğini kullanın."}
            outFile.absolutePath
        }catch(e:Exception){outFile.delete();throw e}finally{nativeText?.close();recognizer?.close()}
    }

    private fun convertDocxToPdf(cachedPath: String, sourceName: String): String {
        val out=File(File(cacheDir,"exports").apply{mkdirs()},"tospik_docx_${System.currentTimeMillis()}.pdf")
        val doc=PdfDocument()
        var page:PdfDocument.Page?=null
        var number=0
        var y=80f
        val paint=android.text.TextPaint(Paint.ANTI_ALIAS_FLAG).apply{color=Color.BLACK;textSize=30f}
        fun finish(){page?.let{doc.finishPage(it)};page=null;y=80f}
        fun canvas():android.graphics.Canvas{
            if(page==null){number++;page=doc.startPage(PdfDocument.PageInfo.Builder(1240,1754,number).create());page!!.canvas.drawColor(Color.WHITE)}
            return page!!.canvas
        }
        try{
            java.util.zip.ZipFile(File(cachedPath)).use{zip->
                val blocks=DocxContentV64.read(zip)
                require(blocks.any{it.kind=="image"||(it.kind=="text"&&it.value.isNotBlank())}){"DOCX içinde dönüştürülebilir içerik bulunamadı."}
                blocks.forEachIndexed{index,block->
                    when(block.kind){
                        "page"->finish()
                        "image"->{
                            val entry=zip.getEntry(block.value)?:error("Belge görseli bulunamadı.")
                            require(entry.size in 1L..(32L*1024*1024)){"Belge görseli çok büyük."}
                            val bounds=BitmapFactory.Options().apply{inJustDecodeBounds=true}
                            zip.getInputStream(entry).use{BitmapFactory.decodeStream(it,null,bounds)}
                            require(bounds.outWidth>0&&bounds.outHeight>0){"Belge görseli okunamadı."}
                            var sample=1
                            while(maxOf(bounds.outWidth,bounds.outHeight)/sample>2600)sample*=2
                            val bmp=zip.getInputStream(entry).use{BitmapFactory.decodeStream(it,null,BitmapFactory.Options().apply{inSampleSize=sample})}
                                ?:error("Görsel biçimi desteklenmiyor.")
                            try{
                                val scale=minOf(1080f/bmp.width,1594f/bmp.height)
                                val width=bmp.width*scale;val height=bmp.height*scale
                                if(y+height>1674f)finish()
                                canvas().drawBitmap(bmp,null,android.graphics.RectF((1240-width)/2,y,(1240+width)/2,y+height),Paint(Paint.FILTER_BITMAP_FLAG))
                                y+=height+14
                            }finally{bmp.recycle()}
                        }
                        "text"->{
                            val content=block.value.ifEmpty{" "}
                            paint.textSize=(block.size*2.08).toFloat()
                            paint.typeface=Typeface.create(block.font.ifBlank{"sans-serif"},when{
                                block.bold&&block.italic->Typeface.BOLD_ITALIC;block.bold->Typeface.BOLD;block.italic->Typeface.ITALIC;else->Typeface.NORMAL
                            })
                            paint.color=if(block.color.matches(Regex("[0-9A-Fa-f]{6}")))Color.parseColor("#"+block.color) else Color.BLACK
                            val x=80f+(block.indent*2.08).toFloat()
                            val alignment=when(block.alignment){
                                "center"->android.text.Layout.Alignment.ALIGN_CENTER;"right","end"->android.text.Layout.Alignment.ALIGN_OPPOSITE;else->android.text.Layout.Alignment.ALIGN_NORMAL
                            }
                            y+=(block.before*2.08).toFloat()
                            val layout=android.text.StaticLayout.Builder.obtain(content,0,content.length,paint,(1160f-x).toInt().coerceAtLeast(160))
                                .setAlignment(alignment).setIncludePad(false).setLineSpacing(4f,1f).build()
                            var first=0
                            while(first<layout.lineCount){
                                if(y+layout.getLineBottom(first)-layout.getLineTop(first)>1674f)finish()
                                val base=layout.getLineTop(first)
                                var last=first
                                while(last+1<layout.lineCount&&y+layout.getLineBottom(last+1)-base<=1674f)last++
                                val height=(layout.getLineBottom(last)-base).toFloat()
                                val cv=canvas();cv.save()
                                cv.clipRect(x,y,1160f,y+height)
                                cv.translate(x,y-base);layout.draw(cv);cv.restore()
                                y+=height+(block.after*2.08).toFloat();first=last+1
                                if(first<layout.lineCount)finish()
                            }
                        }
                    }
                    OperationProgressV64.units(index+1,blocks.size)
                }
            }
            finish();require(number>0){"PDF sayfası oluşturulamadı."}
            FileOutputStream(out).use{doc.writeTo(it)}
            return out.absolutePath
        }catch(e:Exception){out.delete();throw e}finally{finish();doc.close()}
    }

    override fun onResume(){
        super.onResume()
        readerCacheV7198.resize(readerBudgetV7198())
        cloudV64.onResume()
    }
    override fun onNewIntent(intent:Intent){
        super.onNewIntent(intent)
        cloudV64.onRedirect(intent.data)
    }
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if(cloudV64.onActivityResult(requestCode,resultCode,data))return
        facebookV600.onActivityResult(requestCode,resultCode,data)
        when (requestCode) {
            reqCertificateV682 -> {
                val cb=pendingResult;pendingResult=null
                cb?.success(if(resultCode==Activity.RESULT_OK)data?.data?.toString() else null)
            }
            reqProfileV58 -> {
                val cb=pendingResult;pendingResult=null
                val bitmap=if(resultCode==Activity.RESULT_OK)data?.extras?.get("data") as? Bitmap else null
                if(bitmap==null)cb?.success(null) else try{
                    val bytes=ByteArrayOutputStream().use{bitmap.compress(Bitmap.CompressFormat.PNG,100,it);it.toByteArray()}
                    cb?.success(bytes)
                }catch(e:Exception){cb?.error("CAMERA",e.message,null)}finally{bitmap.recycle()}
            }
            reqFilesV56 -> {
                val cb=pendingFilesV56;pendingFilesV56=null;cb?.success(DeviceFilesV55.granted())
            }
            reqFolderV54 -> {
                val cb=pendingResult;pendingResult=null
                val uri=data?.data
                if(resultCode==Activity.RESULT_OK&&uri!=null){
                    try{
                        contentResolver.takePersistableUriPermission(uri,Intent.FLAG_GRANT_READ_URI_PERMISSION)
                        cb?.success(true)
                    }catch(e:Exception){cb?.error("FOLDER",e.message,null)}
                }else cb?.success(false)
            }
            reqGoogleAccount -> {
                val cb = pendingResult
                pendingResult = null
                if (resultCode == Activity.RESULT_OK && data != null) {
                    val accountName = data.getStringExtra(AccountManager.KEY_ACCOUNT_NAME)
                    val accountType = data.getStringExtra(AccountManager.KEY_ACCOUNT_TYPE)
                    if (!accountName.isNullOrBlank()) {
                        cb?.success(mapOf("email" to accountName, "name" to accountName.substringBefore("@"), "provider" to (accountType ?: "google")))
                    } else cb?.success(null)
                } else cb?.success(null)
            }
            reqPickFiles -> {
                val cb = pendingResult
                pendingResult = null
                if (resultCode == Activity.RESULT_OK && data != null) {
                    val uris = mutableListOf<String>()
                    val clip = data.clipData
                    if (clip != null) {
                        for (i in 0 until clip.itemCount) clip.getItemAt(i)?.uri?.let { uris.add(it.toString()) }
                    } else data.data?.let { uris.add(it.toString()) }
                    if((data.flags and Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION)!=0){
                        for(raw in uris)try{contentResolver.takePersistableUriPermission(Uri.parse(raw),Intent.FLAG_GRANT_READ_URI_PERMISSION)}catch(_:Exception){}
                    }
                    cb?.success(uris)
                } else cb?.success(emptyList<String>())
            }
            reqSaveFile -> {
                val cb = pendingResult
                val srcPath = pendingSaveSourcePath
                pendingResult = null
                pendingSaveSourcePath = null
                if (resultCode == Activity.RESULT_OK && data?.data != null && srcPath != null) {
                    try {
                        val output = contentResolver.openOutputStream(data.data!!) ?: error("Hedef dosya açılamadı.")
                        output.use { out -> FileInputStream(File(srcPath)).use { it.copyTo(out) } }
                        cb?.success(true)
                    } catch (e: Exception) {
                        cb?.error("SAVE_ERR", e.message, null)
                    }
                } else cb?.success(false)
            }
        }
    }
}
