import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import java.io.File
import java.security.KeyStore
import java.util.UUID
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

/** User-managed signature images, encrypted on device with a non-exportable key. */
class SignatureVaultV671(private val context:Context) {
    private val dir=File(context.noBackupFilesDir,"signature_v671").apply{mkdirs()}
    private val alias="tospik.signature.v671"
    private fun key():SecretKey {
        val ks=KeyStore.getInstance("AndroidKeyStore").apply{load(null)}
        (ks.getKey(alias,null) as? SecretKey)?.let{return it}
        return KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES,"AndroidKeyStore").run{
            init(KeyGenParameterSpec.Builder(alias,KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT)
                .setBlockModes(KeyProperties.BLOCK_MODE_GCM).setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE).setKeySize(256).build())
            generateKey()
        }
    }
    private fun file(id:String):File {
        require(id.matches(Regex("[a-f0-9-]{36}")))
        return File(dir,id+".enc")
    }
    private fun temp():File=File(File(context.cacheDir,"signatures").apply{mkdirs()},"sig_"+UUID.randomUUID()+".png")
    fun list():List<Map<String,Any>> = (dir.listFiles()?:emptyArray<File>()).filter{it.extension=="enc"}.sortedByDescending{it.lastModified()}.map{mapOf("id" to it.nameWithoutExtension,"created" to it.lastModified())}
    fun store(path:String):String {
        require(list().size<50){"Signature collection is full."}
        val src=File(path);require(src.isFile&&src.length() in 1L..8_000_000L)
        val cipher=Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(Cipher.ENCRYPT_MODE,key())
        require(cipher.iv.size==12)
        val id=UUID.randomUUID().toString();val out=file(id);val partial=File(dir,id+".tmp")
        try{partial.writeBytes(cipher.iv+cipher.doFinal(src.readBytes()));check(partial.renameTo(out));return id}finally{partial.delete()}
    }
    fun use(id:String):String {
        val src=file(id);require(src.length() in 29L..8_000_028L)
        val data=src.readBytes();val cipher=Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(Cipher.DECRYPT_MODE,key(),GCMParameterSpec(128,data.copyOfRange(0,12)))
        val out=temp();try{out.writeBytes(cipher.doFinal(data.copyOfRange(12,data.size)));return out.absolutePath}catch(e:Exception){out.delete();throw e}
    }
    fun delete(id:String):Boolean=file(id).delete()
    /** Remove neutral light paper, preserving dark and colored ink. */
    fun transparent(path:String):String {
        val opts=BitmapFactory.Options().apply{inJustDecodeBounds=true}
        BitmapFactory.decodeFile(path,opts);require(opts.outWidth>0&&opts.outHeight>0)
        var sample=1
        while(maxOf(opts.outWidth,opts.outHeight)/sample>1600)sample*=2
        val source=BitmapFactory.decodeFile(path,BitmapFactory.Options().apply{inSampleSize=sample;inPreferredConfig=Bitmap.Config.ARGB_8888})?:error("Image unreadable")
        val dst=source.copy(Bitmap.Config.ARGB_8888,true)?:error("Image copy failed")
        try{
            val row=IntArray(dst.width)
            for(y in 0 until dst.height){
                dst.getPixels(row,0,dst.width,0,y,dst.width,1)
                for(x in row.indices){
                    val p=row[x];val r=(p shr 16)and 255;val g=(p shr 8)and 255;val b=p and 255
                    val low=minOf(r,g,b);val high=maxOf(r,g,b)
                    if(low>=190&&high-low<28){
                        val a=((p ushr 24)*(255-low)/65).coerceIn(0,255)
                        row[x]=(a shl 24)or(p and 0xffffff)
                    }
                }
                dst.setPixels(row,0,dst.width,0,y,dst.width,1)
            }
            val out=temp();try{out.outputStream().use{check(dst.compress(Bitmap.CompressFormat.PNG,100,it))};return out.absolutePath}catch(e:Exception){out.delete();throw e}
        }finally{dst.recycle();source.recycle()}
    }
}
