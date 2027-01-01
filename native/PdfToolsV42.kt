import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import com.tom_roush.pdfbox.android.PDFBoxResourceLoader
import com.tom_roush.pdfbox.cos.COSArray
import com.tom_roush.pdfbox.cos.COSBase
import com.tom_roush.pdfbox.cos.COSDictionary
import com.tom_roush.pdfbox.cos.COSName
import com.tom_roush.pdfbox.cos.COSStream
import com.tom_roush.pdfbox.io.MemoryUsageSetting
import com.tom_roush.pdfbox.multipdf.PDFCloneUtility
import com.tom_roush.pdfbox.pdmodel.PDDocument
import com.tom_roush.pdfbox.pdmodel.PDPage
import com.tom_roush.pdfbox.pdmodel.PDResources
import com.tom_roush.pdfbox.pdmodel.common.PDRectangle
import com.tom_roush.pdfbox.pdmodel.graphics.form.PDFormXObject
import com.tom_roush.pdfbox.pdmodel.graphics.image.PDImageXObject
import com.tom_roush.pdfbox.pdmodel.graphics.image.JPEGFactory
import java.io.ByteArrayInputStream
import java.io.ByteArrayOutputStream
import java.io.File
import java.util.ArrayDeque
import java.util.Collections
import java.util.IdentityHashMap
import java.util.UUID
import kotlin.math.roundToInt

/** PDF object-level page operations. Original files are read-only. */
class PdfToolsV42(private val context: Context) {
    private val cache = context.cacheDir
    private fun memory() = MemoryUsageSetting.setupTempFileOnly().setTempDir(cache)
    private fun key(name: String) = COSName.getPDFName(name)
    private fun open(path: String): PDDocument {
        val file = File(path)
        require(file.isFile && file.length() > 0) { "PDF dosyası bulunamadı." }
        val doc = PDDocument.load(file, memory())
        try {
            require(!doc.isEncrypted) { "Önce belge sahibinin parolasıyla PDF kilidini açın." }
            require(doc.signatureDictionaries.isEmpty()) { "Dijital imzalı PDF'yi değiştirmek imzayı geçersiz kılabilir. İmzasız bir kopya kullanın." }
            require(doc.numberOfPages > 0) { "PDF içinde sayfa bulunamadı." }
            return doc
        } catch (e: Exception) {
            doc.close()
            throw e
        }
    }
    private fun directory(): File = File(cache, "exports/v42_" + UUID.randomUUID().toString()).apply {
        check(mkdirs()) { "Çıktı klasörü oluşturulamadı." }
    }
    private fun base(name: String) = name.substringBeforeLast('.').replace(Regex("[^\\p{L}\\p{N}_ -]"), "_").take(65).ifBlank { "Tospik" }
    private data class PageRef(val source: PDDocument?, val page: Int, val rotate: Int = 0)
    private fun rectangle(box: PDRectangle) = PDRectangle(box.lowerLeftX, box.lowerLeftY, box.width, box.height)
    private fun normalize(rotation: Int) = ((rotation % 360) + 360) % 360

