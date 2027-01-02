import android.content.Context
import android.graphics.Bitmap
import com.google.mlkit.vision.text.Text

/** Bundled Tesseract/Leptonica, shared with document OCR, without touching live detection.
 * Native PDF text and the existing live scanner are not modified. */
object OfficeOcrV679 {
    fun <T> withSessionV688(action:()->T):T {
        val lease=EngineRuntimeV699.begin("office_session",0L)
        try{return action()}finally{lease.close()}
    }
    fun layout(bitmap:Bitmap,vision:Text,words:List<OfficeDocuments.PositionedText>):OfficeDocuments.LayoutPage{
        val primary=PdfLayoutV669.gridOcr(vision)
        if(primary.size==words.size&&primary.zip(words).all{(a,b)->a.text==b.text&&a.x==b.x&&a.y==b.y})
            return PdfLayoutV669.ocr(vision,bitmap.width,bitmap.height)
        if(primary.isEmpty()&&words.isNotEmpty()){
            // The recognised words remain usable even if the optional
            // reading-order probe cannot allocate or read its thumbnail.
            val regions=try{rescueRegionsV704(bitmap)}
                catch(e:java.util.concurrent.CancellationException){throw e}
                catch(_:OutOfMemoryError){emptyList()}
                catch(_:Exception){emptyList()}
            if(regions.size==2&&regions.all{it.psm==6})return OcrFusionV679.columnLayoutV704(bitmap.width,bitmap.height,words,regions[1].x)
        }
        return OcrFusionV679.layout(bitmap.width,bitmap.height,words)
    }
    private fun rescueRegionsV704(bitmap:Bitmap):List<OcrRegionsV694.Region>{
        val w=bitmap.width;val h=bitmap.height
        val scale=minOf(1.0,640.0/maxOf(w,h))
        val sw=(w*scale).toInt().coerceAtLeast(1);val sh=(h*scale).toInt().coerceAtLeast(1)
        OperationProgressV64.check()
        val lease=EngineRuntimeV699.begin("ocr_region_plan",sw.toLong()*sh*4L)
        val specs=try{
            val sample=Bitmap.createScaledBitmap(bitmap,sw,sh,true)
            try{
                val pixels=IntArray(sw*sh);sample.getPixels(pixels,0,sw,0,0,sw,sh)
                OcrColumnPlanV704.plan(pixels,sw,sh,w,h)
            }finally{if(sample!==bitmap)sample.recycle()}
        }finally{lease.close()}
        android.util.Log.d("OfficeOcrV704","rescue_regions="+specs.size)
        return specs.map{OcrRegionsV694.Region(it[0],it[1],it[2],it[3],it[4])}
    }
    /** Only an empty primary on an oversized page reaches this path.
     * Keep page coordinates and the visual raster intact. One isolated worker
     * invocation, no chained retries, and cancellation is never swallowed. */
    private fun oversizedRescueV713(context:Context,bitmap:Bitmap):List<OfficeDocuments.PositionedText>{
        OperationProgressV64.check()
        val runtime=Runtime.getRuntime()
        val available=(runtime.maxMemory()-(runtime.totalMemory()-runtime.freeMemory())).coerceAtLeast(0L)
        val dims=OcrRescueV713.dimensions(bitmap.width,bitmap.height,OcrRescueV713.pixelBudget(available))?:return emptyList()
        val lease=EngineRuntimeV699.begin("ocr_rescue_scale",dims[0].toLong()*dims[1]*4L)
        var owned:Bitmap?=null
        try{
            val scaled=Bitmap.createScaledBitmap(bitmap,dims[0],dims[1],true)
            if(scaled!==bitmap)owned=scaled
            OperationProgressV64.check()
            val regions=rescueRegionsV704(scaled)
            OperationProgressV64.phase("ocr_alternate")
            val words=OfficeOcrProcessV694.run(context,scaled,regions)
            OperationProgressV64.check()
            val mapped=words.mapNotNull{word->
                val t=word.region
                val p=OcrRescueV713.project(t.x,t.y,t.w,t.h,t.size,scaled.width,scaled.height,bitmap.width,bitmap.height)?:return@mapNotNull null
                OcrFusionV679.Word(OfficeDocuments.PositionedText(t.text,p[0],p[1],p[2],p[3],p[4],t.family,t.bold,t.italic),word.confidence)
            }
            android.util.Log.d("OfficeOcrV713","bounded_rescue="+scaled.width+"x"+scaled.height+" words="+mapped.size)
            return OcrRegionsV694.merge(emptyList(),mapped)
        }catch(e:java.util.concurrent.CancellationException){throw e}
        catch(_:OutOfMemoryError){android.util.Log.d("OfficeOcrV713","bounded_rescue_allocation_failed");return emptyList()}
        catch(_:Exception){android.util.Log.d("OfficeOcrV713","bounded_rescue_failed");return emptyList()}
        finally{try{owned?.recycle()}finally{lease.close()}}
    }
    fun words(context:Context,bitmap:Bitmap,vision:Text,fastIfReliable:Boolean=false,regionalTrial:Boolean=false):List<OfficeDocuments.PositionedText>{
        val primary=vision.textBlocks.flatMap{it.lines}.flatMap{it.elements}.mapNotNull{word->
            val b=word.boundingBox?:return@mapNotNull null
            if(b.width()<=0||b.height()<=0)return@mapNotNull null
            OcrFusionV679.Word(OfficeDocuments.PositionedText(word.text,b.left.toDouble(),b.top.toDouble(),b.width().toDouble(),b.height().toDouble(),b.height()*.88,"Arial",false,false),word.confidence.toDouble()*100)
        }
        val confidence=primary.map{it.confidence}.average()/100.0
        if(fastIfReliable&&OcrQualityV684.reliable(vision.text,confidence,primary.size))return primary.map{it.region}
        OperationProgressV64.check()
        // V694 regional benchmark did not improve CER/WER. Until calibrated,
        // keep the primary result; reserve the isolated engine for true rescue.
        // Explicit benchmark callers may opt into the experimental region route.
        if(primary.isNotEmpty()&&!regionalTrial){
            // V7197: automatic second opinion only for isolated uncertain words.
            // Missing model, disagreement, timeout or memory failure keeps ML Kit.
            if(!PaddleOcrV7197.available(context))return primary.map{it.region}
            val regions=PaddleOcrPolicyV7197.regions(primary,bitmap.width,bitmap.height)
            if(regions.isEmpty())return primary.map{it.region}
            OperationProgressV64.phase("ocr_alternate")
            val alternate=try{OfficeOcrProcessV694.run(context,bitmap,regions,paddleAgreement=true)}
                catch(e:java.util.concurrent.CancellationException){throw e}
                catch(_:OutOfMemoryError){emptyList()}
                catch(_:Exception){emptyList()}
            OperationProgressV64.check()
            val merged=OcrRegionsV694.merge(primary,alternate)
            android.util.Log.d("OfficeOcrV7197","regions="+regions.size+" agreed="+alternate.size+" changed="+primary.zip(merged).count{(a,b)->a.region.text!=b.text})
            return merged
        }
        if(primary.isEmpty()&&bitmap.width.toLong()*bitmap.height>OcrRescueV713.WORKER_LIMIT)return oversizedRescueV713(context,bitmap)
        // A shared page-space planner is enabled only for empty-primary
        // rescue. Successful primary OCR remains unchanged until a device
        // benchmark establishes that selective re-recognition helps.
        val regions=if(primary.isEmpty())rescueRegionsV704(bitmap)else OcrRegionsV694.select(primary,bitmap.width,bitmap.height)
        if(regions.isEmpty())return primary.map{it.region}
        OperationProgressV64.phase("ocr_alternate")
        val result=OfficeOcrProcessV694.run(context,bitmap,regions)
        OperationProgressV64.check()
        return OcrRegionsV694.merge(primary,result)
    }
}
