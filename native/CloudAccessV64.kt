import android.app.Activity
import androidx.core.content.ContextCompat
import androidx.credentials.CredentialManager
import androidx.credentials.CredentialManagerCallback
import androidx.credentials.CustomCredential
import androidx.credentials.GetCredentialRequest
import androidx.credentials.GetCredentialResponse
import androidx.credentials.exceptions.GetCredentialCancellationException
import androidx.credentials.exceptions.GetCredentialException
import com.google.android.libraries.identity.googleid.GetSignInWithGoogleOption
import com.google.android.libraries.identity.googleid.GoogleIdTokenCredential
import android.accounts.Account
import android.accounts.AccountManager
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Color
import android.graphics.pdf.PdfRenderer
import android.os.ParcelFileDescriptor
import com.google.android.gms.common.AccountPicker
import java.io.ByteArrayOutputStream
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.util.Base64
import com.google.android.gms.auth.api.identity.AuthorizationRequest
import com.google.android.gms.auth.api.identity.Identity
import com.google.android.gms.common.api.Scope
import com.dropbox.core.DbxRequestConfig
import com.dropbox.core.android.Auth
import org.json.JSONObject
import org.json.JSONArray
import java.io.File
import java.net.HttpURLConnection
import java.net.URL
import java.net.URLEncoder
import java.security.MessageDigest
import java.security.SecureRandom
import java.util.UUID
import java.util.concurrent.Executors

