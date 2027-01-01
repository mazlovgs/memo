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
            val regions=rescueRegionsV704(bitmap)
            if(regions.size==2&&regions.all{it.psm==6})return OcrFusionV679.columnLayoutV704(bitmap.width,bitmap.height,words,regions[1].x)
        }
        return OcrFusionV679.layout(bitmap.width,bitmap.height,words)
    }
    private fun rescueRegionsV704(bitmap:Bitmap):List<OcrRegionsV694.Region>{
        val w=bitmap.width;val h=bitmap.height
        if(w.toLong()*h>7000000L)return emptyList()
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
        if(primary.isNotEmpty()&&!regionalTrial)return primary.map{it.region}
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
