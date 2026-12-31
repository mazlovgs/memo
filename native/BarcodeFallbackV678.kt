import android.graphics.Bitmap
import com.google.zxing.BinaryBitmap
import com.google.zxing.DecodeHintType
import com.google.zxing.LuminanceSource
import com.google.zxing.MultiFormatReader
import com.google.zxing.PlanarYUVLuminanceSource
import com.google.zxing.RGBLuminanceSource
import com.google.zxing.ReaderException
import com.google.zxing.common.GlobalHistogramBinarizer
import com.google.zxing.common.HybridBinarizer
import com.google.zxing.multi.GenericMultipleBarcodeReader

/** Secondary offline barcode engine; ML Kit remains the primary reader.
 * Reads only the supplied frame; never invokes URLs or stores document data. */
object BarcodeFallbackV678 {
    fun frame(data:ByteArray,w:Int,h:Int,rotation:Int):List<String> = frameDetailsV693(data,w,h,rotation).keys.toList()
    fun frameDetailsV693(data:ByteArray,w:Int,h:Int,rotation:Int,matrixOnly:Boolean=false):Map<String,String>{
        if(w<32||h<32||w.toLong()*h>data.size)return emptyMap()
        return try{
            val angle=((rotation%360)+360)%360
            val rw=if(angle==90||angle==270)h else w
            val rh=if(angle==90||angle==270)w else h
            val pixels=if(angle==0)data else ByteArray(w*h).also{out->
                for(y in 0 until h)for(x in 0 until w){
                    val index=when(angle){90->x*rw+h-1-y;180->(h-1-y)*w+w-1-x;270->(w-1-x)*rw+y;else->y*w+x}
                    out[index]=data[y*w+x]
                }
            }
            decodeDetailsV693(PlanarYUVLuminanceSource(pixels,rw,rh,0,0,rw,rh,false),false,matrixOnly)
        }catch(_:RuntimeException){emptyMap()}
    }
    fun bitmap(image:Bitmap):List<String>{
        return try{
            val pixels=IntArray(image.width*image.height)
            image.getPixels(pixels,0,image.width,0,0,image.width,image.height)
            decodeDetailsV693(RGBLuminanceSource(image.width,image.height,pixels),true).keys.toList()
        }catch(_:RuntimeException){emptyList()}
    }
    private fun decodeDetailsV693(source:LuminanceSource,multiple:Boolean,matrixOnly:Boolean=false):Map<String,String>{
        val hints=mutableMapOf<DecodeHintType,Any>(DecodeHintType.TRY_HARDER to true)
        if(matrixOnly)hints[DecodeHintType.POSSIBLE_FORMATS]=listOf(com.google.zxing.BarcodeFormat.QR_CODE,com.google.zxing.BarcodeFormat.DATA_MATRIX,com.google.zxing.BarcodeFormat.AZTEC,com.google.zxing.BarcodeFormat.PDF_417)
        val values=linkedMapOf<String,String>()
        for(input in listOf(source,source.invert())){
            for(hybrid in listOf(true,false)){
                val bitmap=BinaryBitmap(if(hybrid)HybridBinarizer(input)else GlobalHistogramBinarizer(input))
                val reader=MultiFormatReader()
                try{
                    val codes=if(multiple)GenericMultipleBarcodeReader(reader).decodeMultiple(bitmap,hints)
                    else arrayOf(reader.decode(bitmap,hints))
                    for(code in codes)if(!code.text.isNullOrEmpty())values[code.text.take(8192)]=code.barcodeFormat.name
                }catch(_:ReaderException){}catch(_:RuntimeException){}finally{reader.reset()}
                if(values.isNotEmpty())return values.entries.take(30).associate{it.key to it.value}
            }
        }
        return values.entries.take(30).associate{it.key to it.value}
    }
}
