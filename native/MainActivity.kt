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
import kotlin.math.atan2
import kotlin.math.hypot

private data class LiveDocumentState(
    val corners: List<List<Double>> = emptyList(),
    val stabilityCount: Int = 0,
    val lowLight: Boolean = false,
    val timestamp: Long = 0L
)

private object CameraXBridge {
    var activeImageCapture: ImageCapture? = null
    @Volatile var activePreviewView: PreviewView? = null
    var activeCamera: Camera? = null
    var lastError: String? = null
    var currentFlashMode: Int = ImageCapture.FLASH_MODE_AUTO
    var autoCaptureEnabled: Boolean = true
    var autoEnabledAt: Long = 0L
    var lastTapAt: Long = 0L
    var tapX: Float = .5f
    var tapY: Float = .5f
    @Volatile var scanState = LiveDocumentState()
}

private fun cornersDelta(a: List<List<Double>>, b: List<List<Double>>): Double {
    if (a.size != 4 || b.size != 4) return 1.0
    return (0 until 4).maxOf { i -> hypot(a[i][0] - b[i][0], a[i][1] - b[i][1]) }
}

private fun blendCorners(prev: List<List<Double>>, next: List<List<Double>>): List<List<Double>> {
    if (prev.size != 4 || next.size != 4) return next
    return (0 until 4).map { i ->
        listOf(prev[i][0] * 0.35 + next[i][0] * 0.65, prev[i][1] * 0.35 + next[i][1] * 0.65)
    }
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

private fun orderQuadClockwise(raw: List<List<Double>>): List<List<Double>> {
    if (raw.size != 4) return emptyList()
    val cx = raw.map { it[0] }.average()
    val cy = raw.map { it[1] }.average()
    val sorted = raw.sortedBy { atan2(it[1]-cy, it[0]-cx) }
    val start = sorted.indices.minByOrNull { sorted[it][0]+sorted[it][1] } ?: 0
    return (0 until 4).map { sorted[(start+it)%4] }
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
    private var previousRaw: List<List<Double>> = emptyList()
    private var anchor: List<List<Double>> = emptyList()
    private var smoothed: List<List<Double>> = emptyList()
    private var stableCount = 0

    init {
        CameraXBridge.activePreviewView = previewView
        CameraXBridge.lastTapAt = 0L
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
            analysis.setAnalyzer(analysisExecutor) { proxy ->
                try {
                    val now = SystemClock.elapsedRealtime()
                    if (!disposed && now - lastAnalysisMs >= 130L) {
                        if (now - lastAnalysisMs > 650L) {
                            stableCount = 0; previousRaw = emptyList(); anchor = emptyList(); smoothed = emptyList()
                        }
                        lastAnalysisMs = now
                        val (raw, lowLight) = analyzeProxyCorners(proxy)
                        if (raw.size == 4) {
                            val consistent = cornersDelta(previousRaw, raw) < 0.022 && cornersDelta(anchor, raw) < 0.035
                            if (!consistent) { stableCount = 1; anchor = raw; smoothed = raw }
                            else { stableCount = (stableCount+1).coerceAtMost(10); smoothed = blendCorners(smoothed, raw) }
                            previousRaw = raw
                        } else {
                            stableCount = 0; previousRaw = emptyList(); anchor = emptyList(); smoothed = emptyList()
                        }
                        if (!disposed && CameraXBridge.activePreviewView === previewView) {
                            CameraXBridge.scanState = LiveDocumentState(smoothed, stableCount, lowLight, now)
                        }
                    }
                } catch (e: Exception) {
                    stableCount = 0; previousRaw = emptyList(); anchor = emptyList(); smoothed = emptyList()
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
            try {
                val point = previewView.meteringPointFactory.createPoint(previewView.width/2f, previewView.height/2f)
                cam.cameraControl.startFocusAndMetering(
                    FocusMeteringAction.Builder(point, FocusMeteringAction.FLAG_AF or FocusMeteringAction.FLAG_AE)
                        .setAutoCancelDuration(3, TimeUnit.SECONDS).build()
                )
            } catch (_: Exception) {}
        } catch (e: Exception) {
            CameraXBridge.lastError = e.message ?: e.javaClass.simpleName
            CameraXBridge.activeImageCapture = null
            CameraXBridge.activeCamera = null
            Log.e("TospikCam", "bindToLifecycle failed", e)
        }
    }

    private fun analyzeProxyCorners(proxy: ImageProxy): Pair<List<List<Double>>, Boolean> {
        val plane = proxy.planes.firstOrNull() ?: return Pair(emptyList(), false)
        val crop = proxy.cropRect
        val w = crop.width(); val h = crop.height()
        if (w < 32 || h < 32) return Pair(emptyList(), false)
        val scale = minOf(1.0, 320.0/maxOf(w,h))
        val sw = (w*scale).toInt().coerceAtLeast(32)
        val sh = (h*scale).toInt().coerceAtLeast(32)
        val luma = FloatArray(sw*sh)
        val neutral = FloatArray(sw*sh)
        val buf = plane.buffer
        val uPlane = proxy.planes.getOrNull(1)
        val vPlane = proxy.planes.getOrNull(2)
        val uBuf = uPlane?.buffer
        val vBuf = vPlane?.buffer
        var sum = 0.0
        var colorSum = 0.0
        for (y in 0 until sh) {
            val py = crop.top + (y.toDouble()*(h-1)/(sh-1)).toInt()
            for (x in 0 until sw) {
                val px = crop.left + (x.toDouble()*(w-1)/(sw-1)).toInt()
                val idx = buf.position() + py*plane.rowStride + px*plane.pixelStride
                val v = if (idx in 0 until buf.limit()) (buf.get(idx).toInt() and 255).toFloat() else 0f
                val k = y*sw+x
                luma[k] = v; sum += v
                var colorSpread = 0f
                if (uPlane != null && vPlane != null && uBuf != null && vBuf != null) {
                    val ui = uBuf.position() + py/2*uPlane.rowStride + px/2*uPlane.pixelStride
                    val vi = vBuf.position() + py/2*vPlane.rowStride + px/2*vPlane.pixelStride
                    if (ui in 0 until uBuf.limit() && vi in 0 until vBuf.limit()) {
                        val cb = (uBuf.get(ui).toInt() and 255) - 128f
                        val cr = (vBuf.get(vi).toInt() and 255) - 128f
                        val r = 1.402f*cr
                        val g = -0.344136f*cb-0.714136f*cr
                        val b = 1.772f*cb
                        colorSpread = maxOf(r,g,b)-minOf(r,g,b)
                    }
                }
                colorSum += colorSpread
                neutral[k] = (v-0.8f*colorSpread).coerceIn(0f,255f)
            }
        }
        // Neutral paper stands out against colored/textured surfaces such as wood.
        // Fall back to the original luminance for colored pages and cards.
        val preferred = if (colorSum/(sw*sh) > 12.0) DocumentDetector.detect(neutral, sw, sh) else emptyArray<DoubleArray>()
        val points = (if (preferred.size == 4) preferred else DocumentDetector.detect(luma, sw, sh)).map { it.toList() }
        // ImageInfo rotation is clockwise. Rotate into the visible display coordinate system.
        val rotated = when (proxy.imageInfo.rotationDegrees) {
            90 -> points.map { listOf(1.0-it[1], it[0]) }
            180 -> points.map { listOf(1.0-it[0], 1.0-it[1]) }
            270 -> points.map { listOf(it[1], 1.0-it[0]) }
            else -> points
        }
        return Pair(orderQuadClockwise(rotated), sum/(sw*sh) < 58.0)
    }

    override fun getView(): View = previewView
    override fun dispose() {
        disposed = true
        if (CameraXBridge.activePreviewView === previewView) {
            CameraXBridge.activePreviewView = null
            CameraXBridge.activeImageCapture = null
            CameraXBridge.activeCamera = null
            CameraXBridge.scanState = LiveDocumentState()
            provider?.unbindAll()
        }
        analysisExecutor.shutdown()
    }
}

private class CameraXPreviewFactory(private val owner: LifecycleOwner) :
    PlatformViewFactory(StandardMessageCodec.INSTANCE) {
    override fun create(context: Context, viewId: Int, args: Any?): PlatformView =
        CameraXPreviewView(context, owner)
}

class MainActivity : FlutterFragmentActivity() {
    private val channelName = "tospik/saf_picker"
    private val reqPickFiles = 4091
    private val reqSaveFile = 4092
    private val reqCamPerm = 4094
    private val reqGoogleAccount = 4095
    private val ioExecutor = Executors.newSingleThreadExecutor()
    private var pendingResult: MethodChannel.Result? = null
    private var pendingPermResult: MethodChannel.Result? = null
    private var pendingSaveSourcePath: String? = null

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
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
                    "runExtraTool" -> {
                        val args = call.arguments as? Map<*, *> ?: emptyMap<String, Any>()
                        val tool = args["tool"] as? String ?: ""
                        ioExecutor.execute {
                            try {
                                val outputs = ExtraTools(this, { path, size -> decodeOrientedBitmap(path, size) },
                                    { uri -> readMetaAndCache(Uri.parse(uri))["cachedPath"] as String }).run(tool,args)
                                runOnUiThread { result.success(outputs) }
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
                        val enabled = call.argument<Boolean>("enabled") ?: true
                        CameraXBridge.autoCaptureEnabled = enabled
                        CameraXBridge.autoEnabledAt = SystemClock.elapsedRealtime()
                        result.success(true)
                    }
                    "getLiveScanState" -> {
                        val state = CameraXBridge.scanState
                        val now = SystemClock.elapsedRealtime()
                        val ready = CameraXBridge.activeImageCapture != null &&
                            CameraXBridge.activePreviewView?.previewStreamState?.value == PreviewView.StreamState.STREAMING
                        val detected = ready && state.corners.size == 4 && now - state.timestamp < 650L
                        val stable = detected && state.stabilityCount >= 6
                        val autoOk = CameraXBridge.autoCaptureEnabled && stable && now - CameraXBridge.autoEnabledAt >= 700L
                        val statusText = when {
                            !ready -> "Kamera hazırlanıyor..."
                            !detected && state.lowLight -> "Işık yetersiz. Belgeyi aydınlatın."
                            !detected -> "Belgeyi kadrajın içine yerleştirin."
                            !stable -> "Belge bulundu. Lütfen sabit tutun."
                            else -> "Belge sabitlendi."
                        }
                        result.success(mapOf(
                            "ready" to ready, "error" to CameraXBridge.lastError,
                            "detected" to detected, "stable" to stable,
                            "stabilityCount" to state.stabilityCount,
                            "lowLight" to state.lowLight,
                            "autoCaptureEnabled" to CameraXBridge.autoCaptureEnabled,
                            "shouldAutoCapture" to autoOk, "statusText" to statusText,
                            "corners" to if (detected) state.corners else emptyList<List<Double>>()
                        ))
                    }
                    "normalizeScanImage" -> {
                        val path = call.argument<String>("path") ?: ""
                        ioExecutor.execute {
                            try {
                                val bitmap = decodeOrientedBitmap(path, 3600)
                                val out = File(File(cacheDir, "scans").apply { mkdirs() }, "import_${System.nanoTime()}.jpg")
                                try {
                                    FileOutputStream(out).use { check(bitmap.compress(Bitmap.CompressFormat.JPEG, 96, it)) }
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
                                val pts = detectCornersFromPath(path, seed, partialGallery = call.argument<Boolean>("partialGallery") ?: false)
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
                                val processed = try { applyPerspectiveAndFilter(src, corners, filter, rotateDeg, contrast, brightness, perspective) } finally { src.recycle() }
                                val outDir = File(cacheDir, "scans/cropped_previews").apply { mkdirs() }
                                val outFile = File(outDir, "crop_${filter}_${System.nanoTime()}.jpg")
                                try {
                                    FileOutputStream(outFile).use { check(processed.compress(Bitmap.CompressFormat.JPEG, 96, it)) }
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
                                "appLang" to (sp.getString("appLang", "tr") ?: "tr"),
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
                            .putString("ocrLangs", langs)
                            .putBoolean("darkMode", call.argument<Boolean>("darkMode") ?: false)
                            .apply()
                        result.success(null)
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
                            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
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
                            startActivityForResult(intent, reqPickFiles)
                        } catch (e: Exception) {
                            pendingResult = null
                            result.error("PICKER_ERR", e.message ?: "Dosya seçici açılamadı.", null)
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
                        if (call.argument<Boolean>("automatic") == true) {
                            val state = CameraXBridge.scanState
                            if (!CameraXBridge.autoCaptureEnabled || state.corners.size != 4 ||
                                state.stabilityCount < 6 || SystemClock.elapsedRealtime()-state.timestamp >= 650L) {
                                result.error("SCAN_MOVED", "Belge hareket etti.", null)
                                return@setMethodCallHandler
                            }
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
                        val initialState = CameraXBridge.scanState
                        val initialAge = SystemClock.elapsedRealtime() - initialState.timestamp
                        val initialCorners = initialState.corners
                        val handler = Handler(Looper.getMainLooper())
                        var started = false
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
                                if (shutterState.corners.size != 4 || cornersDelta(initialCorners, shutterState.corners) > 0.045 ||
                                    shutterAge !in 0L..650L) {
                                    result.error("SCAN_MOVED", "Netlerken belge hareket etti.", null)
                                    return
                                }
                            }
                            // Freeze the geometry that corresponds to THIS shutter request,
                            // before the asynchronous camera callback can reset the live state.
                            val shutterQuad = shutterState.corners.map { it.toDoubleArray() }.toTypedArray()
                            val initialQuad = initialCorners.map { it.toDoubleArray() }.toTypedArray()
                            val stableAtShutter = if (cornersDelta(initialCorners, shutterState.corners) <= 0.035)
                                maxOf(initialState.stabilityCount, shutterState.stabilityCount) else shutterState.stabilityCount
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
                                            val points = try { detectCornersFromPath(outFile.absolutePath, hint, trusted) }
                                                catch (e: Exception) {
                                                    Log.w("TospikCam", "Captured edge review failed", e)
                                                    if (trusted) hint else emptyList()
                                                }
                                            val source = when {
                                                points.size != 4 -> "none"
                                                trusted && hint.isNotEmpty() && points == hint -> "live"
                                                else -> "photo"
                                            }
                                            runOnUiThread { result.success(mapOf(
                                                "path" to outFile.absolutePath,
                                                "corners" to points,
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
                            if (camera != null && cameraSession != null) {
                                val tapped = !automatic && CameraXBridge.lastTapAt > 0 && SystemClock.elapsedRealtime() - CameraXBridge.lastTapAt < 5000L
                                val x = if (tapped) CameraXBridge.tapX else if (initialCorners.size == 4) initialCorners.map { it[0] }.average().toFloat() else .5f
                                val y = if (tapped) CameraXBridge.tapY else if (initialCorners.size == 4) initialCorners.map { it[1] }.average().toFloat() else .5f
                                val point = cameraSession.meteringPointFactory.createPoint(x * cameraSession.width, y * cameraSession.height)
                                val action = FocusMeteringAction.Builder(point, FocusMeteringAction.FLAG_AF or FocusMeteringAction.FLAG_AE)
                                    .setAutoCancelDuration(5, TimeUnit.SECONDS).build()
                                if (camera.cameraInfo.isFocusMeteringSupported(action)) {
                                    val focus = camera.cameraControl.startFocusAndMetering(action)
                                    focus.addListener({
                                            // On devices that report AF support, avoid an automatic shot when focus explicitly fails.
                                        val focused = try { focus.get().isFocusSuccessful } catch (_: Exception) { false }
                                        if (automatic && !focused &&
                                            camera.cameraInfo.isFocusMeteringSupported(FocusMeteringAction.Builder(point, FocusMeteringAction.FLAG_AF).build())) {
                                            if (!started) { started = true; result.error("SCAN_FOCUS", "Netlik sağlanamadı. Belgeye dokunup manuel çekin.", null) }
                                        } else handler.postDelayed({ takeFocusedPicture() }, if (focused) 150L else 350L)
                                    }, ContextCompat.getMainExecutor(this))
                                    handler.postDelayed({
                                        if (automatic && !started) {
                                            started = true
                                            result.error("SCAN_FOCUS", "Netlik beklenenden uzun sürdü. Manuel çekimi deneyin.", null)
                                        } else takeFocusedPicture()
                                    }, 3000L)
                                } else takeFocusedPicture()
                            } else takeFocusedPicture()
                        } catch (_: Exception) { takeFocusedPicture() }
                    }
                    "exportScannedPdf" -> {
                        val rawPages = call.argument<List<*>>("pages") ?: emptyList<Any>()
                        val docName = call.argument<String>("docName") ?: "Tospik_Tarama"
                        ioExecutor.execute {
                            try {
                                val out = buildPerspectiveScannedPdf(rawPages, docName, call.argument<Boolean>("saveAsPdf") ?: true)
                                runOnUiThread { result.success(out) }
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
                                    src.copyTo(dest)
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
                        val maxSide = (call.argument<Int>("maxSide") ?: 1800).coerceIn(200, 2200)
                        ioExecutor.execute {
                            try {
                                val bytes = renderReaderPage(path, index, maxSide)
                                runOnUiThread { result.success(bytes) }
                            } catch (e: Exception) {
                                runOnUiThread { result.error("PDF_READER", e.message, null) }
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
                    "signPdf" -> {
                        val cachedPath = call.argument<String>("cachedPath") ?: ""
                        val signaturePath = call.argument<String>("signaturePath") ?: ""
                        ioExecutor.execute {
                            try {
                                val out = signPdfWithImage(cachedPath, signaturePath)
                                runOnUiThread { result.success(out) }
                            } catch (e: Exception) {
                                runOnUiThread { result.error("SIGN_ERR", e.message, null) }
                            }
                        }
                    }
                    "ocrPdfExtract" -> {
                        val cachedPath = call.argument<String>("cachedPath") ?: ""
                        val sourceName = call.argument<String>("sourceName") ?: "belge.pdf"
                        ioExecutor.execute {
                            try {
                                val out = runOcrPdfExtract(cachedPath, sourceName)
                                runOnUiThread { result.success(out) }
                            } catch (e: Exception) {
                                runOnUiThread { result.error("OCR_ERR", e.message, null) }
                            }
                        }
                    }
                    "createPdfFromContent" -> {
                        val title = call.argument<String>("title") ?: "Tospik Belge"
                        val body = call.argument<String>("body") ?: ""
                        val uris = call.argument<List<String>>("uris") ?: emptyList()
                        ioExecutor.execute {
                            try {
                                val out = buildPdfFromContent(title, body, uris)
                                runOnUiThread { result.success(out) }
                            } catch (e: Exception) {
                                runOnUiThread { result.error("CREATE_PDF_ERR", e.message, null) }
                            }
                        }
                    }
                    "compressPdf" -> {
                        val cachedPath = call.argument<String>("cachedPath") ?: ""
                        val level = call.argument<String>("level") ?: "medium"
                        ioExecutor.execute {
                            try {
                                val out = compressPdfFile(cachedPath, level)
                                runOnUiThread { result.success(out) }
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
                        ioExecutor.execute {
                            try {
                                val out = buildPdfFromImages(uris)
                                runOnUiThread { result.success(out) }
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
                        ioExecutor.execute {
                            try {
                                val out = renderPdfToJpgs(cachedPath)
                                runOnUiThread { result.success(out) }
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
                        ioExecutor.execute {
                            try {
                                val out = mergePdfUris(uris)
                                runOnUiThread { result.success(out) }
                            } catch (e: Exception) {
                                runOnUiThread { result.error("MERGE_ERR", e.message, null) }
                            }
                        }
                    }
                    "splitPdf" -> {
                        val cachedPath = call.argument<String>("cachedPath") ?: ""
                        val range = call.argument<String>("range") ?: "1"
                        ioExecutor.execute {
                            try {
                                val out = splitPdfPages(cachedPath, range)
                                runOnUiThread { result.success(out) }
                            } catch (e: Exception) {
                                runOnUiThread { result.error("SPLIT_ERR", e.message, null) }
                            }
                        }
                    }
                    "addPageNumbers" -> {
                        val cachedPath = call.argument<String>("cachedPath") ?: ""
                        val position = call.argument<String>("position") ?: "bottom_center"
                        ioExecutor.execute {
                            try {
                                val out = addPageNumbersToPdf(cachedPath, position)
                                runOnUiThread { result.success(out) }
                            } catch (e: Exception) {
                                runOnUiThread { result.error("PAGENO_ERR", e.message, null) }
                            }
                        }
                    }
                    "addWatermark" -> {
                        val cachedPath = call.argument<String>("cachedPath") ?: ""
                        val text = call.argument<String>("text") ?: "TOSPİK"
                        ioExecutor.execute {
                            try {
                                val out = addWatermarkToPdf(cachedPath, text)
                                runOnUiThread { result.success(out) }
                            } catch (e: Exception) {
                                runOnUiThread { result.error("WM_ERR", e.message, null) }
                            }
                        }
                    }
                    "rotatePdf" -> {
                        val cachedPath = call.argument<String>("cachedPath") ?: ""
                        val degrees = call.argument<Int>("degrees") ?: 90
                        ioExecutor.execute {
                            try {
                                val out = rotatePdfPages(cachedPath, degrees)
                                runOnUiThread { result.success(out) }
                            } catch (e: Exception) {
                                runOnUiThread { result.error("ROTATE_ERR", e.message, null) }
                            }
                        }
                    }
                    "exportPdfToTxt" -> {
                        val cachedPath = call.argument<String>("cachedPath") ?: ""
                        val sourceName = call.argument<String>("sourceName") ?: "belge.pdf"
                        ioExecutor.execute {
                            try {
                                val out = exportPdfTextToTxt(cachedPath, sourceName)
                                runOnUiThread { result.success(out) }
                            } catch (e: Exception) {
                                runOnUiThread { result.error("TXT_ERR", e.message, null) }
                            }
                        }
                    }
                    "compressImages" -> {
                        val uris = call.argument<List<String>>("uris") ?: emptyList()
                        val quality = (call.argument<Int>("quality") ?: 75).coerceIn(20, 95)
                        ioExecutor.execute {
                            try {
                                val out = compressImageUris(uris, quality)
                                runOnUiThread { result.success(out) }
                            } catch (e: Exception) {
                                runOnUiThread { result.error("COMPRESS_ERR", e.message, null) }
                            }
                        }
                    }
                    "pdfToDocx" -> {
                        val cachedPath = call.argument<String>("cachedPath") ?: ""
                        val sourceName = call.argument<String>("sourceName") ?: "belge.pdf"
                        val mode = call.argument<String>("mode") ?: "page_layout"
                        ioExecutor.execute {
                            try {
                                val out = extractPdfTextToDocx(cachedPath, sourceName, mode)
                                runOnUiThread { result.success(out) }
                            } catch (e: Exception) {
                                runOnUiThread { result.error("DOCX_ERR", e.message ?: e.javaClass.simpleName, null) }
                            }
                        }
                    }
                    "docxToPdf" -> {
                        val cachedPath = call.argument<String>("cachedPath") ?: ""
                        val sourceName = call.argument<String>("sourceName") ?: "belge.docx"
                        ioExecutor.execute {
                            try {
                                val out = convertDocxToPdf(cachedPath, sourceName)
                                runOnUiThread { result.success(out) }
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

    private fun decodeOrientedBitmap(path: String, maxSide: Int): Bitmap {
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeFile(path, bounds)
        require(bounds.outWidth > 0 && bounds.outHeight > 0) { "Görsel okunamadı." }
        var sample = 1
        while (maxOf(bounds.outWidth,bounds.outHeight)/sample > maxSide*1.35) sample *= 2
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
            FileOutputStream(temp).use { check(bmp.compress(Bitmap.CompressFormat.JPEG, 96, it)) }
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
        val neutral: FloatArray, val useNeutral: Boolean
    )

    private fun detectionImage(bitmap: Bitmap): DetectionImage {
        val w = bitmap.width; val h = bitmap.height
        val pixels = IntArray(w*h)
        bitmap.getPixels(pixels, 0, w, 0, 0, w, h)
        val luma = FloatArray(pixels.size)
        val neutral = FloatArray(pixels.size)
        var colorSum = 0.0
        for (i in pixels.indices) {
            val c = pixels[i]
            val r = Color.red(c); val g = Color.green(c); val b = Color.blue(c)
            val v = 0.299f*r + 0.587f*g + 0.114f*b
            val spread = maxOf(r,g,b)-minOf(r,g,b)
            luma[i] = v
            neutral[i] = (v-0.8f*spread).coerceIn(0f,255f)
            colorSum += spread
        }
        return DetectionImage(w,h,luma,neutral,colorSum/pixels.size > 12.0)
    }

    private fun detectImageQuad(image: DetectionImage, seed: Array<DoubleArray>): Array<DoubleArray> {
        val candidates = mutableListOf<Array<DoubleArray>>()
        if (image.useNeutral) candidates.add(DocumentDetector.detect(image.neutral,image.width,image.height))
        // In seed-free gallery scans preserve neutral-first selection.
        if (seed.isEmpty() && candidates.any { CaptureGeometry.valid(it) }) return candidates.first()
        candidates.add(DocumentDetector.detect(image.luma,image.width,image.height))
        val valid = candidates.filter { CaptureGeometry.valid(it) }
        return if (seed.isEmpty()) valid.firstOrNull() ?: emptyArray()
            else valid.minByOrNull { CaptureGeometry.maxDelta(seed,it) } ?: emptyArray()
    }

    private fun detectCornersFromPath(path: String, seed: List<List<Double>> = emptyList(), allowFallback: Boolean = true, partialGallery: Boolean = false): List<List<Double>> {
        val seedArray = seed.map { it.toDoubleArray() }.toTypedArray().let {
            if (CaptureGeometry.valid(it)) it else emptyArray()
        }
        val bitmap = decodeOrientedBitmap(path, 480)
        try {
            val image = detectionImage(bitmap)
            // A stable, viewport-matched camera outline narrows the search to
            // the actual document edges. It tolerates a weak/folded side.
            if (seedArray.isNotEmpty()) {
                val refined = CaptureGeometry.refine(image.luma, if (image.useNeutral) image.neutral else null,
                    image.width,image.height,seedArray)
                if (CaptureGeometry.valid(refined))
                    return refined.map { it.toList() }
            }
            // Saved RGB is different from the live YUV stream. Retry both at
            // its original live analysis scale and at the higher still scale.
            val large = detectImageQuad(image,seedArray)
            var small: Array<DoubleArray> = emptyArray()
            if (!CaptureGeometry.valid(large) || (seedArray.isNotEmpty() && CaptureGeometry.maxDelta(seedArray,large) > .085)) {
                val scale = minOf(1f, 320f/maxOf(bitmap.width,bitmap.height))
                if (scale < 1f) {
                    val scaled = Bitmap.createScaledBitmap(bitmap,(bitmap.width*scale).toInt().coerceAtLeast(1),
                        (bitmap.height*scale).toInt().coerceAtLeast(1),true)
                    try { small = detectImageQuad(detectionImage(scaled),seedArray) }
                    finally { if (scaled !== bitmap) scaled.recycle() }
                }
            }
            val candidates = listOf(large,small).filter { CaptureGeometry.valid(it) }
            val photo = if (seedArray.isNotEmpty()) candidates.minByOrNull { CaptureGeometry.maxDelta(seedArray,it) } ?: emptyArray()
                else candidates.firstOrNull() ?: emptyArray()
            if (partialGallery && seedArray.isEmpty() && !CaptureGeometry.valid(photo)) {
                val partial = DocumentDetector.partialPage(image.neutral,image.width,image.height)
                if (CaptureGeometry.valid(partial)) return partial.map { it.toList() }
            }
            return CaptureGeometry.choose(seedArray,emptyArray(),photo,allowFallback).map { it.toList() }
        } finally { bitmap.recycle() }
    }

    private fun clearTospikCache(): Int {
        var deleted = 0
        val targets = mutableListOf(
            File(cacheDir, "saf_imports"),
            File(cacheDir, "exports"),
            File(cacheDir, "exports_docx"),
            File(cacheDir, "merge_tmp"),
            File(cacheDir, "signatures"),
            File(cacheDir, "scans")
        )
        cacheDir.listFiles()?.filter { it.name.startsWith("exports_jpg_") }?.let { targets.addAll(it) }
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
        perspective: Boolean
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
        if (filter in setOf("paper", "paper_gray", "document", "bw", "mono")) {
            canvas.drawBitmap(rotated, 0f, 0f, paint)
            if (rotated !== src) rotated.recycle()
            try {
                enhancePaper(out, filter != "paper", contrast, brightness)
                if (filter == "bw" || filter == "mono") {
                    val row = IntArray(out.width)
                    for (y in 0 until out.height) {
                        out.getPixels(row, 0, out.width, 0, y, out.width, 1)
                        for (x in row.indices) {
                            val v = row[x] and 255
                            val t = if (filter == "bw") (if (v < 165) 0 else 255) else ((v - 100) * 2).coerceIn(0,255)
                            row[x] = Color.rgb(t,t,t)
                        }
                        out.setPixels(row, 0, out.width, 0, y, out.width, 1)
                    }
                }
                sharpenDocument(out)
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
        val scale = minOf(1.0, 320.0/maxOf(w,h))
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
    private fun sharpenDocument(bitmap: Bitmap) {
        val w = bitmap.width; val h = bitmap.height
        if (w < 3 || h < 3) return
        var prev = IntArray(w); var mid = IntArray(w); var next = IntArray(w)
        val out = IntArray(w)
        bitmap.getPixels(prev, 0, w, 0, 0, w, 1)
        bitmap.getPixels(mid, 0, w, 0, 1, w, 1)
        for (y in 1 until h-1) {
            bitmap.getPixels(next, 0, w, 0, y+1, w, 1)
            DocumentEnhancement.sharpenRow(prev, mid, next, out)
            bitmap.setPixels(out, 0, w, 0, y, w, 1)
            val reuse = prev; prev = mid; mid = next; next = reuse
        }
    }

    private fun buildPerspectiveScannedPdf(pages: List<*>, docName: String, saveAsPdf: Boolean = true): Map<String, Any> {
        require(pages.isNotEmpty()) { "Taranacak sayfa yok." }
        com.tom_roush.pdfbox.android.PDFBoxResourceLoader.init(applicationContext)
        val doc = com.tom_roush.pdfbox.pdmodel.PDDocument(com.tom_roush.pdfbox.io.MemoryUsageSetting.setupTempFileOnly().setTempDir(cacheDir))
        val previewDir = File(cacheDir, "scans/previews_${System.nanoTime()}").apply { mkdirs() }
        val previewPaths = mutableListOf<String>()

        try {
        pages.forEachIndexed { idx, rawPage ->
            val p = rawPage as? Map<*, *> ?: error("Geçersiz sayfa.")
            val path = p["path"] as? String ?: error("Sayfa dosyası yok.")
            val src = decodeOrientedBitmap(path, 3600)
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
            val processed = try { applyPerspectiveAndFilter(src, corners, filter, rotateDeg, contrast, brightness, perspective) } finally { src.recycle() }

            try {
                val imageName = docName.filter { it.isLetterOrDigit() || it in setOf('_', '-', ' ') }.trim().ifBlank { "Belge" }
                val previewFile = File(previewDir, "${imageName}_${idx + 1}.jpg")
                FileOutputStream(previewFile).use { check(processed.compress(Bitmap.CompressFormat.JPEG, 97, it)) }
                previewPaths.add(previewFile.absolutePath)

                if (saveAsPdf) {
                // A standard-sized page with original high-resolution JPEG embedded once.
                val scale = 842f / maxOf(processed.width, processed.height).coerceAtLeast(1)
                val pw = (processed.width * scale).coerceAtLeast(1f)
                val ph = (processed.height * scale).coerceAtLeast(1f)
                val page = com.tom_roush.pdfbox.pdmodel.PDPage(com.tom_roush.pdfbox.pdmodel.common.PDRectangle(pw, ph))
                doc.addPage(page)
                val image = FileInputStream(previewFile).use {
                    com.tom_roush.pdfbox.pdmodel.graphics.image.JPEGFactory.createFromStream(doc, it)
                }
                com.tom_roush.pdfbox.pdmodel.PDPageContentStream(doc, page).use { it.drawImage(image, 0f, 0f, pw, ph) }
                }
            } finally { processed.recycle() }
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
        } catch (e: Exception) { previewDir.deleteRecursively(); throw e } finally { doc.close() }
    }

    private fun compressPdfFile(cachedPath: String, level: String): Map<String, Any> {
        val src = File(cachedPath)
        require(src.exists()) { "Dosya bulunamadi: $cachedPath" }
        val origBytes = src.length()
        val (scale, quality) = when (level) {
            "high" -> 1.0f to 45
            "low" -> 1.5f to 80
            else -> 1.2f to 62
        }
        val outDoc = PdfDocument()
        ParcelFileDescriptor.open(src, ParcelFileDescriptor.MODE_READ_ONLY).use { pfd ->
            PdfRenderer(pfd).use { renderer ->
                for (i in 0 until renderer.pageCount) {
                    renderer.openPage(i).use { page ->
                        val w = (page.width * scale).toInt().coerceIn(300, 1600)
                        val h = (page.height * scale).toInt().coerceIn(300, 2260)
                        val rawBmp = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888).apply { eraseColor(Color.WHITE) }
                        page.render(rawBmp, null, Matrix().apply {
                            setScale(w.toFloat() / page.width.coerceAtLeast(1), h.toFloat() / page.height.coerceAtLeast(1))
                        }, PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY)
                        val baos = ByteArrayOutputStream()
                        rawBmp.compress(Bitmap.CompressFormat.JPEG, quality, baos)
                        rawBmp.recycle()
                        val jpgBytes = baos.toByteArray()
                        val decBmp = BitmapFactory.decodeByteArray(jpgBytes, 0, jpgBytes.size)
                        val outPage = outDoc.startPage(PdfDocument.PageInfo.Builder(page.width, page.height, i + 1).create())
                        outPage.canvas.drawBitmap(decBmp, Matrix().apply {
                            setScale(page.width.toFloat() / decBmp.width.coerceAtLeast(1), page.height.toFloat() / decBmp.height.coerceAtLeast(1))
                        }, null)
                        decBmp.recycle()
                        outDoc.finishPage(outPage)
                    }
                }
            }
        }
        val outFile = File(File(cacheDir, "exports").apply { mkdirs() }, "tospik_compressed_${System.currentTimeMillis()}.pdf")
        FileOutputStream(outFile).use { outDoc.writeTo(it) }
        outDoc.close()
        return mapOf("path" to outFile.absolutePath, "origBytes" to origBytes, "newBytes" to outFile.length())
    }

    private fun signPdfWithImage(cachedPath: String, signaturePath: String): String {
        val src = File(cachedPath)
        val sigFile = File(signaturePath)
        require(src.exists()) { "Dosya bulunamadi: $cachedPath" }
        require(sigFile.exists()) { "Imza bulunamadi: $signaturePath" }
        val sigBmp = BitmapFactory.decodeFile(sigFile.absolutePath) ?: throw IllegalStateException("Imza okunamadi")
        val outDoc = PdfDocument()
        ParcelFileDescriptor.open(src, ParcelFileDescriptor.MODE_READ_ONLY).use { pfd ->
            PdfRenderer(pfd).use { renderer ->
                val total = renderer.pageCount
                for (i in 0 until total) {
                    renderer.openPage(i).use { page ->
                        val width = (page.width * 2).coerceAtMost(2480)
                        val height = (page.height * 2).coerceAtMost(3508)
                        val bmp = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888).apply { eraseColor(Color.WHITE) }
                        page.render(bmp, null, Matrix().apply {
                            setScale(width.toFloat() / page.width.coerceAtLeast(1), height.toFloat() / page.height.coerceAtLeast(1))
                        }, PdfRenderer.Page.RENDER_MODE_FOR_PRINT)
                        val outPage = outDoc.startPage(PdfDocument.PageInfo.Builder(page.width, page.height, i + 1).create())
                        outPage.canvas.drawBitmap(bmp, Matrix().apply {
                            setScale(page.width.toFloat() / width.coerceAtLeast(1), page.height.toFloat() / height.coerceAtLeast(1))
                        }, null)
                        bmp.recycle()
                        if (i == total - 1) {
                            val sigW = (page.width * 0.28f).coerceIn(80f, 220f)
                            val sigH = sigW * (sigBmp.height.toFloat() / sigBmp.width.coerceAtLeast(1))
                            val left = page.width - sigW - 24f
                            val top = page.height - sigH - 36f
                            outPage.canvas.drawBitmap(sigBmp, null, Rect(left.toInt(), top.toInt(), (left + sigW).toInt(), (top + sigH).toInt()), null)
                        }
                        outDoc.finishPage(outPage)
                    }
                }
            }
        }
        sigBmp.recycle()
        val outFile = File(File(cacheDir, "exports").apply { mkdirs() }, "tospik_signed_${System.currentTimeMillis()}.pdf")
        FileOutputStream(outFile).use { outDoc.writeTo(it) }
        outDoc.close()
        return outFile.absolutePath
    }

    private fun runOcrPdfExtract(cachedPath: String, sourceName: String): Map<String, Any> {
        val src = File(cachedPath)
        require(src.exists()) { "Dosya bulunamadi: $cachedPath" }
        val recognizer = TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)
        val sb = StringBuilder()
        try {
            ParcelFileDescriptor.open(src, ParcelFileDescriptor.MODE_READ_ONLY).use { pfd ->
                PdfRenderer(pfd).use { renderer ->
                    require(renderer.pageCount <= 200) { "Bu araç en çok 200 sayfa destekler." }
                    val maxPages = renderer.pageCount
                    for (i in 0 until maxPages) {
                        renderer.openPage(i).use { page ->
                            val bmp = Bitmap.createBitmap(
                                (page.width * 2).coerceIn(1, 1800),
                                (page.height * 2).coerceIn(1, 2546),
                                Bitmap.Config.ARGB_8888
                            ).apply { eraseColor(Color.WHITE) }
                            page.render(bmp, null, null, PdfRenderer.Page.RENDER_MODE_FOR_PRINT)
                            val visionText = Tasks.await(recognizer.process(InputImage.fromBitmap(bmp, 0)))
                            bmp.recycle()
                            sb.append("--- Sayfa ${i + 1} ---\n").append(visionText?.text?.trim().orEmpty()).append("\n\n")
                        }
                    }
                }
            }
        } finally {
            try { recognizer.close() } catch (_: Throwable) {}
        }
        val fullText = sb.toString().trim()
        val base = sourceName.substringBeforeLast('.').ifBlank { "belge" }
        val outFile = File(File(cacheDir, "exports").apply { mkdirs() }, "${base}_ocr_${System.currentTimeMillis()}.txt")
        outFile.writeText(fullText, Charsets.UTF_8)
        return mapOf("txtPath" to outFile.absolutePath, "text" to fullText)
    }

    private fun buildPdfFromContent(title: String, body: String, uris: List<String>): String {
        val doc = PdfDocument()
        var pageNum = 1
        val textPaint = android.text.TextPaint(Paint.ANTI_ALIAS_FLAG).apply { color = Color.DKGRAY; textSize = 22f }
        try {
            if (body.isNotBlank() || uris.isEmpty()) {
                val text = (if(title.isNotBlank()) title + "\n\n" else "") + body
                val layout = android.text.StaticLayout.Builder.obtain(text, 0, text.length, textPaint, 1080)
                    .setIncludePad(false).build()
                val height = 1594
                var start = 0
                do {
                    val end = if(layout.lineCount == 0) 0 else {
                        var e = start + 1
                        while (e < layout.lineCount && layout.getLineBottom(e) - layout.getLineTop(start) <= height) e++
                        e
                    }
                    val page = doc.startPage(PdfDocument.PageInfo.Builder(1240, 1754, pageNum++).create())
                    try {
                        page.canvas.drawColor(Color.WHITE)
                        val top = if (layout.lineCount > 0) layout.getLineTop(start) else 0
                        val bottom = if (end > 0) layout.getLineBottom(end-1) - top else 1
                        page.canvas.save()
                        page.canvas.clipRect(80f, 80f, 1160f, (80+bottom).toFloat())
                        page.canvas.translate(80f, 80f-top)
                        layout.draw(page.canvas)
                        page.canvas.restore()
                    } finally { doc.finishPage(page) }
                    start = end
                } while (start < layout.lineCount)
            }
            for (raw in uris) {
                val path = readMetaAndCache(Uri.parse(raw))["cachedPath"] as String
                val bmp = decodeOrientedBitmap(path, 3600)
                try {
                    val scale=842f/maxOf(bmp.width,bmp.height).coerceAtLeast(1)
                    val w=(bmp.width*scale).toInt().coerceAtLeast(1)
                    val h=(bmp.height*scale).toInt().coerceAtLeast(1)
                    val page = doc.startPage(PdfDocument.PageInfo.Builder(w,h,pageNum++).create())
                    page.canvas.drawBitmap(bmp,null,android.graphics.RectF(0f,0f,w.toFloat(),h.toFloat()),Paint(Paint.FILTER_BITMAP_FLAG))
                    doc.finishPage(page)
                } finally { bmp.recycle() }
            }
            val outFile = File(File(cacheDir, "exports").apply { mkdirs() }, "tospik_created_${System.nanoTime()}.pdf")
            FileOutputStream(outFile).use { doc.writeTo(it) }
            return outFile.absolutePath
        } finally { doc.close() }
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
                        return ByteArrayOutputStream().use { out ->
                            check(bitmap.compress(Bitmap.CompressFormat.PNG, 100, out))
                            out.toByteArray()
                        }
                    } finally { bitmap.recycle() }
                }
            }
        }
    }

    private fun searchReaderPdf(path: String, query: String): List<Int> {
        require(query.isNotBlank()) { "Aranacak sözcüğü yazın." }
        com.tom_roush.pdfbox.android.PDFBoxResourceLoader.init(applicationContext)
        val matches = mutableListOf<Int>()
        com.tom_roush.pdfbox.pdmodel.PDDocument.load(File(path),
            com.tom_roush.pdfbox.io.MemoryUsageSetting.setupTempFileOnly().setTempDir(cacheDir)).use { doc ->
            val stripper = com.tom_roush.pdfbox.text.PDFTextStripper()
            for (page in 1..doc.numberOfPages) {
                stripper.startPage = page
                stripper.endPage = page
                if (stripper.getText(doc).contains(query.trim(), ignoreCase = true)) matches.add(page - 1)
            }
        }
        return matches
    }

    private fun parsePageRange(range: String, maxPages: Int): List<Int> {
        val out = LinkedHashSet<Int>()
        range.split(",").forEach { part ->
            val token = part.trim()
            if (token.isEmpty()) return@forEach
            if (token.contains("-")) {
                val bounds = token.split("-")
                val start = bounds.getOrNull(0)?.trim()?.toIntOrNull() ?: return@forEach
                val end = bounds.getOrNull(1)?.trim()?.toIntOrNull() ?: start
                for (p in minOf(start, end).coerceAtLeast(1)..maxOf(start, end).coerceAtMost(maxPages)) out.add(p - 1)
            } else {
                val p = token.toIntOrNull() ?: return@forEach
                if (p in 1..maxPages) out.add(p - 1)
            }
        }
        if (out.isEmpty() && maxPages > 0) out.add(0)
        return out.toList()
    }

    private fun splitPdfPages(cachedPath: String, range: String): String {
        val src = File(cachedPath)
        require(src.exists()) { "Dosya bulunamadi: $cachedPath" }
        val outDoc = PdfDocument()
        var pageNum = 0
        ParcelFileDescriptor.open(src, ParcelFileDescriptor.MODE_READ_ONLY).use { pfd ->
            PdfRenderer(pfd).use { renderer ->
                for (idx in parsePageRange(range, renderer.pageCount)) {
                    renderer.openPage(idx).use { page ->
                        val width = (page.width * 2).coerceAtMost(2480)
                        val height = (page.height * 2).coerceAtMost(3508)
                        val bmp = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888).apply { eraseColor(Color.WHITE) }
                        page.render(bmp, null, Matrix().apply {
                            setScale(width.toFloat() / page.width.coerceAtLeast(1), height.toFloat() / page.height.coerceAtLeast(1))
                        }, PdfRenderer.Page.RENDER_MODE_FOR_PRINT)
                        pageNum += 1
                        val outPage = outDoc.startPage(PdfDocument.PageInfo.Builder(page.width, page.height, pageNum).create())
                        outPage.canvas.drawBitmap(bmp, Matrix().apply {
                            setScale(page.width.toFloat() / width.coerceAtLeast(1), page.height.toFloat() / height.coerceAtLeast(1))
                        }, null)
                        bmp.recycle()
                        outDoc.finishPage(outPage)
                    }
                }
            }
        }
        val outFile = File(File(cacheDir, "exports").apply { mkdirs() }, "tospik_split_${System.currentTimeMillis()}.pdf")
        FileOutputStream(outFile).use { outDoc.writeTo(it) }
        outDoc.close()
        return outFile.absolutePath
    }

    private fun addPageNumbersToPdf(cachedPath: String, position: String): String {
        val src = File(cachedPath)
        require(src.exists()) { "Dosya bulunamadi: $cachedPath" }
        val outDoc = PdfDocument()
        val textPaint = Paint().apply {
            color = Color.DKGRAY
            isAntiAlias = true
            textAlign = if (position == "bottom_right") Paint.Align.RIGHT else Paint.Align.CENTER
        }
        ParcelFileDescriptor.open(src, ParcelFileDescriptor.MODE_READ_ONLY).use { pfd ->
            PdfRenderer(pfd).use { renderer ->
                val total = renderer.pageCount
                for (i in 0 until total) {
                    renderer.openPage(i).use { page ->
                        val width = (page.width * 2).coerceAtMost(2480)
                        val height = (page.height * 2).coerceAtMost(3508)
                        val bmp = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888).apply { eraseColor(Color.WHITE) }
                        page.render(bmp, null, Matrix().apply {
                            setScale(width.toFloat() / page.width.coerceAtLeast(1), height.toFloat() / page.height.coerceAtLeast(1))
                        }, PdfRenderer.Page.RENDER_MODE_FOR_PRINT)
                        val outPage = outDoc.startPage(PdfDocument.PageInfo.Builder(page.width, page.height, i + 1).create())
                        outPage.canvas.drawBitmap(bmp, Matrix().apply {
                            setScale(page.width.toFloat() / width.coerceAtLeast(1), page.height.toFloat() / height.coerceAtLeast(1))
                        }, null)
                        bmp.recycle()
                        textPaint.textSize = (page.height * 0.022f).coerceIn(10f, 18f)
                        val x = if (position == "bottom_right") page.width - 28f else page.width / 2f
                        val y = if (position == "top_center") 28f else page.height - 20f
                        outPage.canvas.drawText("${i + 1} / $total", x, y, textPaint)
                        outDoc.finishPage(outPage)
                    }
                }
            }
        }
        val outFile = File(File(cacheDir, "exports").apply { mkdirs() }, "tospik_numbered_${System.currentTimeMillis()}.pdf")
        FileOutputStream(outFile).use { outDoc.writeTo(it) }
        outDoc.close()
        return outFile.absolutePath
    }

    private fun addWatermarkToPdf(cachedPath: String, text: String): String {
        val src = File(cachedPath)
        require(src.exists()) { "Dosya bulunamadi: $cachedPath" }
        val outDoc = PdfDocument()
        val wmPaint = Paint().apply {
            color = Color.argb(60, 229, 57, 53)
            isAntiAlias = true
            isFakeBoldText = true
            textAlign = Paint.Align.CENTER
        }
        val safeText = text.ifBlank { "TOSPİK" }
        ParcelFileDescriptor.open(src, ParcelFileDescriptor.MODE_READ_ONLY).use { pfd ->
            PdfRenderer(pfd).use { renderer ->
                for (i in 0 until renderer.pageCount) {
                    renderer.openPage(i).use { page ->
                        val width = (page.width * 2).coerceAtMost(2480)
                        val height = (page.height * 2).coerceAtMost(3508)
                        val bmp = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888).apply { eraseColor(Color.WHITE) }
                        page.render(bmp, null, Matrix().apply {
                            setScale(width.toFloat() / page.width.coerceAtLeast(1), height.toFloat() / page.height.coerceAtLeast(1))
                        }, PdfRenderer.Page.RENDER_MODE_FOR_PRINT)
                        val outPage = outDoc.startPage(PdfDocument.PageInfo.Builder(page.width, page.height, i + 1).create())
                        outPage.canvas.drawBitmap(bmp, Matrix().apply {
                            setScale(page.width.toFloat() / width.coerceAtLeast(1), page.height.toFloat() / height.coerceAtLeast(1))
                        }, null)
                        bmp.recycle()
                        wmPaint.textSize = (minOf(page.width, page.height) * 0.11f).coerceIn(28f, 96f)
                        outPage.canvas.save()
                        outPage.canvas.translate(page.width / 2f, page.height / 2f)
                        outPage.canvas.rotate(-35f)
                        outPage.canvas.drawText(safeText, 0f, 0f, wmPaint)
                        outPage.canvas.restore()
                        outDoc.finishPage(outPage)
                    }
                }
            }
        }
        val outFile = File(File(cacheDir, "exports").apply { mkdirs() }, "tospik_watermark_${System.currentTimeMillis()}.pdf")
        FileOutputStream(outFile).use { outDoc.writeTo(it) }
        outDoc.close()
        return outFile.absolutePath
    }

    private fun rotatePdfPages(cachedPath: String, degrees: Int): String {
        val src = File(cachedPath)
        require(src.exists()) { "Dosya bulunamadi: $cachedPath" }
        val normDeg = ((degrees % 360) + 360) % 360
        val outDoc = PdfDocument()
        var pageNum = 0
        ParcelFileDescriptor.open(src, ParcelFileDescriptor.MODE_READ_ONLY).use { pfd ->
            PdfRenderer(pfd).use { renderer ->
                for (i in 0 until renderer.pageCount) {
                    renderer.openPage(i).use { page ->
                        val bmp = Bitmap.createBitmap(
                            (page.width * 2).coerceAtMost(2480),
                            (page.height * 2).coerceAtMost(3508),
                            Bitmap.Config.ARGB_8888
                        ).apply { eraseColor(Color.WHITE) }
                        page.render(bmp, null, null, PdfRenderer.Page.RENDER_MODE_FOR_PRINT)
                        val rotated = if (normDeg != 0) {
                            Bitmap.createBitmap(bmp, 0, 0, bmp.width, bmp.height, Matrix().apply { postRotate(normDeg.toFloat()) }, true)
                        } else bmp
                        if (rotated !== bmp) bmp.recycle()
                        pageNum += 1
                        val outPage = outDoc.startPage(PdfDocument.PageInfo.Builder(rotated.width, rotated.height, pageNum).create())
                        outPage.canvas.drawBitmap(rotated, 0f, 0f, null)
                        outDoc.finishPage(outPage)
                        rotated.recycle()
                    }
                }
            }
        }
        val outFile = File(File(cacheDir, "exports").apply { mkdirs() }, "tospik_rot_${normDeg}_${System.currentTimeMillis()}.pdf")
        FileOutputStream(outFile).use { outDoc.writeTo(it) }
        outDoc.close()
        return outFile.absolutePath
    }

    private fun exportPdfTextToTxt(cachedPath: String, sourceName: String): String {
        val out = runOcrPdfExtract(cachedPath, sourceName)
        return out["txtPath"] as String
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
        }
        return outPaths
    }

    private data class OcrLineBox(val text: String, val left: Int, val top: Int)

    private fun extractPdfTextToDocx(cachedPath: String, sourceName: String, mode: String = "page_layout"): String {
        val src = File(cachedPath)
        require(src.isFile) { "Dosya bulunamadı: $cachedPath" }
        val isEditableOnly = mode == "editable"
        val recognizer = if (isEditableOnly) TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS) else null
        val outFile = File(File(cacheDir, "exports_docx").apply { mkdirs() }, "tospik_${System.nanoTime()}.docx")
        try {
            ParcelFileDescriptor.open(src, ParcelFileDescriptor.MODE_READ_ONLY).use { pfd ->
                PdfRenderer(pfd).use { renderer ->
                    // Open and package every page in order, recycling each bitmap immediately.
                    OfficeDocuments.writePdfDocx(outFile, renderer.pageCount, isEditableOnly) { i, sink ->
                        renderer.openPage(i).use { page ->
                            val width = (page.width * 2).coerceIn(1, 1800)
                            val height = (page.height * 2).coerceIn(1, 2546)
                            val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
                            try {
                                bitmap.eraseColor(Color.WHITE)
                                page.render(bitmap, null, Matrix().apply {
                                    setScale(width.toFloat() / page.width.coerceAtLeast(1), height.toFloat() / page.height.coerceAtLeast(1))
                                }, PdfRenderer.Page.RENDER_MODE_FOR_PRINT)
                                if (recognizer == null) {
                                    sink.image(page.width, page.height) { stream ->
                                        check(bitmap.compress(Bitmap.CompressFormat.JPEG, 82, stream)) { "Sayfa ${i + 1} yazılamadı." }
                                    }
                                } else {
                                    val visionText = Tasks.await(recognizer.process(InputImage.fromBitmap(bitmap, 0)))
                                    val lineBoxes = mutableListOf<OcrLineBox>()
                                    for (b in visionText?.textBlocks.orEmpty()) for (ln in b.lines) {
                                        val t = ln.text.trim()
                                        if (t.isNotEmpty()) lineBoxes.add(OcrLineBox(t, ln.boundingBox?.left ?: 0, ln.boundingBox?.top ?: Int.MAX_VALUE))
                                    }
                                    val rows = mutableListOf<MutableList<OcrLineBox>>()
                                    for (item in lineBoxes.sortedWith(compareBy<OcrLineBox> { it.top }.thenBy { it.left })) {
                                        val row = rows.lastOrNull { kotlin.math.abs(item.top.toLong() - it.first().top.toLong()) <= 28 }
                                        if (row != null) row.add(item) else rows.add(mutableListOf(item))
                                    }
                                    sink.text(rows.map { row -> row.sortedBy { it.left }.joinToString(" ") { it.text } })
                                }
                            } finally {
                                bitmap.recycle()
                            }
                        }
                    }
                }
            }
            return outFile.absolutePath
        } finally {
            try { recognizer?.close() } catch (_: Throwable) {}
        }
    }

    private fun convertDocxToPdf(cachedPath: String, sourceName: String): String {
        val lines = mutableListOf<String>()
        ZipInputStream(FileInputStream(File(cachedPath))).use { zis ->
            var entry = zis.nextEntry
            while (entry != null) {
                if (entry.name == "word/document.xml") {
                    val xml = zis.bufferedReader(Charsets.UTF_8).readText()
                    Regex("<w:t[^>]*>(.*?)</w:t>").findAll(xml).forEach { m ->
                        val t = m.groupValues[1].replace("&amp;", "&").replace("&lt;", "<").replace("&gt;", ">").trim()
                        if (t.isNotEmpty()) lines.add(t)
                    }
                }
                entry = zis.nextEntry
            }
        }
        if (lines.isEmpty()) lines.add("Bos DOCX: $sourceName")
        val doc = PdfDocument()
        val paint = Paint().apply { color = Color.BLACK; textSize = 32f; isAntiAlias = true }
        var pageNum = 1
        var y = 100f
        var page = doc.startPage(PdfDocument.PageInfo.Builder(1240, 1754, pageNum).create())
        page.canvas.drawColor(Color.WHITE)
        for (line in lines) {
            if (y > 1650f) {
                doc.finishPage(page)
                pageNum += 1
                page = doc.startPage(PdfDocument.PageInfo.Builder(1240, 1754, pageNum).create())
                page.canvas.drawColor(Color.WHITE)
                y = 100f
            }
            page.canvas.drawText(line.take(95), 80f, y, paint)
            y += 48f
        }
        doc.finishPage(page)
        val outFile = File(File(cacheDir, "exports").apply { mkdirs() }, "tospik_docx_${System.currentTimeMillis()}.pdf")
        FileOutputStream(outFile).use { doc.writeTo(it) }
        doc.close()
        return outFile.absolutePath
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        when (requestCode) {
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