    // Clone only the page data required for visible rendering, rather than copying the
    // old page tree or cross-page actions. Interactive form graphs/bookmarks are not carried.
    private fun copyPage(dest: PDDocument, cloner: PDFCloneUtility, ref: PageRef) {
        if (ref.source == null) {
            dest.addPage(PDPage(PDRectangle.A4).apply { rotation = normalize(ref.rotate) })
            return
        }
        val original = ref.source.getPage(ref.page)
        val page = PDPage(rectangle(original.mediaBox))
        page.cropBox = rectangle(original.cropBox)
        page.bleedBox = rectangle(original.bleedBox)
        page.trimBox = rectangle(original.trimBox)
        page.artBox = rectangle(original.artBox)
        page.rotation = normalize(original.rotation + ref.rotate)
        val target = page.cosObject
        fun copy(name: String, value: COSBase?) {
            if (value != null) target.setItem(key(name), cloner.cloneForNewDocument(value))
        }
        copy("Resources", original.resources?.cosObject)
        for (name in listOf("Contents", "Group", "UserUnit")) copy(name, original.cosObject.getDictionaryObject(key(name)))
        // Preserve visible annotation data and appearances; do not copy links/actions or
        // parent form structures that could point back to excluded pages.
        val annotations = COSArray()
        val safeFields = listOf("Type", "Subtype", "Rect", "Contents", "NM", "M", "F", "AP", "AS",
            "Border", "BS", "C", "T", "CA", "IC", "QuadPoints", "InkList", "Vertices", "L",
            "LE", "CL", "LL", "LLE", "Cap", "IT", "RD", "DA", "Q", "H", "Name", "Open")
        for (annotation in original.annotations) {
            val src = annotation.cosObject
            if (src.getNameAsString(COSName.SUBTYPE) == "Popup") continue
            val cloned = COSDictionary()
            for (name in safeFields) {
                val k = key(name)
                val value = src.getDictionaryObject(k) ?: continue
                cloned.setItem(k, cloner.cloneForNewDocument(value))
            }
            if (cloned.getDictionaryObject(COSName.SUBTYPE) != null && cloned.getDictionaryObject(COSName.RECT) != null) {
                annotations.add(cloned)
            }
        }
        if (annotations.size() > 0) target.setItem(COSName.ANNOTS, annotations)
        dest.addPage(page)
    }

    private fun writePages(path: File, pages: List<PageRef>) {
        require(pages.isNotEmpty()) { "Belge boş olamaz." }
        try {
            PDDocument(memory()).use { dest ->
                val cloner = PDFCloneUtility(dest)
                pages.forEach { copyPage(dest, cloner, it) }
                dest.save(path)
            }
            PDDocument.load(path, memory()).use { check(it.numberOfPages == pages.size) { "Çıktı sayfa sayısı doğrulanamadı." } }
            check(path.length() > 0) { "PDF oluşturulamadı." }
        } catch (e: Exception) {
            path.delete()
            throw e
        }
    }

    fun split(path: String, name: String, mode: String, range: String, chunk: Int,
              combine: Boolean, selected: List<Int>, capBytes: Long): List<String> {
        PDFBoxResourceLoader.init(context.applicationContext)
        val out = directory()
        try {
            return open(path).use { doc ->
                val files = mutableListOf<String>()
                val stem = base(name)
                if (mode == "size") {
                    require(capBytes > 0) { "Hedef dosya boyutunu girin." }
                    var start = 0
                    while (start < doc.numberOfPages) {
                        val candidate = File(out, "candidate.pdf")
                        val best = File(out, "best.pdf")
                        var bestEnd = start
                        val end = PdfPagePlan.fittingEnd(start, doc.numberOfPages, capBytes) { from, endExclusive ->
                            writePages(candidate, (from until endExclusive).map { PageRef(doc, it) })
                            val bytes = candidate.length()
                            if (bytes <= capBytes && endExclusive > bestEnd) {
                                if (best.exists()) check(best.delete()) { "Geçici dosya silinemedi." }
                                check(candidate.renameTo(best)) { "Geçici PDF kaydedilemedi." }
                                bestEnd = endExclusive
                            } else candidate.delete()
                            bytes
                        }
                        check(bestEnd == end && best.length() in 1L..capBytes) { "Hedef boyut doğrulanamadı." }
                        val output = File(out, "${stem}_${files.size + 1}_s${start + 1}-$end.pdf")
                        check(best.renameTo(output)) { "PDF kaydedilemedi." }
                        files.add(output.absolutePath)
                        start = end
                        OperationProgressV64.units(start,doc.numberOfPages)
                    }
                } else {
                    val groups = PdfPagePlan.plan(doc.numberOfPages, mode, range, chunk, combine, selected)
                    groups.forEachIndexed { index, group ->
                        val suffix = if (mode == "remove") "sayfalar_silindi" else "parca_${index + 1}"
                        val output = File(out, "${stem}_$suffix.pdf")
                        writePages(output, group.map { PageRef(doc, it) })
                        files.add(output.absolutePath)
                        OperationProgressV64.units(index+1,groups.size)
                    }
                }
                files
            }
        } catch (e: Exception) {
            out.deleteRecursively()
            throw e
        }
    }

