import android.graphics.Bitmap
import android.graphics.BitmapFactory
import java.io.ByteArrayOutputStream
import java.io.File
import java.util.zip.ZipFile

/** Only the visible page's media, bounded to a preview pixel budget. DOCX stays untouched. */
object OfficeMediaV689 {
    fun page(source:File,index:Int,partIndex:Int=0):Map<String,ByteArray>{
        val part=OfficeEditorV679.preview(source,false).getOrNull(partIndex)?:return emptyMap()
        val pages=part["richPages"] as? List<*>
        val p=pages?.getOrNull(index) as? Map<*,*>
        val objects=((p?.get("objects")?:part["inlineObjects"]) as? List<*>)?.filterIsInstance<Map<*,*>>()?:return emptyMap()
        val response=linkedMapOf<String,ByteArray>()
        var bytes=0
        ZipFile(source).use{zip->
            for(obj in objects){
                val path=obj["mediaPath"] as? String?:continue
                if(!path.matches(Regex("(word/media/img[0-9]+|word/media/page_[0-9]+|xl/media/source[0-9]+_[0-9]+|ppt/media/slide[0-9]+_image[0-9]+|ppt/media/image[0-9]+)\\.(jpg|png)")))continue
                val entry=zip.getEntry(path)?:continue
                if(entry.size !in 1..(12L*1024*1024))continue
                val bounds=BitmapFactory.Options().apply{inJustDecodeBounds=true}
                zip.getInputStream(entry).use{BitmapFactory.decodeStream(it,null,bounds)}
                if(bounds.outWidth<=0||bounds.outHeight<=0)continue
                val perImage=(2_000_000L/objects.count{it["kind"]=="image"}.coerceAtLeast(1)).coerceAtLeast(16_000)
                var sample=1
                while(bounds.outWidth.toLong()*bounds.outHeight/sample/sample>perImage)sample*=2
                val b=zip.getInputStream(entry).use{BitmapFactory.decodeStream(it,null,BitmapFactory.Options().apply{inSampleSize=sample})}?:continue
                try{
                    val out=ByteArrayOutputStream()
                    b.compress(Bitmap.CompressFormat.PNG,100,out)
                    if(out.size()>1_000_000){out.reset();b.compress(Bitmap.CompressFormat.JPEG,90,out)}
                    if(bytes+out.size()<=12_000_000){response[path]=out.toByteArray();bytes+=out.size()}
                }finally{b.recycle()}
            }
        }
        return response
    }
}
