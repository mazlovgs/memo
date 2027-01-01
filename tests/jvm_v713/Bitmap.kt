package android.graphics
class Bitmap(val width:Int,val height:Int){
    var recycled=false;private set
    fun recycle(){check(!recycled);recycled=true}
    @Suppress("UNUSED_PARAMETER") fun getPixels(pixels:IntArray,offset:Int,stride:Int,x:Int,y:Int,w:Int,h:Int){check(!recycled);pixels.fill(-1)}
    companion object{
        val created=mutableListOf<Bitmap>();var failNext=false
        @Suppress("UNUSED_PARAMETER") fun createScaledBitmap(src:Bitmap,w:Int,h:Int,filter:Boolean):Bitmap{
            check(!src.recycled)
            if(failNext){failNext=false;throw OutOfMemoryError("synthetic allocation failure")}
            if(src.width==w&&src.height==h)return src
            return Bitmap(w,h).also{created.add(it)}
        }
    }
}