/** Provider tokens never cross the Flutter bridge. HTTPS, public-client PKCE, device vault. */
class CloudAccessV64(private val activity:Activity){
    companion object { const val GOOGLE_REQUEST=6464; const val GOOGLE_PICK=6465 }
    private val worker=Executors.newSingleThreadExecutor()
    private val graph="https://graph.microsoft.com/v1.0"
    private val drive="https://www.googleapis.com/drive/v3"
    private val drop="https://api.dropboxapi.com/2"
    private val dbContent="https://content.dropboxapi.com/2"
    private val msBase="https://login.microsoftonline.com"
    private val googleScope="https://www.googleapis.com/auth/drive.file"
    private val googleWriteScope="https://www.googleapis.com/auth/drive"
    private val googleReadScope="https://www.googleapis.com/auth/drive.readonly"
    private fun config(name:String):String {
        // Manifest values are kept by AAPT/R8 even when dynamic resources are shrunk.
        @Suppress("DEPRECATION")
        val app=activity.packageManager.getApplicationInfo(activity.packageName,PackageManager.GET_META_DATA)
        val manifest=app.metaData?.getString(name).orEmpty().trim()
        if(manifest.isNotBlank())return manifest
        val id=activity.resources.getIdentifier(name,"string",activity.packageName)
        return if(id==0)"" else activity.getString(id).trim()
    }
    private val dbKey get()=config("tospik_dropbox_key")
    private val msId get()=config("tospik_microsoft_id")
    private fun provider(p:String):String {require(p in listOf("Google Drive","Dropbox","OneDrive","SharePoint"));return p}
    private fun vault(p:String)=AccountVaultV58(activity,"cloud_v64_"+p.replace(" ","_"))
    @Volatile private var waiting:String?=null
    private val providerErrors=java.util.concurrent.ConcurrentHashMap<String,String>()
    @Volatile private var requestingFullDrive=false
    @Volatile private var requestingWriteDrive=false
    private var state=""
    private var verifier=""
    private var redirect=""
    private val tokens=java.util.concurrent.ConcurrentHashMap<String,JSONObject>()
    private val profiles=java.util.concurrent.ConcurrentHashMap<String,JSONArray>()
    private val selected=ThreadLocal<String>()
    @Volatile private var reconnectId=""
    @Volatile private var authGeneration=0L
    private fun key(p:String,id:String=selected.get().orEmpty())=if(id.isBlank())p else "$p/$id"
    private fun accountVault(p:String,id:String)=if(id.isBlank())vault(p) else AccountVaultV58(activity,"cloud_v662_"+hash(key(p,id)))
    private fun registry(p:String)=AccountVaultV58(activity,"cloud_v662_registry_"+p.replace(" ","_"))
    private fun hash(value:String)=MessageDigest.getInstance("SHA-256").digest(value.toByteArray()).joinToString(""){ "%02x".format(it.toInt() and 255) }
    @Synchronized private fun rows(p:String):JSONArray=profiles[p]?:try{JSONArray(registry(p).read()?:"[]").also{profiles[p]=it}}catch(_:Exception){JSONArray().also{profiles[p]=it}}
    @Synchronized private fun updateRows(p:String,list:List<JSONObject>){
        val a=JSONArray();list.forEach{a.put(it)}
        registry(p).write(a.toString());profiles[p]=a
    }
    private fun saved(p:String,id:String=selected.get().orEmpty()):JSONObject?=tokens[key(p,id)]?:try{accountVault(p,id).read()?.let{JSONObject(it).also{value->tokens[key(p,id)]=value}}}catch(_:Exception){null}
    private fun store(p:String,t:JSONObject,id:String=selected.get().orEmpty()){
        accountVault(p,id).write(t.toString());tokens[key(p,id)]=t
    }
    fun <T> withAccount(p:String,id:String,action:()->T):T{
        provider(p);if(id.isNotBlank())require(array(rows(p)).any{it.optString("id")==id}){"Hesap bulunamadı."}
        selected.set(id);return try{action()}finally{selected.remove()}
    }
    private fun fail(message:String){waiting?.let{providerErrors[it]=message};waiting=null;state="";verifier=""}
    fun status(p:String,id:String=""):Map<String,Any?>{
        provider(p)
        val actual=if(id.isBlank())array(rows(p)).firstOrNull()?.optString("id").orEmpty() else id
        val t=saved(p,actual)
        return mapOf("connected" to (t?.let{p!="Google Drive"||it.optLong("expires")>System.currentTimeMillis()}==true),"pending" to (waiting==p),"error" to providerErrors[p],"fullRead" to (p=="Google Drive"&&t?.optBoolean("full_read")==true),"configured" to when(p){"Dropbox"->dbKey.isNotBlank();"OneDrive","SharePoint"->msId.isNotBlank();else->true},"accounts" to accountCards(p))
    }
    private fun accountCards(p:String):List<Map<String,Any?>> = array(rows(p)).map{r->
        val id=r.optString("id");val t=saved(p,id)
        mapOf("id" to id,"name" to r.optString("name"),"email" to r.optString("email"),"photo" to r.optString("photo"),"used" to r.optLong("used",-1),"total" to r.optLong("total",-1),"connected" to (t!=null),"expired" to (p=="Google Drive"&&(t?.optLong("expires")?:0)<System.currentTimeMillis()),"fullRead" to (t?.optBoolean("full_read")==true),"fullWrite" to (t?.optBoolean("full_write")==true))
    }
    fun accounts(p:String):List<Map<String,Any?>>{
        provider(p)
        // Migrate only after a provider returns the actual account identity.
        val legacy=saved(p,"")
        if(legacy!=null&&array(rows(p)).isEmpty()){
            try{withAccount(p,""){val info=identity(p,access(p));saveIdentity(p,saved(p,"")?:legacy,info)};tokens.remove(p);vault(p).clear()}catch(_:Exception){}
        }
        return accountCards(p)
    }
    private fun identity(p:String,token:String):Map<String,Any?>{
        return when(p){
            "Google Drive"->{val a=request("$drive/about?fields=user,storageQuota","GET",token);val u=a.optJSONObject("user")?:JSONObject();val q=a.optJSONObject("storageQuota")?:JSONObject()
                mapOf("providerId" to u.optString("permissionId").ifBlank{u.optString("emailAddress")},"name" to u.optString("displayName"),"email" to u.optString("emailAddress"),"photo" to u.optString("photoLink"),"used" to q.optLong("usage",-1),"total" to q.optLong("limit",-1))}
            "Dropbox"->{val a=request("$drop/users/get_current_account","POST",token,"null".toByteArray(),"application/json");val q=try{request("$drop/users/get_space_usage","POST",token,"null".toByteArray(),"application/json")}catch(_:Exception){JSONObject()}
                mapOf("providerId" to a.optString("account_id"),"name" to a.optJSONObject("name")?.optString("display_name"),"email" to a.optString("email"),"photo" to a.optString("profile_photo_url"),"used" to q.optLong("used",-1),"total" to (q.optJSONObject("allocation")?.optLong("allocated",-1)?:-1))}
            else->{val a=request("$graph/me?\$select=id,displayName,mail,userPrincipalName","GET",token);val d=if(p=="OneDrive")try{request("$graph/me/drive?\$select=quota","GET",token).optJSONObject("quota")}catch(_:Exception){null}else null
                mapOf("providerId" to a.optString("id"),"name" to a.optString("displayName"),"email" to a.optString("mail").ifBlank{a.optString("userPrincipalName")},"photo" to "","used" to (d?.optLong("used",-1)?:-1),"total" to (d?.optLong("total",-1)?:-1))}
        }
    }
    @Synchronized private fun saveIdentity(p:String,t:JSONObject,info:Map<String,Any?>):String{
        val identity=info["providerId"]?.toString().orEmpty();require(identity.isNotBlank()){"Sağlayıcı hesap kimliği alınamadı."}
        val id=hash(identity).take(32)
        val previous=saved(p,id)
        if(t.optString("refresh_token").isBlank()&&previous!=null&&previous.optString("refresh_token").isNotBlank())t.put("refresh_token",previous.optString("refresh_token"))
        store(p,t,id)
        val row=JSONObject(info.filterKeys{it!="providerId"}).put("id",id)
        updateRows(p,array(rows(p)).filter{it.optString("id")!=id}+row)
        return id
    }
    private fun finishConnection(p:String,t:JSONObject){
        val generation=authGeneration
        worker.execute{
            try{
                val info=identity(p,t.getString("access_token"))
                if(waiting!=p||generation!=authGeneration)return@execute
                if(p=="Google Drive"&&reconnectId.isNotBlank()&&hash(info["providerId"]?.toString().orEmpty()).take(32)!=reconnectId){fail("Farklı Google hesabı seçildi. Mevcut bağlantı korundu.");return@execute}
                saveIdentity(p,t,info)
                if(p=="Google Drive"&&!t.optBoolean("full_read"))providerErrors[p]="Tam arşiv okuma izni verilmedi. Sınırlı erişim kullanılabilir." else providerErrors.remove(p)
                waiting=null;reconnectId=""
            }catch(_:Exception){if(waiting==p&&generation==authGeneration)fail("Hesap bilgileri alınamadı. Yeniden deneyin.")}
        }
    }
    private fun random():String=ByteArray(32).also{SecureRandom().nextBytes(it)}.let{Base64.encodeToString(it,Base64.URL_SAFE or Base64.NO_WRAP or Base64.NO_PADDING)}
    private fun q(s:String)=URLEncoder.encode(s,"UTF-8").replace("+","%20")
    private fun form(m:Map<String,String>)=m.entries.joinToString("&"){q(it.key)+"="+q(it.value)}
    private fun microsoftRedirect():String {
        val pm=activity.packageManager
        @Suppress("DEPRECATION")
        val bytes=if(Build.VERSION.SDK_INT>=28)pm.getPackageInfo(activity.packageName,PackageManager.GET_SIGNING_CERTIFICATES).signingInfo!!.apkContentsSigners.first().toByteArray()
        else pm.getPackageInfo(activity.packageName,PackageManager.GET_SIGNATURES).signatures!!.first().toByteArray()
        val signature=Base64.encodeToString(MessageDigest.getInstance("SHA-1").digest(bytes),Base64.NO_WRAP)
        return "msauth://"+activity.packageName+"/"+Uri.encode(signature)
    }
    fun connect(p:String,fullRead:Boolean=true,accountId:String="",fullWrite:Boolean=false,clientId:String=""){
        provider(p);require(waiting==null){"Başka bir hesap bağlantısı sürüyor."}
        authGeneration++;providerErrors.remove(p);waiting=p;requestingFullDrive=p=="Google Drive"&&fullRead;reconnectId=accountId
        requestingWriteDrive=p=="Google Drive"&&(fullWrite||(accountId.isNotBlank()&&saved(p,accountId)?.optBoolean("full_write")==true))
        try{
            when(p){
                "Google Drive"->{
                    val email=array(rows(p)).firstOrNull{it.optString("id")==accountId}?.optString("email").orEmpty()
                    if(email.isNotBlank())authorizeGoogle(email)
                    else chooseGoogleAccount(clientId)
                }
                "Dropbox"->{
                    require(dbKey.isNotBlank()){"Dropbox uygulama anahtarı yapılandırılmadı."}
                    Auth.startOAuth2PKCE(activity,dbKey,DbxRequestConfig("TospikPDF"),
                        listOf("account_info.read","files.metadata.read","files.content.read","files.content.write"))
                }
                else->{
                    require(msId.isNotBlank()){"Microsoft istemci kimliği yapılandırılmadı."}
                    redirect=microsoftRedirect();state=random();verifier=random()
                    val challenge=Base64.encodeToString(MessageDigest.getInstance("SHA-256").digest(verifier.toByteArray()),Base64.URL_SAFE or Base64.NO_WRAP or Base64.NO_PADDING)
                    val tenant=if(p=="SharePoint")"organizations" else "common"
                    val scope=if(p=="SharePoint")"User.Read Files.ReadWrite Sites.Read.All offline_access" else "User.Read Files.ReadWrite offline_access"
                    val url="$msBase/$tenant/oauth2/v2.0/authorize?"+form(mapOf("client_id" to msId,"response_type" to "code","redirect_uri" to redirect,"scope" to scope,"state" to state,"code_challenge" to challenge,"code_challenge_method" to "S256","prompt" to "select_account"))
                    activity.startActivity(Intent(Intent.ACTION_VIEW,Uri.parse(url)))
                }
            }
        }catch(e:Exception){fail(e.message?:"Bağlantı başlatılamadı.")}
    }
    private fun chooseGoogleAccount(clientId:String){
        val generation=authGeneration
        fun fallback(){
            if(waiting!="Google Drive"||generation!=authGeneration)return
            try{activity.startActivityForResult(AccountPicker.newChooseAccountIntent(AccountPicker.AccountChooserOptions.Builder()
                .setAllowableAccountsTypes(listOf("com.google")).setAlwaysShowAccountPicker(true).build()),GOOGLE_PICK)}
            catch(_:Exception){fail("Google hesap seçici açılamadı.")}
        }
        if(!clientId.endsWith(".apps.googleusercontent.com")){fallback();return}
        try{
            val request=GetCredentialRequest.Builder().addCredentialOption(GetSignInWithGoogleOption.Builder(clientId).build()).build()
            CredentialManager.create(activity).getCredentialAsync(activity,request,null,ContextCompat.getMainExecutor(activity),
                object:CredentialManagerCallback<GetCredentialResponse,GetCredentialException>{
                    override fun onResult(response:GetCredentialResponse){
                        if(waiting!="Google Drive"||generation!=authGeneration)return
                        try{
                            val credential=response.credential
                            require(credential is CustomCredential && credential.type==GoogleIdTokenCredential.TYPE_GOOGLE_ID_TOKEN_CREDENTIAL)
                            val email=GoogleIdTokenCredential.createFrom(credential.data).id
                            require(email.isNotBlank())
                            authorizeGoogle(email)
                        }catch(_:Exception){fallback()}
                    }
                    override fun onError(e:GetCredentialException){
                        if(waiting!="Google Drive"||generation!=authGeneration)return
                        if(e is GetCredentialCancellationException)fail("Google hesap seçimi iptal edildi.") else fallback()
                    }
                })
        }catch(_:Exception){fallback()}
    }
    private fun authorizeGoogle(email:String){
        val generation=authGeneration
        val request=AuthorizationRequest.builder().setAccount(Account(email,"com.google"))
            .setRequestedScopes(if(requestingWriteDrive)listOf(Scope(googleWriteScope)) else if(requestingFullDrive)listOf(Scope(googleScope),Scope(googleReadScope))else listOf(Scope(googleScope))).build()
        Identity.getAuthorizationClient(activity).authorize(request).addOnSuccessListener{r->
            try{if(waiting!="Google Drive"||generation!=authGeneration)return@addOnSuccessListener
                if(r.hasResolution())activity.startIntentSenderForResult(r.pendingIntent!!.intentSender,GOOGLE_REQUEST,null,0,0,0)
                else googleToken(r.accessToken,r.grantedScopes)
            }catch(_:Exception){fail("Google Drive yetkilendirmesi açılamadı.")}
        }.addOnFailureListener{if(waiting=="Google Drive"&&generation==authGeneration)fail("Google Drive bağlantısı kurulamadı. OAuth kaydı ve APK imzasını kontrol edin.")}
    }
    private fun googleToken(token:String?,scopes:List<String>){
        if(waiting!="Google Drive")return
        if(token.isNullOrBlank()||(!scopes.contains(googleScope)&&!scopes.contains(googleReadScope)&&!scopes.contains(googleWriteScope))){fail("Drive dosya izni verilmedi.");return}
        if(requestingWriteDrive&&!scopes.contains(googleWriteScope)){fail("Düzenleme izni verilmedi. Mevcut okuma bağlantısı korundu.");return}
        finishConnection("Google Drive",JSONObject().put("access_token",token).put("full_read",scopes.contains(googleReadScope)||scopes.contains(googleWriteScope)).put("full_write",scopes.contains(googleWriteScope)).put("expires",System.currentTimeMillis()+3300000))
    }
    fun onActivityResult(request:Int,result:Int,data:Intent?):Boolean{
        if(request!=GOOGLE_REQUEST&&request!=GOOGLE_PICK)return false
        if(waiting!="Google Drive")return true
        try{
            require(result==Activity.RESULT_OK&&data!=null)
            if(request==GOOGLE_PICK){val email=data!!.getStringExtra(AccountManager.KEY_ACCOUNT_NAME).orEmpty();require(email.isNotBlank());authorizeGoogle(email)}
            else{val r=Identity.getAuthorizationClient(activity).getAuthorizationResultFromIntent(data);googleToken(r.accessToken,r.grantedScopes)}
        }catch(_:Exception){fail("Google Drive bağlantısı iptal edildi veya izin verilmedi.")}
        return true
    }
    fun onResume(){
        if(waiting!="Dropbox")return
        val credential=Auth.getDbxCredential() ?: return
        try{
            val obj=JSONObject().put("access_token",credential.accessToken)
                .put("refresh_token",credential.refreshToken).put("expires",credential.expiresAt ?: (System.currentTimeMillis()+2*3600000L))
            finishConnection("Dropbox",obj)
        }catch(_:Exception){fail("Dropbox hesabı kaydedilemedi.")}
    }
    fun onRedirect(uri:Uri?):Boolean{
        if(uri?.scheme!="msauth"||uri.host!=activity.packageName)return false
        val p=waiting
        if(p!="OneDrive"&&p!="SharePoint")return true
        if(uri.path!=Uri.parse(redirect).path||uri.getQueryParameter("state")!=state){fail("Microsoft güvenlik doğrulaması başarısız.");return true}
        val code=uri.getQueryParameter("code")
        if(code.isNullOrBlank()){fail("Microsoft bağlantısı iptal edildi veya izin verilmedi.");return true}
        val generation=authGeneration;val proof=verifier;val callback=redirect;val tenant=if(p=="SharePoint")"organizations" else "common"
        state="";verifier=""
        worker.execute{
            try{
                val t=tokenRequest("$msBase/$tenant/oauth2/v2.0/token",mapOf("client_id" to msId,"grant_type" to "authorization_code","code" to code,"redirect_uri" to callback,"code_verifier" to proof))
                if(waiting==p&&generation==authGeneration)finishConnection(p,t)
            }catch(_:Exception){if(waiting==p&&generation==authGeneration)fail("Microsoft giriş bilgisi doğrulanamadı. Uygulama kimliği, yönlendirme URI ve izinleri kontrol edin.")}
        }
        return true
    }
    fun cancel(p:String){if(waiting==p){authGeneration++;waiting=null;state="";verifier="";providerErrors.remove(p)}}
    fun disconnect(p:String){
        provider(p);cancel(p);val id=selected.get().orEmpty();tokens.remove(key(p,id));accountVault(p,id).clear()
        if(id.isNotBlank())updateRows(p,array(rows(p)).filter{it.optString("id")!=id})
        File(activity.cacheDir,"cloud_thumb_v662").deleteRecursively()
        providerErrors.remove(p)
    }
    private fun tokenRequest(url:String,values:Map<String,String>):JSONObject{
        val obj=request(url,"POST",null,form(values).toByteArray(),"application/x-www-form-urlencoded")
        require(obj.optString("access_token").isNotBlank()){"Yetkilendirme yanıtı geçersiz."}
        obj.put("expires",System.currentTimeMillis()+obj.optLong("expires_in",3600)*1000)
        return obj
    }
    private val refreshLock=Any()
    private fun access(p:String):String=synchronized(refreshLock){
        val t=saved(p)?:error("Önce hesabınızı bağlayın.")
        if(t.optLong("expires")>System.currentTimeMillis()+30000)return@synchronized t.getString("access_token")
        val refresh=t.optString("refresh_token").takeIf{it.isNotBlank()&&it!="null"}?:error("Oturum süresi doldu. Hesabı yeniden bağlayın.")
        val endpoint=if(p=="Dropbox")"https://api.dropboxapi.com/oauth2/token" else "$msBase/"+(if(p=="SharePoint")"organizations" else "common")+"/oauth2/v2.0/token"
        val obj=tokenRequest(endpoint,mapOf("client_id" to if(p=="Dropbox")dbKey else msId,"grant_type" to "refresh_token","refresh_token" to refresh))
        if(obj.optString("refresh_token").isBlank())obj.put("refresh_token",refresh)
        synchronized(this){val id=selected.get().orEmpty();require(id.isBlank()||array(rows(p)).any{it.optString("id")==id}){"Hesap kaldırıldı."};store(p,obj)};obj.getString("access_token")
    }
    private fun connection(url:String,method:String,token:String?,type:String?=null):HttpURLConnection{
        val u=URL(url);require(u.protocol=="https"&&u.host in setOf("www.googleapis.com","graph.microsoft.com","login.microsoftonline.com","api.dropboxapi.com","content.dropboxapi.com")){"Güvenli olmayan bağlantı."}
        return (u.openConnection() as HttpURLConnection).apply{
            connectTimeout=20000;readTimeout=60000;instanceFollowRedirects=false;requestMethod=method
            if(token!=null)setRequestProperty("Authorization","Bearer $token")
            if(type!=null)setRequestProperty("Content-Type",type)
        }
    }
    private fun checked(c:HttpURLConnection){
        val status=c.responseCode
        if(status !in 200..299){
            val reason=try{c.errorStream?.bufferedReader()?.use{reader->
                val buf=CharArray(8192);val n=reader.read(buf)
                if(n>0)JSONObject(String(buf,0,n)).optJSONObject("error")?.optJSONArray("errors")?.optJSONObject(0)?.optString("reason").orEmpty() else ""
            }.orEmpty()}catch(_:Exception){""}
            error(when(status){
                401->"Oturum geçersiz. Hesabı yeniden bağlayın."
                403->when(reason){"appNotAuthorizedToFile","insufficientPermissions"->"DRIVE_WRITE_SCOPE_REQUIRED";"insufficientFilePermissions","fileOwnerNotMemberOfTeamDrive"->"DRIVE_ITEM_PERMISSION_DENIED";"rateLimitExceeded","userRateLimitExceeded"->"Sağlayıcı kullanım sınırı. Biraz sonra tekrar deneyin.";else->"Sağlayıcı izni eksik veya erişim sınırlandırılmış."}
                429->"Sağlayıcı kullanım sınırı. Biraz sonra tekrar deneyin."
                else->"Bulut işlemi başarısız (HTTP $status)."
            })
        }
    }
    private fun request(url:String,method:String,token:String?,body:ByteArray?=null,type:String?=null):JSONObject{
        val c=connection(url,method,token,type)
        try{
            if(body!=null){c.doOutput=true;c.setFixedLengthStreamingMode(body.size);c.outputStream.use{it.write(body)}}
            checked(c)
            return if(c.responseCode==204||c.responseCode==202)JSONObject() else JSONObject(c.inputStream.bufferedReader().use{it.readText()}.ifBlank{"{}"})
        }finally{c.disconnect()}
    }
    private fun get(url:String,p:String)=request(url,"GET",access(p))
    private fun post(url:String,p:String,body:JSONObject?=null)=request(url,"POST",access(p),(body?.toString()?:"null").toByteArray(),"application/json")
    private fun array(a:JSONArray?):List<JSONObject> = if(a==null)emptyList() else (0 until a.length()).mapNotNull{a.optJSONObject(it)}
    fun account(p:String):Map<String,Any?>{
        provider(p);val info=identity(p,access(p));val id=selected.get().orEmpty()
        if(id.isNotBlank()){val row=JSONObject(info.filterKeys{it!="providerId"}).put("id",id)
            updateRows(p,array(rows(p)).map{if(it.optString("id")==id)row else it})}
        return info
    }
    private fun directory(p:String,site:String):String{
        if(p!="SharePoint")return "$graph/me/drive"
        if(site.startsWith("drive:"))return "$graph/drives/${q(site.removePrefix("drive:"))}"
        if(site.startsWith("site:"))return "$graph/sites/${q(site.removePrefix("site:"))}/drive"
        val u=Uri.parse(site);require(u.scheme=="https"&&u.host?.endsWith(".sharepoint.com")==true){"SharePoint kuruluş site adresini girin."}
        val path=u.path?.trimEnd('/')?.ifBlank{"/"}?: "/"
        val parts=path.split('/').joinToString("/"){q(it)}
        val s=get("$graph/sites/${u.host}:$parts",p)
        return "$graph/sites/${q(s.getString("id"))}/drive"
    }
    private fun item(id:String,name:String,folder:Boolean,size:Long,downloadable:Boolean=true,modified:String="",mime:String="",shared:Boolean=false,kind:String="",thumbnail:String="")=mapOf("id" to id,"name" to name,"folder" to folder,"size" to size,"downloadable" to downloadable,"modified" to modified,"mime" to mime,"shared" to shared,"kind" to kind,"thumbnail" to thumbnail)
    fun list(p:String,folder:String,site:String,cursor:String=""):Map<String,Any>{
        provider(p);val result=mutableListOf<Map<String,Any>>();var next=""
        when(p){
            "Google Drive"->{
                if(cursor.isBlank()&&folder.isBlank()&&saved(p)?.optBoolean("full_read")==true)result.add(item("shared_with_me","Benimle paylaşılanlar",true,-1,kind="virtual"))
                val parent=folder.replace("'","").replace("\\","")
                val query=when(parent){"shared_with_me"->"sharedWithMe and trashed=false";""->if(saved(p)?.optBoolean("full_read")==true)"'root' in parents and trashed=false" else "trashed=false";else->"'$parent' in parents and trashed=false"}
                val url="$drive/files?"+form(mapOf("q" to query,"fields" to "nextPageToken,files(id,name,mimeType,size,modifiedTime,shared,thumbnailLink,isAppAuthorized,capabilities(canDownload,canRename,canTrash,canCopy,canMoveItemWithinDrive))","pageSize" to "100","pageToken" to cursor).filterValues{it.isNotBlank()})
                val a=get(url,p)
                for(f in array(a.optJSONArray("files"))){
                    val mime=f.optString("mimeType")
                    val exportable=mime in setOf("application/vnd.google-apps.document","application/vnd.google-apps.spreadsheet","application/vnd.google-apps.presentation")
                    val downloadable=f.optJSONObject("capabilities")?.optBoolean("canDownload",true)!=false&&(!mime.startsWith("application/vnd.google-apps.")||exportable)
                    result.add(item(f.getString("id"),f.optString("name"),mime=="application/vnd.google-apps.folder",f.optLong("size",-1),downloadable,f.optString("modifiedTime"),mime,f.optBoolean("shared"),thumbnail=f.optString("thumbnailLink"))+mapOf("appAuthorized" to f.optBoolean("isAppAuthorized",false),"canRename" to (f.optJSONObject("capabilities")?.optBoolean("canRename",false)==true),"canTrash" to (f.optJSONObject("capabilities")?.optBoolean("canTrash",false)==true),"canCopy" to (f.optJSONObject("capabilities")?.optBoolean("canCopy",false)==true),"canMove" to (f.optJSONObject("capabilities")?.optBoolean("canMoveItemWithinDrive",false)==true)))
                }
                next=a.optString("nextPageToken")
            }
            "Dropbox"->{
                val a=if(cursor.isBlank())post("$drop/files/list_folder",p,JSONObject().put("path",folder).put("limit",100))else post("$drop/files/list_folder/continue",p,JSONObject().put("cursor",cursor))
                for(f in array(a.optJSONArray("entries"))){val tag=f.optString(".tag");if(tag=="file"||tag=="folder")result.add(item(f.optString("path_lower"),f.optString("name"),tag=="folder",f.optLong("size",-1),true,f.optString("server_modified"),shared=f.has("sharing_info")))}
                if(a.optBoolean("has_more"))next=a.optString("cursor")
            }
            else->{
                val sites=p=="SharePoint"&&site.isBlank()
                val libraries=p=="SharePoint"&&site.startsWith("site:")&&folder.isBlank()
                val initial=when{
                    sites->"$graph/sites?search=*"
                    libraries->"$graph/sites/${q(site.removePrefix("site:"))}/drives"
                    else->{val base=directory(p,site);if(folder.isBlank())"$base/root/children" else "$base/items/${q(folder)}/children"}
                }
                val url=if(cursor.isBlank())initial else cursor.also{require(it.startsWith(graph+"/"))}
                val a=get(url,p)
                for(f in array(a.optJSONArray("value"))){
                    if(sites)result.add(item("site:"+f.getString("id"),f.optString("displayName").ifBlank{f.optString("name")},true,-1,kind="site"))
                    else if(libraries)result.add(item("drive:"+f.getString("id"),f.optString("name"),true,-1,kind="drive"))
                    else result.add(item(f.getString("id"),f.optString("name"),f.has("folder"),f.optLong("size",-1),true,f.optString("lastModifiedDateTime"),f.optJSONObject("file")?.optString("mimeType").orEmpty(),f.has("shared")))
                }
                next=a.optString("@odata.nextLink").takeIf{it.startsWith(graph+"/")}.orEmpty()
            }
        }
        return mapOf("items" to result.map{it+("favorite" to isFavorite(p,it["id"].toString()))},"more" to next.isNotBlank(),"cursor" to next)
    }
    private fun dropHeader(value:JSONObject):String=buildString{
        for(ch in value.toString())if(ch.code>127)append("\\u"+ch.code.toString(16).padStart(4,'0')) else append(ch)
    }
    private fun clean(name:String)=name.substringAfterLast('/').substringAfterLast('\\').replace(Regex("[\\u0000-\\u001f]"),"_").take(160).ifBlank{"Belge"}
    private fun copyBounded(c:HttpURLConnection,file:File){
        checked(c);require(c.contentLengthLong<=200L*1024*1024){"Dosya 200 MB sınırını aşıyor."}
        c.inputStream.use{input->file.outputStream().use{out->val b=ByteArray(65536);var total=0L;while(true){val n=input.read(b);if(n<0)break;total+=n;require(total<=200L*1024*1024){"Dosya 200 MB sınırını aşıyor."};out.write(b,0,n)}}}
    }
    fun download(p:String,id:String,name:String,site:String):String{
        provider(p);val cloudRoot=File(activity.cacheDir,"cloud_v64").apply{mkdirs()};pruneCache(cloudRoot,300L*1024*1024);val dir=File(cloudRoot,UUID.randomUUID().toString()).apply{mkdirs()}
        val mime=if(p=="Google Drive")get("$drive/files/${q(id)}?fields=mimeType",p).optString("mimeType") else ""
        val exportPdf=mime in setOf("application/vnd.google-apps.document","application/vnd.google-apps.spreadsheet","application/vnd.google-apps.presentation")
        val out=File(dir,clean(if(exportPdf&&!name.endsWith(".pdf",true))name+".pdf" else name));require(out.canonicalFile.parentFile==dir.canonicalFile&&out.name!="."&&out.name!="..")
        val c=when(p){
            "Dropbox"->connection("$dbContent/files/download","POST",access(p)).apply{setRequestProperty("Dropbox-API-Arg",dropHeader(JSONObject().put("path",id)));doOutput=true;setFixedLengthStreamingMode(0);outputStream.close()}
            "Google Drive"->connection(if(exportPdf)"$drive/files/${q(id)}/export?mimeType=application%2Fpdf" else "$drive/files/${q(id)}?alt=media","GET",access(p))
            else->connection("${directory(p,site)}/items/${q(id)}/content","GET",access(p))
        }
        try{
            if(c.responseCode in 300..399&&p in listOf("OneDrive","SharePoint")){
                val u=URL(c.getHeaderField("Location")?:error("Dosya indirme adresi bulunamadı."));require(u.protocol=="https"&&u.userInfo==null)
                val temp=u.openConnection() as HttpURLConnection
                try{temp.instanceFollowRedirects=false;temp.connectTimeout=20000;temp.readTimeout=60000;copyBounded(temp,out)}finally{temp.disconnect()}
            }else copyBounded(c,out)
            require(out.length()>0){"Boş dosya."};return out.absolutePath
        }catch(e:Exception){dir.deleteRecursively();throw e}finally{c.disconnect()}
    }
    private fun pruneCache(root:File,limit:Long){
        val files=root.walkTopDown().filter{it.isFile}.sortedBy{it.lastModified()}.toList()
        var bytes=files.sumOf{it.length()}
        for(f in files){if(bytes<=limit&&System.currentTimeMillis()-f.lastModified()<3L*86400000)break;val n=f.length();if(f.delete())bytes-=n}
    }
    private fun small(c:HttpURLConnection,limit:Int=2*1024*1024):ByteArray{
        try{
            if(c.responseCode in 300..399){
                // Signed provider content URL; never forward bearer tokens to the CDN.
                val url=URL(c.getHeaderField("Location")?:error("Önizleme adresi yok."))
                require(url.protocol=="https"&&url.userInfo==null)
                val redirect=url.openConnection() as HttpURLConnection
                redirect.instanceFollowRedirects=false;redirect.connectTimeout=10000;redirect.readTimeout=15000
                try{checked(redirect);return readSmall(redirect,limit)}finally{redirect.disconnect()}
            }
            checked(c);return readSmall(c,limit)
        }finally{c.disconnect()}
    }
    private fun readSmall(c:HttpURLConnection,limit:Int):ByteArray{
        require(c.contentLengthLong<=limit)
        return c.inputStream.use{input->ByteArrayOutputStream().use{out->val buf=ByteArray(8192);while(true){val n=input.read(buf);if(n<0)break;require(out.size()+n<=limit);out.write(buf,0,n)};out.toByteArray()}}
    }
    private fun scaledImage(file:File,maxSide:Int=320):Bitmap?{
        val bounds=BitmapFactory.Options().apply{inJustDecodeBounds=true};BitmapFactory.decodeFile(file.path,bounds)
        if(bounds.outWidth<=0||bounds.outHeight<=0)return null
        var sample=1;while(maxOf(bounds.outWidth,bounds.outHeight)/sample>maxSide*2)sample*=2
        val b=BitmapFactory.decodeFile(file.path,BitmapFactory.Options().apply{inSampleSize=sample})?:return null
        val ratio=minOf(1f,maxSide.toFloat()/maxOf(b.width,b.height))
        if(ratio>=1f)return b
        return Bitmap.createScaledBitmap(b,(b.width*ratio).toInt().coerceAtLeast(1),(b.height*ratio).toInt().coerceAtLeast(1),true).also{if(it!==b)b.recycle()}
    }
    private fun pdfFirst(file:File):Bitmap?=ParcelFileDescriptor.open(file,ParcelFileDescriptor.MODE_READ_ONLY).use{fd->
        PdfRenderer(fd).use{r->if(r.pageCount==0)null else r.openPage(0).use{page->
            val scale=320f/maxOf(page.width,page.height);val b=Bitmap.createBitmap((page.width*scale).toInt().coerceAtLeast(1),(page.height*scale).toInt().coerceAtLeast(1),Bitmap.Config.ARGB_8888)
            b.eraseColor(Color.WHITE);page.render(b,null,null,PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY);b
        }}
    }
    fun thumbnail(p:String,id:String,name:String,site:String,modified:String,bytes:Long,mime:String,remote:String):ByteArray?{
        provider(p)
        val lower=name.lowercase();val pdf=lower.endsWith(".pdf")||mime=="application/pdf"||mime in setOf("application/vnd.google-apps.document","application/vnd.google-apps.spreadsheet","application/vnd.google-apps.presentation")
        val image=mime.startsWith("image/")||Regex("\\.(jpg|jpeg|png|webp|gif|bmp|heic|tiff)$").containsMatchIn(lower)
        if(!pdf&&!image)return null
        val dir=File(activity.cacheDir,"cloud_thumb_v662").apply{mkdirs()}
        val cache=File(dir,hash(key(p)+"|"+site+"|"+id+"|"+modified+"|"+bytes)+".jpg")
        if(cache.isFile&&cache.length() in 1L..2097152L){cache.setLastModified(System.currentTimeMillis());return cache.readBytes()}
        var raw:ByteArray?=null
        try{
            raw=when(p){
                "Dropbox"->small(connection("$dbContent/files/get_thumbnail_v2","POST",access(p)).apply{
                    setRequestProperty("Dropbox-API-Arg",dropHeader(JSONObject().put("resource",JSONObject().put(".tag","path").put("path",id)).put("format","jpeg").put("size","w256h256").put("mode","fit")))
                    doOutput=true;setFixedLengthStreamingMode(0);outputStream.close()
                })
                "Google Drive"->{
                    val trusted=get("$drive/files/${q(id)}?fields=thumbnailLink",p).optString("thumbnailLink");val url=URL(trusted);require(url.protocol=="https"&&url.userInfo==null&&(url.host=="lh3.googleusercontent.com"||url.host=="drive.google.com"||url.host=="www.googleapis.com"))
                    val c=url.openConnection() as HttpURLConnection;c.instanceFollowRedirects=false;c.connectTimeout=10000;c.readTimeout=15000
                    c.setRequestProperty("Authorization","Bearer "+access(p));small(c)
                }
                else->small(connection("${directory(p,site)}/items/${q(id)}/thumbnails/0/small/content","GET",access(p)))
            }
        }catch(_:Exception){}
        // Decode and normalize provider response; never hand arbitrary HTML to Flutter.
        val temp=File(dir,UUID.randomUUID().toString()+".tmp")
        var downloaded:File?=null
        try{
            var b:Bitmap?=null
            if(raw!=null){temp.writeBytes(raw);b=scaledImage(temp)}
            if(b==null&&(bytes in 1L..(12L*1024*1024)||pdf&&mime.startsWith("application/vnd.google-apps."))){
                downloaded=File(download(p,id,name,site));b=if(pdf)pdfFirst(downloaded)else scaledImage(downloaded)
            }
            val bitmap=b?:return null
            try{cache.outputStream().use{check(bitmap.compress(Bitmap.CompressFormat.JPEG,82,it))}}finally{bitmap.recycle()}
            pruneCache(dir,40L*1024*1024)
            return if(cache.exists())cache.readBytes()else null
        }catch(_:Exception){cache.delete();return null}
        finally{temp.delete();downloaded?.parentFile?.deleteRecursively()}
    }
    fun avatar(p:String):ByteArray?{
        if(p!="OneDrive"&&p!="SharePoint")return null
        return try{small(connection("$graph/me/photo/\$value","GET",access(p)),512*1024)}catch(_:Exception){null}
    }
    private fun favorites()=activity.getSharedPreferences("cloud_favorites_v662",android.content.Context.MODE_PRIVATE)
    private fun favKey(p:String,id:String)=hash(key(p)+"|"+id)
    private fun isFavorite(p:String,id:String)=favorites().getBoolean(favKey(p,id),false)
    fun favorite(p:String,id:String,value:Boolean){provider(p);favorites().edit().putBoolean(favKey(p,id),value).apply()}
    fun createFolder(p:String,folder:String,site:String,name:String){
        provider(p);val safe=clean(name);require(name.isNotBlank()&&safe==name&&folder!="shared_with_me"){"Geçersiz klasör adı."}
        when(p){
            "Dropbox"->post("$drop/files/create_folder_v2",p,JSONObject().put("path",folder.trimEnd('/')+"/"+safe).put("autorename",false))
            "Google Drive"->{val meta=JSONObject().put("name",safe).put("mimeType","application/vnd.google-apps.folder");if(folder.isNotBlank())meta.put("parents",JSONArray().put(folder));post("$drive/files",p,meta)}
            else->{val base=directory(p,site);val parent=if(folder.isBlank())"$base/root" else "$base/items/${q(folder)}";post("$parent/children",p,JSONObject().put("name",safe).put("folder",JSONObject()).put("@microsoft.graph.conflictBehavior","fail"))}
        }
    }
    fun mutate(p:String,action:String,id:String,name:String,folder:String,site:String,target:String){
        provider(p);require(id.isNotBlank()&&id!="shared_with_me"&&!id.startsWith("site:")&&!id.startsWith("drive:"))
        val safe=clean(name)
        when(p){
            "Dropbox"->{
                val body=JSONObject()
                when(action){
                    "rename"->{require(safe==name&&name.isNotBlank());body.put("from_path",id).put("to_path",id.substringBeforeLast('/',"")+"/"+safe).put("autorename",false);post("$drop/files/move_v2",p,body)}
                    "delete"->post("$drop/files/delete_v2",p,body.put("path",id))
                    "copy","move"->{val dest=target.trimEnd('/')+"/"+safe;body.put("from_path",id).put("to_path",dest).put("autorename",action=="copy");post("$drop/files/${if(action=="copy")"copy_v2" else "move_v2"}",p,body)}
                    else->error("Bilinmeyen dosya işlemi.")
                }
            }
            "Google Drive"->{
                val url="$drive/files/${q(id)}";val token=access(p)
                val info=get("$url?fields=isAppAuthorized,capabilities(canRename,canTrash,canCopy,canMoveItemWithinDrive)&supportsAllDrives=true",p)
                require(saved(p)?.optBoolean("full_write")==true||info.optBoolean("isAppAuthorized",false)){"DRIVE_WRITE_SCOPE_REQUIRED"}
                val cap=info.optJSONObject("capabilities")
                val permitted=when(action){"rename"->"canRename";"delete"->"canTrash";"copy"->"canCopy";"move"->"canMoveItemWithinDrive";else->""}
                require(permitted.isNotBlank()&&cap?.optBoolean(permitted,false)==true){"DRIVE_ITEM_PERMISSION_DENIED"}
                when(action){
                    "rename"->request(url,"PATCH",token,JSONObject().put("name",safe).toString().toByteArray(),"application/json")
                    "delete"->request(url,"PATCH",token,JSONObject().put("trashed",true).toString().toByteArray(),"application/json")
                    "copy"->post("$url/copy",p,JSONObject().put("name",safe).put("parents",JSONArray().put(target.ifBlank{"root"})))
                    "move"->{require(target!="shared_with_me");val old=get("$url?fields=parents",p).optJSONArray("parents");val remove=if(old==null)"" else (0 until old.length()).joinToString(","){old.getString(it)};request(url+"?"+form(mapOf("addParents" to target.ifBlank{"root"},"removeParents" to remove).filterValues{it.isNotBlank()}),"PATCH",token,"{}".toByteArray(),"application/json")}
                    else->error("Bilinmeyen dosya işlemi.")
                }
            }
            else->{
                val base=directory(p,site);val url="$base/items/${q(id)}";val token=access(p)
                when(action){
                    "rename"->request(url,"PATCH",token,JSONObject().put("name",safe).toString().toByteArray(),"application/json")
                    "delete"->request(url,"DELETE",token)
                    "move"->{val ref=JSONObject();ref.put("id",if(target.isBlank())get("$base/root?\$select=id",p).getString("id")else target);request(url,"PATCH",token,JSONObject().put("parentReference",ref).toString().toByteArray(),"application/json")}
                    "copy"->{val ref=JSONObject();ref.put("id",if(target.isBlank())get("$base/root?\$select=id",p).getString("id")else target);post("$url/copy",p,JSONObject().put("parentReference",ref).put("name",safe))}
                    else->error("Bilinmeyen dosya işlemi.")
                }
            }
        }
    }
    fun upload(p:String,folder:String,site:String,path:String,name:String){
        provider(p);val f=File(path).canonicalFile;val root=File(activity.filesDir,"documents").canonicalFile
        val cache=activity.cacheDir.canonicalFile
        require((f.path.startsWith(root.path+File.separator)||f.path.startsWith(cache.path+File.separator))&&f.isFile&&f.length() in 1L..(40L*1024*1024)){"En fazla 40 MB dosya seçin."}
        val safe=clean(name)
        var prefix=ByteArray(0);var suffix=ByteArray(0)
        val c=when(p){
            "Dropbox"->connection("$dbContent/files/upload","POST",access(p),"application/octet-stream").apply{setRequestProperty("Dropbox-API-Arg",dropHeader(JSONObject().put("path",folder.trimEnd('/')+"/"+safe).put("mode","add").put("autorename",true)))}
            "Google Drive"->{
                val boundary="tospik_"+random();val meta=JSONObject().put("name",safe)
                require(folder!="shared_with_me"){"Paylaşılanlar listesine doğrudan yüklenemez. Bir klasör açın."};if(folder.isNotBlank())meta.put("parents",JSONArray().put(folder))
                prefix=("--$boundary\r\nContent-Type: application/json; charset=UTF-8\r\n\r\n$meta\r\n--$boundary\r\nContent-Type: application/octet-stream\r\n\r\n").toByteArray()
                suffix="\r\n--$boundary--\r\n".toByteArray()
                connection("https://www.googleapis.com/upload/drive/v3/files?uploadType=multipart","POST",access(p),"multipart/related; boundary=$boundary")
            }
            else->{
                val base=directory(p,site);val parent=if(folder.isBlank())"$base/root" else "$base/items/${q(folder)}"
                val dot=safe.lastIndexOf('.');val unique=if(dot>0)safe.substring(0,dot)+"_"+UUID.randomUUID().toString().take(8)+safe.substring(dot) else safe+"_"+UUID.randomUUID().toString().take(8)
                connection("$parent:/${q(unique)}:/content","PUT",access(p),"application/octet-stream")
            }
        }
        try{c.doOutput=true;c.setFixedLengthStreamingMode(f.length()+prefix.size+suffix.size);c.outputStream.use{it.write(prefix);f.inputStream().use{input->input.copyTo(it)};it.write(suffix)};checked(c);c.inputStream.close()}finally{c.disconnect()}
    }
}
