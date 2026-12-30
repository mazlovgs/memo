import android.graphics.Bitmap
import java.io.File

/** Real multipage TIFF decoder. File signatures, not the extension, determine type. */
object TiffEngineV681 {
    private val loaded by lazy{try{System.loadLibrary("tospik_tiff");true}catch(e:LinkageError){false}}
    private external fun nativeCount(path:ByteArray):Int
    private external fun nativeDecode(path:ByteArray,page:Int,maxSide:Int):IntArray
    private external fun nativeWrite(path:ByteArray,append:Boolean,width:Int,height:Int,pixels:IntArray,dpiX:Float,dpiY:Float)
    fun isTiff(file:File):Boolean=try{
        file.inputStream().use{stream->
            val a=stream.read();val b=stream.read();val c=stream.read();val d=stream.read()
            (a==73&&b==73&&(c==42||c==43)&&d==0)||(a==77&&b==77&&c==0&&(d==42||d==43))
        }
    }catch(e:Exception){false}
    private fun path(file:File):ByteArray{
        check(loaded){"TIFF okuma motoru bu cihazda kullanılamıyor."}
        require(file.isFile&&file.length() in 1L..209715200L){"TIFF dosyası geçersiz veya 200 MB sınırını aşıyor."}
        return file.absolutePath.toByteArray(Charsets.UTF_8)
    }
    fun writePage(file:File,append:Boolean,bitmap:Bitmap,dpiX:Float,dpiY:Float){
        check(loaded){"TIFF yazma motoru bu cihazda kullanılamıyor."}
        require(!append||file.isFile)
        val pixels=IntArray(bitmap.width*bitmap.height)
        bitmap.getPixels(pixels,0,bitmap.width,0,0,bitmap.width,bitmap.height)
        nativeWrite(file.absolutePath.toByteArray(Charsets.UTF_8),append,bitmap.width,bitmap.height,pixels,dpiX,dpiY)
    }
    fun count(file:File):Int=nativeCount(path(file)).also{require(it in 1..300)}
    fun decode(file:File,page:Int,maxSide:Int):Bitmap{
        val data=nativeDecode(path(file),page,maxSide.coerceIn(1,3600))
        require(data.size>=3&&data[0]>0&&data[1]>0&&data[0].toLong()*data[1]==data.size.toLong()-2)
        return Bitmap.createBitmap(data,2,data[0],data[0],data[1],Bitmap.Config.ARGB_8888)
    }
}