    fun organize(name: String, entries: List<*>): String {
        PDFBoxResourceLoader.init(context.applicationContext)
        require(entries.isNotEmpty()) { "En az bir sayfa kalmalı." }
        val out = directory()
        val docs = linkedMapOf<String, PDDocument>()
        try {
            val refs = entries.map { raw ->
                val entry = raw as? Map<*, *> ?: error("Geçersiz sayfa bilgisi.")
                val rotate = (entry["rotation"] as? Number)?.toInt() ?: 0
                require(rotate in listOf(0, 90, 180, 270)) { "Geçersiz döndürme." }
                if (entry["blank"] == true) PageRef(null, 0, rotate) else {
                    val path = entry["path"] as? String ?: error("Sayfa kaynağı eksik.")
                    val doc = docs.getOrPut(path) { open(path) }
                    val page = (entry["index"] as? Number)?.toInt() ?: -1
                    require(page in 0 until doc.numberOfPages) { "Sayfa numarası geçersiz." }
                    PageRef(doc, page, rotate)
                }
            }
            val result = File(out, "${base(name)}_organize.pdf")
            writePages(result, refs)
            return result.absolutePath
        } catch (e: Exception) {
            out.deleteRecursively()
            throw e
        } finally {
            docs.values.forEach { try { it.close() } catch (_: Exception) {} }
        }
    }

    // Only opaque, eight-bit RGB/gray images with normal decoding and a known
    // color interpretation are lossy candidates. Keep masks, unknown ICC/CMYK,
    // 1-bit line art and all PDF text intact.
    private fun scanQualityV703(original:Bitmap,candidate:Bitmap):Boolean {
        if(original.width!=candidate.width||original.height!=candidate.height)return false
        val w=original.width;val h=original.height
        val stride=kotlin.math.ceil(kotlin.math.sqrt(w.toDouble()*h/1_000_000.0)).toInt().coerceAtLeast(1)
        val a=IntArray(w);val b=IntArray(w);val nextA=IntArray(w);val nextB=IntArray(w)
        val score=ScanCompressionV703.Quality()
        for(y in 0 until h-1 step stride){
            if(y%32==0)OperationProgressV64.check()
            original.getPixels(a,0,w,0,y,w,1);candidate.getPixels(b,0,w,0,y,w,1)
            original.getPixels(nextA,0,w,0,y+1,w,1);candidate.getPixels(nextB,0,w,0,y+1,w,1)
            score.rows(a,b,nextA,nextB,stride)
        }
        return score.accepted()
    }

    private fun scanJpegV703(bitmap:Bitmap,level:String,quality:Float,originalBytes:Long):ByteArray? {
        // Scan quality takes precedence over aggressive JPEG settings. Keep the
        // source raster's dimensions and try a higher quality if details fail.
        val requested=ScanCompressionV703.quality(level,(quality*100).roundToInt())
        for(q in listOf(requested,minOf(98,requested+6),98).distinct()){
            OperationProgressV64.check()
            val encoded=ByteArrayOutputStream()
            if(!bitmap.compress(Bitmap.CompressFormat.JPEG,q,encoded))continue
            if(encoded.size().toLong()+256>=originalBytes)return null
            val jpeg=encoded.toByteArray()
            val checkBitmap=BitmapFactory.decodeByteArray(jpeg,0,jpeg.size,BitmapFactory.Options().apply{inPreferredConfig=Bitmap.Config.ARGB_8888})?:continue
            try{if(scanQualityV703(bitmap,checkBitmap))return jpeg}finally{checkBitmap.recycle()}
        }
        return null
    }

