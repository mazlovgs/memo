import android.content.Context
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.Base64
import java.security.KeyStore
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

/** Device-bound encrypted auth session; never writes credentials as plaintext. */
class AccountVaultV58(context:Context, slot:String="session"){
    private val prefs=context.getSharedPreferences(if(slot=="session") "tospik_account_v58" else "tospik_photo_v591_"+slot,Context.MODE_PRIVATE)
    private val alias="tospik_account_session_v58"
    private fun store()=KeyStore.getInstance("AndroidKeyStore").apply{load(null)}
    private fun key():SecretKey{
        val existing=store().getKey(alias,null) as? SecretKey
        if(existing!=null)return existing
        return KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES,"AndroidKeyStore").apply{
            init(KeyGenParameterSpec.Builder(alias,KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT)
                .setBlockModes(KeyProperties.BLOCK_MODE_GCM).setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE).build())
        }.generateKey()
    }
    fun write(value:String){
        require(value.length<=2500000)
        val cipher=Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(Cipher.ENCRYPT_MODE,key())
        val data=cipher.doFinal(value.toByteArray(Charsets.UTF_8))
        check(prefs.edit().putString("iv",Base64.encodeToString(cipher.iv,Base64.NO_WRAP))
            .putString("data",Base64.encodeToString(data,Base64.NO_WRAP)).commit())
    }
    fun read():String?{
        val iv=prefs.getString("iv",null)?:return null
        val data=prefs.getString("data",null)?:return null
        return try{
            val cipher=Cipher.getInstance("AES/GCM/NoPadding")
            val secret=store().getKey(alias,null) as? SecretKey?:return null
            cipher.init(Cipher.DECRYPT_MODE,secret,GCMParameterSpec(128,Base64.decode(iv,Base64.NO_WRAP)))
            String(cipher.doFinal(Base64.decode(data,Base64.NO_WRAP)),Charsets.UTF_8)
        }catch(_:Exception){clear();null}
    }
    fun clear(){check(prefs.edit().clear().commit())}
}
