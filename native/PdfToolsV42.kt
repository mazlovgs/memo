import android.content.Context
import android.graphics.Bitmap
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

    // Only opaque, eight-bit, device RGB/gray images with normal decoding are
    // candidates. Leave masks, indexed/ICC/CMYK images, 1-bit line art and all PDF text alone.
    private fun recompress(doc: PDDocument, image: PDImageXObject, side: Int, quality: Float): PDImageXObject? {
        val stream = image.cosObject
        if (image.width < 160 || image.height < 160 || image.bitsPerComponent != 8 || stream.length < 20_000L) return null
        if (listOf("Mask", "SMask", "Decode", "OC", "Alternates", "StructParent").any { stream.containsKey(key(it)) } || stream.getBoolean(key("ImageMask"), false)) return null
        val color = stream.getDictionaryObject(COSName.COLORSPACE)
        if (color != key("DeviceRGB") && color != key("DeviceGray")) return null
        val rawFilter = stream.getDictionaryObject(COSName.FILTER)
        val filter = if (rawFilter is COSArray && rawFilter.size() == 1) rawFilter.getObject(0) else rawFilter
        // V701: lossless Flate images may contain text, screenshots or line art.
        // Until content classification is validated, only recompress existing JPEG photographs.
        if (filter != key("DCTDecode")) return null
        val maxDim = maxOf(image.width, image.height)
        var sample = maxOf(1, maxDim / side)
        while ((image.width.toLong() / sample) * (image.height.toLong() / sample) > 10_000_000L) sample++
        var decoded: Bitmap? = null
        var scaled: Bitmap? = null
        try {
            val bitmap = image.getImage(null, sample) ?: return null
            decoded = bitmap
            val factor = minOf(1f, side.toFloat() / maxOf(bitmap.width, bitmap.height))
            val candidate = if (factor < 1f) Bitmap.createScaledBitmap(bitmap,
                (bitmap.width * factor).roundToInt().coerceAtLeast(1),
                (bitmap.height * factor).roundToInt().coerceAtLeast(1), true) else bitmap
            scaled = candidate
            val encoded = ByteArrayOutputStream()
            check(candidate.compress(Bitmap.CompressFormat.JPEG, (quality * 100).roundToInt(), encoded))
            if (encoded.size().toLong() + 256L >= stream.length) return null
            val replacement = ByteArrayInputStream(encoded.toByteArray()).use { JPEGFactory.createFromStream(doc, it) }
            replacement.setInterpolate(image.getInterpolate())
            return replacement
        } finally {
            if (scaled != null && scaled !== decoded) scaled.recycle()
            decoded?.recycle()
        }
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
        try {
            val originalBytes = source.length()
            open(path).use { doc ->
                OperationProgressV64.stage(0,1,1,4)
                val queue = ArrayDeque<PDResources>()
                val seen = Collections.newSetFromMap(IdentityHashMap<COSDictionary, Boolean>())
                val replacements = IdentityHashMap<COSStream, PDImageXObject?>()
                for (page in doc.pages) page.resources?.let { queue.add(it) }
                while (level!="lossless" && queue.isNotEmpty()) {
                    val resources = queue.removeFirst()
                    if (!seen.add(resources.cosObject)) continue
                    for (n in resources.xObjectNames.toList()) {
                        val obj = try { resources.getXObject(n) } catch (_: Exception) { continue }
                        when (obj) {
                            is PDFormXObject -> obj.resources?.let { queue.add(it) }
                            is PDImageXObject -> {
                                val stream = obj.cosObject
                                if (!replacements.containsKey(stream)) {
                                    val next = try { recompress(doc, obj, side, quality) } catch (_: Exception) { null } catch (_: OutOfMemoryError) { null }
                                    replacements[stream] = next
                                    if (next != null) changed++
                                }
                                replacements[stream]?.let { resources.put(n, it) }
                            }
                        }
                    }
                }
                OperationProgressV64.stage(0,1,2,4)
                if (changed > 0 || level=="lossless") doc.save(target) else source.copyTo(target)
                if (target.length() >= originalBytes) {
                    source.copyTo(target, overwrite = true)
                    changed = 0
                }
                OperationProgressV64.stage(0,1,3,4)
                PDDocument.load(target, memory()).use { check(it.numberOfPages == doc.numberOfPages) { "PDF sayfa sayısı değişti." } }
            }
            OperationProgressV64.stage(0,1,4,4)
            check(target.length() > 0) { "Sıkıştırılmış dosya oluşturulamadı." }
            return mapOf("path" to target.absolutePath, "origBytes" to originalBytes,
                "newBytes" to target.length(), "changedImages" to changed)
        } catch (e: Exception) {
            out.deleteRecursively()
            throw e
        }
    }
}