    private fun recompress(doc: PDDocument, image: PDImageXObject, side: Int, quality: Float, level:String,
                           pageScan:Boolean, reject:(String)->Unit, scanAccepted:()->Unit): PDImageXObject? {
        fun skip(reason:String):PDImageXObject? {reject(reason);return null}
        val stream = image.cosObject
        if (image.width < 160 || image.height < 160 || image.bitsPerComponent != 8 || stream.length < 20_000L) return skip("small_or_depth")
        if (listOf("Mask", "SMask", "Decode", "OC", "Alternates", "StructParent", "F", "FFilter", "FDecodeParms", "Intent").any { stream.containsKey(key(it)) } || stream.getBoolean(key("ImageMask"), false)) return skip("protected_dictionary")
        val color = stream.getDictionaryObject(COSName.COLORSPACE)
        val rawFilter = stream.getDictionaryObject(COSName.FILTER)
        val filter = if (rawFilter is COSArray && rawFilter.size() == 1) rawFilter.getObject(0) else rawFilter
        val icc = (color as? COSArray)?.takeIf { it.size()==2 && it.getObject(0)==key("ICCBased") }?.getObject(1) as? COSStream
        val knownRgb = icc != null && icc.getInt(key("N"))==3 && try {
            val bytes=icc.createInputStream().use { input ->
                val out=ByteArrayOutputStream();val buf=ByteArray(4096)
                while(true){val n=input.read(buf);if(n<0)break;if(out.size()+n>65536)return skip("unknown_color");out.write(buf,0,n)}
                out.toByteArray()
            };CompressionPolicyV702.knownSrgb(bytes)
        } catch (_:Exception){false}
        if (color != key("DeviceRGB") && color != key("DeviceGray") && !knownRgb) return skip("unknown_color")
        if (filter != key("DCTDecode") && filter != key("FlateDecode")) return skip("unsupported_filter")
        if (filter == key("DCTDecode") && stream.containsKey(key("DecodeParms"))) return skip("protected_dictionary")
        if (filter == key("FlateDecode") && color != key("DeviceRGB") && !knownRgb) return skip("unknown_color")
        // New path is only for verified direct full-page RGB Flate scans. Existing
        // JPEG/ICC photo behavior remains unchanged. Never flatten PDF pages.
        val guardedScan=pageScan&&filter==key("FlateDecode")&&color==key("DeviceRGB")
        val pixelCount=image.width.toLong()*image.height
        if(guardedScan&&pixelCount>4_000_000L)return skip("scan_memory_budget")
        val maxDim = maxOf(image.width, image.height)
        var sample = if(guardedScan)1 else maxOf(1, maxDim / side)
        if (filter == key("FlateDecode") && pixelCount > 10_000_000L) return skip("memory_budget")
        while ((image.width.toLong() / sample) * (image.height.toLong() / sample) > 10_000_000L) sample++
        var decoded: Bitmap? = null
        var scaled: Bitmap? = null
        try {
            val bitmap = image.getImage(null, sample) ?: return skip("decode_failed")
            decoded = bitmap
            if(filter == key("FlateDecode")) {
                val thumb=Bitmap.createScaledBitmap(bitmap, minOf(256,bitmap.width),minOf(256,bitmap.height),true)
                try {
                    val pixels=IntArray(thumb.width*thumb.height)
                    thumb.getPixels(pixels,0,thumb.width,0,0,thumb.width,thumb.height)
                    if(guardedScan&&ScanCompressionV703.scanLike(pixels,thumb.width,thumb.height)){
                        val jpeg=scanJpegV703(bitmap,level,quality,stream.length)?:return skip("scan_quality_or_size")
                        OperationProgressV64.check()
                        val replacement=ByteArrayInputStream(jpeg).use{JPEGFactory.createFromStream(doc,it)}
                        if(replacement.width!=image.width||replacement.height!=image.height)return skip("scan_geometry")
                        replacement.setInterpolate(image.getInterpolate())
                        scanAccepted();return replacement
                    }
                } finally { if(thumb !== bitmap)thumb.recycle() }
                // Keep the V702 photograph classifier's original sampling scale.
                val photoThumb=Bitmap.createScaledBitmap(bitmap,minOf(128,bitmap.width),minOf(128,bitmap.height),true)
                try {
                    val pixels=IntArray(photoThumb.width*photoThumb.height)
                    photoThumb.getPixels(pixels,0,photoThumb.width,0,0,photoThumb.width,photoThumb.height)
                    if(!CompressionPolicyV702.photo(pixels,photoThumb.width,photoThumb.height))return skip(if(guardedScan)"scan_or_graphic_not_confident" else "protected_graphic")
                } finally { if(photoThumb !== bitmap)photoThumb.recycle() }
            }
            val factor = minOf(1f, side.toFloat() / maxOf(bitmap.width, bitmap.height))
            val candidate = if (factor < 1f) Bitmap.createScaledBitmap(bitmap,
                (bitmap.width * factor).roundToInt().coerceAtLeast(1),
                (bitmap.height * factor).roundToInt().coerceAtLeast(1), true) else bitmap
            scaled = candidate
            val encoded = ByteArrayOutputStream()
            check(candidate.compress(Bitmap.CompressFormat.JPEG, (quality * 100).roundToInt(), encoded))
            if (encoded.size().toLong() + 256L >= stream.length) return skip("no_size_gain")
            OperationProgressV64.check()
            val replacement = ByteArrayInputStream(encoded.toByteArray()).use { JPEGFactory.createFromStream(doc, it) }
            if(knownRgb)replacement.setColorSpace(image.colorSpace)
            replacement.setInterpolate(image.getInterpolate())
            return replacement
        } finally {
            if (scaled != null && scaled !== decoded) scaled.recycle()
            decoded?.recycle()
        }
    }

