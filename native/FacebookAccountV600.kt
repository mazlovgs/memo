import android.app.Activity
import android.content.Intent
import io.flutter.plugin.common.MethodChannel

/** Non-configured build: no Facebook SDK, no fake authentication. */
internal class FacebookAccountV600(private val activity:Activity){
    fun signIn(result:MethodChannel.Result){result.error("FACEBOOK_CONFIG","Facebook not configured",null)}
    fun clear(result:MethodChannel.Result){result.success(null)}
    fun onActivityResult(requestCode:Int,resultCode:Int,data:Intent?){}
}
