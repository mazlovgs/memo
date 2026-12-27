import android.app.Activity
import androidx.core.content.ContextCompat
import androidx.credentials.ClearCredentialStateRequest
import androidx.credentials.CredentialManager
import androidx.credentials.CredentialManagerCallback
import androidx.credentials.CustomCredential
import androidx.credentials.GetCredentialRequest
import androidx.credentials.GetCredentialResponse
import androidx.credentials.exceptions.ClearCredentialException
import androidx.credentials.exceptions.GetCredentialCancellationException
import androidx.credentials.exceptions.GetCredentialException
import com.google.android.libraries.identity.googleid.GetSignInWithGoogleOption
import com.google.android.libraries.identity.googleid.GoogleIdTokenCredential
import io.flutter.plugin.common.MethodChannel

/** Native Google account chooser; never logs or persists the Google token. */
internal class GoogleAccountV59(private val activity: Activity) {
    private val executor = ContextCompat.getMainExecutor(activity)
    private var active = false

    fun signIn(clientId: String, result: MethodChannel.Result) {
        if (active) { result.error("GOOGLE_BUSY", "Sign-in in progress", null); return }
        if (!clientId.matches(Regex("[A-Za-z0-9-]+\\.apps\\.googleusercontent\\.com"))) {
            result.error("GOOGLE_CONFIG", "Google client not configured", null); return
        }
        active = true
        try {
            val option = GetSignInWithGoogleOption.Builder(clientId).build()
            val request = GetCredentialRequest.Builder().addCredentialOption(option).build()
            CredentialManager.create(activity).getCredentialAsync(
                activity, request, null, executor,
                object : CredentialManagerCallback<GetCredentialResponse, GetCredentialException> {
                    override fun onResult(response: GetCredentialResponse) {
                        active = false
                        try {
                            val credential = response.credential
                            require(credential is CustomCredential &&
                                credential.type == GoogleIdTokenCredential.TYPE_GOOGLE_ID_TOKEN_CREDENTIAL)
                            val token = GoogleIdTokenCredential.createFrom(credential.data).idToken
                            require(token.isNotBlank())
                            result.success(token)
                        } catch (_: Exception) {
                            result.error("GOOGLE_RESPONSE", "Invalid Google credential", null)
                        }
                    }
                    override fun onError(e: GetCredentialException) {
                        active = false
                        if (e is GetCredentialCancellationException) result.success(null)
                        else result.error("GOOGLE_SIGN_IN", "Google sign-in unavailable", null)
                    }
                }
            )
        } catch (_: Exception) {
            active = false
            result.error("GOOGLE_SIGN_IN", "Google sign-in unavailable", null)
        }
    }

    fun clear(result: MethodChannel.Result) {
        try {
            CredentialManager.create(activity).clearCredentialStateAsync(
                ClearCredentialStateRequest(), null, executor,
                object : CredentialManagerCallback<Void?, ClearCredentialException> {
                    override fun onResult(response: Void?) { result.success(null) }
                    override fun onError(e: ClearCredentialException) { result.success(null) }
                }
            )
        } catch (_: Exception) { result.success(null) }
    }
}