    /** Re-encode only simple Flate image streams, preserving their dictionary and
     * decoded samples. Predictors and filter chains are deliberately skipped. */
    private fun losslessImageV702(stream:COSStream):Boolean {
        if(stream.getDictionaryObject(COSName.FILTER)!=key("FlateDecode") || stream.containsKey(key("DecodeParms")) || stream.containsKey(key("F")) || stream.length<4096)return false
        val encoded=try {
            val decoded=stream.createInputStream().use { input ->
                val out=ByteArrayOutputStream();val buf=ByteArray(8192)
                while(true){OperationProgressV64.check();val n=input.read(buf);if(n<0)break;if(out.size()+n>16*1024*1024)return false;out.write(buf,0,n)}
                out.toByteArray()
            }
            CompressionPolicyV702.deflate(decoded)
        } catch(e:java.util.concurrent.CancellationException){throw e} catch(_:Exception){return false}
        if(encoded.size.toLong()+128>=stream.length)return false
        // A write failure must abort the complete output, not leave a damaged stream.
        OperationProgressV64.check()
        stream.createRawOutputStream().use{it.write(encoded)}
        return true
    }

    /** Exact deduplication for simple, ordinary images only. No ICC, masks,
     * structure, external streams or custom decoding. Full bytes are compared
     * after digest lookup. Shared object identity is never confused with a copy. */
    private fun duplicateKeyV702(stream:COSStream):String? {
        if(stream.length !in 4096L..(8L*1024*1024))return null
        val allowed=setOf("Type","Subtype","Width","Height","BitsPerComponent","ColorSpace","Filter","Length","Interpolate").map{key(it)}.toSet()
        if(stream.keySet().any{it !in allowed})return null
        if(stream.getDictionaryObject(key("Type"))!=key("XObject")||stream.getDictionaryObject(key("Subtype"))!=key("Image"))return null
        val color=stream.getDictionaryObject(COSName.COLORSPACE)
        val filter=stream.getDictionaryObject(COSName.FILTER)
        if(color!=key("DeviceRGB")&&color!=key("DeviceGray"))return null
        if(filter!=key("DCTDecode")&&filter!=key("FlateDecode"))return null
        val bpc=stream.getInt(key("BitsPerComponent"));val w=stream.getInt(key("Width"));val h=stream.getInt(key("Height"))
        if(w<=0||h<=0||bpc !in listOf(1,2,4,8,16))return null
        return try {
            val digest=stream.createRawInputStream().use{CompressionPolicyV702.digest(it,8L*1024*1024)}
            "$w/$h/$bpc/$color/$filter/${stream.getBoolean(key("Interpolate"),false)}/${stream.length}/$digest"
        }catch(_:Exception){null}
    }
    private fun exactDuplicateV702(a:COSStream,b:COSStream):Boolean {
        if(a===b||a.length!=b.length)return false
        return try{a.createRawInputStream().use{x->b.createRawInputStream().use{y->CompressionPolicyV702.sameBytes(x,y,a.length)}}}catch(_:Exception){false}
    }

