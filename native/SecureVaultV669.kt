import android.content.Context
import android.os.Build
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import org.json.JSONObject
import java.io.*
import java.security.KeyStore
import java.util.UUID
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

/** Android 11+ only. Auth-bound, non-exportable Keystore AES key.
 * Each bounded record is separately authenticated with file identity and ordinal.
 * The encrypted header binds original name and exact byte length. */
class SecureVaultV669(private val context:Context) {
    private val root=File(context.noBackupFilesDir,"vault_v669").apply{check(isDirectory||mkdirs())}
    private val alias="tospik_vault_v669_aes"
    private val maxBytes=209715200L
    private val chunk=65536
    private fun key():SecretKey{
        require(Build.VERSION.SDK_INT>=30){"Android 11+ required."}
        val ks=KeyStore.getInstance("AndroidKeyStore").apply{load(null)}
        (ks.getKey(alias,null) as? SecretKey)?.let{return it}
        // Never generate a replacement key for ciphertext whose key is missing.
        require(root.listFiles()?.none{it.isDirectory&&File(it,"meta").exists()}!=false){"Vault key is unavailable."}
        val generator=KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES,"AndroidKeyStore")
        val params=KeyGenParameterSpec.Builder(alias,KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT)
            .setKeySize(256).setBlockModes(KeyProperties.BLOCK_MODE_GCM).setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
            .setRandomizedEncryptionRequired(true).setUserAuthenticationRequired(true)
            .setUserAuthenticationParameters(60,KeyProperties.AUTH_BIOMETRIC_STRONG or KeyProperties.AUTH_DEVICE_CREDENTIAL)
            .build()
        generator.init(params);return generator.generateKey()
    }
    private fun aad(id:String,index:Int)=("TospikVault669:"+id+":"+index).toByteArray(Charsets.UTF_8)
    private fun writeRecord(out:DataOutputStream,key:SecretKey,id:String,index:Int,bytes:ByteArray){
        require(bytes.size<=chunk)
        val c=Cipher.getInstance("AES/GCM/NoPadding");c.init(Cipher.ENCRYPT_MODE,key)
        c.updateAAD(aad(id,index));val encrypted=c.doFinal(bytes)
        require(c.iv.size==12);out.write(c.iv);out.writeInt(encrypted.size);out.write(encrypted)
    }
    private fun readRecord(input:DataInputStream,key:SecretKey,id:String,index:Int):ByteArray{
        val iv=ByteArray(12);input.readFully(iv);val n=input.readInt();require(n in 16..chunk+16)
        val data=ByteArray(n);input.readFully(data)
        val c=Cipher.getInstance("AES/GCM/NoPadding");c.init(Cipher.DECRYPT_MODE,key,GCMParameterSpec(128,iv))
        c.updateAAD(aad(id,index));return c.doFinal(data)
    }
    private fun dir(id:String):File{
        require(id.matches(Regex("[a-f0-9-]{36}")));return File(root,id)
    }
    private fun header(d:File,k:SecretKey):JSONObject=DataInputStream(File(d,"meta").inputStream().buffered()).use{input->
        val value=JSONObject(readRecord(input,k,d.name,-1).toString(Charsets.UTF_8))
        check(input.read()==-1);value
    }
    fun list():List<Map<String,Any>>{
        val k=key()
        return root.listFiles()?.filter{it.isDirectory&&File(it,"meta").isFile}?.map{d->
            val h=header(d,k)
            mapOf("id" to d.name,"name" to h.getString("name"),"bytes" to h.getLong("size"))
        }?:emptyList()
    }
    fun add(path:String,name:String):List<Map<String,Any>>{
        val f=File(path);require(f.isFile&&f.length() in 1L..maxBytes&&f.extension.equals("pdf",true))
        val k=key();require((root.listFiles()?.count{it.isDirectory}?:0)<200)
        val id=UUID.randomUUID().toString();val d=dir(id);check(d.mkdir())
        try{
            val size=f.length();val safe=SmartRulesV669.cleanName(name.substringBeforeLast('.'))+".pdf"
            DataOutputStream(File(d,"data").outputStream().buffered()).use{out->
                f.inputStream().buffered().use{inp->
                    val buf=ByteArray(chunk);var remaining=size;var i=0
                    while(remaining>0){
                        val n=minOf(remaining,chunk.toLong()).toInt()
                        DataInputStream(inp).readFully(buf,0,n)
                        writeRecord(out,k,id,i++,if(n==buf.size)buf else buf.copyOf(n));remaining-=n
                    }
                    check(inp.read()==-1)
                }
            }
            val h=JSONObject().put("name",safe).put("size",size)
            DataOutputStream(File(d,"meta.tmp").outputStream().buffered()).use{writeRecord(it,k,id,-1,h.toString().toByteArray(Charsets.UTF_8))}
            check(File(d,"meta.tmp").renameTo(File(d,"meta")))
            return list()
        }catch(e:Exception){d.deleteRecursively();throw e}
    }
    fun export(id:String):String{
        val d=dir(id);val k=key();val h=header(d,k)
        var remaining=h.getLong("size");require(remaining in 1L..maxBytes)
        val safe=SmartRulesV669.cleanName(h.getString("name").substringBeforeLast('.'))+".pdf"
        val target=File(context.cacheDir,"exports/vault_"+UUID.randomUUID()).apply{check(mkdirs())}
        val out=File(target,safe)
        try{
            DataInputStream(File(d,"data").inputStream().buffered()).use{inp->
                out.outputStream().buffered().use{stream->
                    var i=0
                    while(remaining>0){
                        val record=readRecord(inp,k,id,i++)
                        val expected=minOf(remaining,chunk.toLong()).toInt()
                        check(record.size==expected);stream.write(record);remaining-=record.size
                    }
                    check(inp.read()==-1)
                }
            }
            check(out.length()==h.getLong("size"));return out.absolutePath
        }catch(e:Exception){target.deleteRecursively();throw e}
    }
    fun delete(id:String):List<Map<String,Any>>{
        val d=dir(id);header(d,key());check(d.deleteRecursively());return list()
    }
}
