package android.graphics
class Bitmap(val width:Int,val height:Int){
    enum class Config { ARGB_8888 }
    var recycled=false;private set
    fun recycle(){check(!recycled);recycled=true}
    @Suppress("UNUSED_PARAMETER") fun copy(config:Config,mutable:Boolean):Bitmap?=Bitmap(width,height)
    @Suppress("UNUSED_PARAMETER") fun getPixels(pixels:IntArray,offset:Int,stride:Int,x:Int,y:Int,w:Int,h:Int){check(!recycled)}
    companion object{@Suppress("UNUSED_PARAMETER") fun createBitmap(pixels:IntArray,width:Int,height:Int,config:Config)=Bitmap(width,height)}
}