    fun compress(path: String, name: String, level: String, customQuality:Int=80, customSide:Int=1800): Map<String, Any> {
        PDFBoxResourceLoader.init(context.applicationContext)
        val out = directory()
        val source = File(path)
        val target = File(out, "${base(name)}_sikistir.pdf")
        val (side, quality) = when (level) {
            "low" -> 2400 to .88f
            "medium" -> 1800 to .74f
            "high" -> 1300 to .55f
            "custom" -> customSide.coerceIn(1000,3000) to (customQuality.coerceIn(40,98)/100f)
            "lossless" -> 2400 to 1f
            "v65_very_high" -> 1000 to .40f
            "v65_max" -> 720 to .28f
            else -> throw IllegalArgumentException("Sıkıştırma seviyesi geçersiz.")
        }
        var changed = 0
        var losslessChanged=0
        var inspected=0
        var duplicates=0
        var scanCandidates=0
        var scanReencoded=0
        val reasons=linkedMapOf<String,Int>()
        fun reject(reason:String){reasons[reason]=(reasons[reason]?:0)+1}
        try {
            val originalBytes = source.length()
            open(path).use { doc ->
                OperationProgressV64.stage(0,1,1,4)
                val pageScans=if(level=="lossless")emptySet<COSStream>()else PdfScanEvidenceV703.collect(doc)
                scanCandidates=pageScans.size
                val queue = ArrayDeque<PDResources>()
                val seen = Collections.newSetFromMap(IdentityHashMap<COSDictionary, Boolean>())
                val replacements = IdentityHashMap<COSStream, PDImageXObject?>()
                val canonical=mutableMapOf<String,PDImageXObject>()
                for (page in doc.pages) page.resources?.let { queue.add(it) }
                while (queue.isNotEmpty()) {
                    OperationProgressV64.check()
                    val resources = queue.removeFirst()
                    if (!seen.add(resources.cosObject)) continue
                    for (n in resources.xObjectNames.toList()) {
                        OperationProgressV64.check()
                        val obj = try { resources.getXObject(n) } catch (_: Exception) { continue }
                        when (obj) {
                            is PDFormXObject -> obj.resources?.let { queue.add(it) }
                            is PDImageXObject -> {
                                val stream = obj.cosObject
                                if (!replacements.containsKey(stream)) {
                                    inspected++
                                    val digest=duplicateKeyV702(stream)
                                    val original=digest?.let{canonical[it]}
                                    if(original!=null && exactDuplicateV702(stream,original.cosObject)){
                                        replacements[stream]=replacements[original.cosObject]?:original
                                        duplicates++
                                        resources.put(n,replacements[stream]!!)
                                        continue
                                    }
                                    if(digest!=null && original==null && canonical.size<2048)canonical[digest]=obj
                                    val next = if(level=="lossless")null else try {
                                        recompress(doc,obj,side,quality,level,pageScans.contains(stream),{reject(it)},{scanReencoded++})
                                    } catch (e:java.util.concurrent.CancellationException){throw e} catch (_: Exception) { reject("decode_or_encode_error");null } catch (_: OutOfMemoryError) { reject("memory_error");null }
                                    if(next==null && losslessImageV702(stream))losslessChanged++
                                    replacements[stream] = next
                                    if (next != null) changed++
                                }
                                replacements[stream]?.let { resources.put(n, it) }
                            }
                        }
                    }
                }
                OperationProgressV64.stage(0,1,2,4)
                if (changed > 0 || losslessChanged>0 || duplicates>0 || level=="lossless") doc.save(target) else source.copyTo(target)
                if (target.length() >= originalBytes) {
                    source.copyTo(target, overwrite = true)
                    changed = 0
                    losslessChanged=0
                    duplicates=0
                    scanReencoded=0
                    reject("output_not_smaller")
                }
                OperationProgressV64.stage(0,1,3,4)
                PDDocument.load(target, memory()).use { check(it.numberOfPages == doc.numberOfPages) { "PDF sayfa sayısı değişti." } }
            }
            OperationProgressV64.stage(0,1,4,4)
            check(target.length() > 0) { "Sıkıştırılmış dosya oluşturulamadı." }
            return mapOf("path" to target.absolutePath, "origBytes" to originalBytes,
                "newBytes" to target.length(), "changedImages" to changed, "losslessImages" to losslessChanged,"inspectedImages" to inspected,"duplicateImages" to duplicates, "scanCandidates" to scanCandidates, "scanReencoded" to scanReencoded, "rejectionReasons" to reasons.toMap())
        } catch (e: Exception) {
            out.deleteRecursively()
            throw e
        }
    }
}
