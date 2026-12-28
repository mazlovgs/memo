import android.app.Activity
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
    companion object { const val GOOGLE_REQUEST=6464 }
    private val worker=Executors.newSingleThreadExecutor()
    private val graph="https://graph.microsoft.com/v1.0"
    private val drive="https://www.googleapis.com/drive/v3"
    private val drop="https://api.dropboxapi.com/2"
    private val dbContent="https://content.dropboxapi.com/2"
    private val msBase="https://login.microsoftonline.com"
    private val googleScope="https://www.googleapis.com/auth/drive.file"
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
    private var state=""
    private var verifier=""
    private var redirect=""
    private val tokens=java.util.concurrent.ConcurrentHashMap<String,JSONObject>()
    private fun key(p:String)=p
    private fun saved(p:String):JSONObject?=tokens[key(p)]?:try{vault(p).read()?.let{JSONObject(it)}}catch(_:Exception){null}
    private fun store(p:String,t:JSONObject){
        tokens[key(p)]=t
        if(p!="Google Drive")vault(p).write(t.toString())
    }
    private fun fail(message:String){waiting?.let{providerErrors[it]=message};waiting=null;state="";verifier=""}
    fun status(p:String):Map<String,Any?>{
        provider(p);return mapOf("connected" to (saved(p)?.let{p!="Google Drive"||it.optLong("expires")>System.currentTimeMillis()}==true),"pending" to (waiting==p),"error" to providerErrors[p],"fullRead" to (p=="Google Drive"&&saved(p)?.optBoolean("full_read")==true),"configured" to when(p){"Dropbox"->dbKey.isNotBlank();"OneDrive","SharePoint"->msId.isNotBlank();else->true})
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
    fun connect(p:String,fullRead:Boolean=false){
        provider(p);require(waiting==null){"Başka bir hesap bağlantısı sürüyor."}
        providerErrors.remove(p);waiting=p;requestingFullDrive=p=="Google Drive"&&fullRead
        try{
            when(p){
                "Google Drive"->{
                    val request=AuthorizationRequest.builder().setRequestedScopes(if(requestingFullDrive)listOf(Scope(googleScope),Scope(googleReadScope))else listOf(Scope(googleScope))).build()
                    Identity.getAuthorizationClient(activity).authorize(request).addOnSuccessListener{r->
                        try{
                            if(waiting!=p)return@addOnSuccessListener
                            if(r.hasResolution())activity.startIntentSenderForResult(r.pendingIntent!!.intentSender,GOOGLE_REQUEST,null,0,0,0)
                            else googleToken(r.accessToken,r.grantedScopes)
                        }catch(_:Exception){fail("Google Drive yetkilendirmesi açılamadı.")}
                    }.addOnFailureListener{if(waiting==p)fail("Google Drive bağlantısı kurulamadı. OAuth kaydı ve APK imzasını kontrol edin.")}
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
    private fun googleToken(token:String?,scopes:List<String>){
        if(waiting!="Google Drive")return
        if(token.isNullOrBlank()||!scopes.contains(googleScope)){fail("Drive dosya izni verilmedi.");return}
        val full=scopes.contains(googleReadScope)
        store("Google Drive",JSONObject().put("access_token",token).put("full_read",full).put("expires",System.currentTimeMillis()+3300000))
        if(requestingFullDrive&&!full)providerErrors["Google Drive"]="Tam arşiv okuma izni verilmedi. Sınırlı erişim kullanılabilir." else providerErrors.remove("Google Drive")
        waiting=null
    }
    fun onActivityResult(request:Int,result:Int,data:Intent?):Boolean{
        if(request!=GOOGLE_REQUEST)return false
        if(waiting!="Google Drive")return true
        try{
            require(result==Activity.RESULT_OK&&data!=null)
            val r=Identity.getAuthorizationClient(activity).getAuthorizationResultFromIntent(data)
            googleToken(r.accessToken,r.grantedScopes)
        }catch(_:Exception){fail("Google Drive bağlantısı iptal edildi veya izin verilmedi.")}
        return true
    }
    fun onResume(){
        if(waiting!="Dropbox")return
        val credential=Auth.getDbxCredential() ?: return
        try{
            val obj=JSONObject().put("access_token",credential.accessToken)
                .put("refresh_token",credential.refreshToken).put("expires",credential.expiresAt ?: (System.currentTimeMillis()+2*3600000L))
            store("Dropbox",obj);waiting=null;providerErrors.remove("Dropbox")
        }catch(_:Exception){fail("Dropbox hesabı kaydedilemedi.")}
    }
    fun onRedirect(uri:Uri?):Boolean{
        if(uri?.scheme!="msauth"||uri.host!=activity.packageName)return false
        val p=waiting
        if(p!="OneDrive"&&p!="SharePoint")return true
        if(uri.path!=Uri.parse(redirect).path||uri.getQueryParameter("state")!=state){fail("Microsoft güvenlik doğrulaması başarısız.");return true}
        val code=uri.getQueryParameter("code")
        if(code.isNullOrBlank()){fail("Microsoft bağlantısı iptal edildi veya izin verilmedi.");return true}
        val proof=verifier;val callback=redirect;val tenant=if(p=="SharePoint")"organizations" else "common"
        state="";verifier=""
        worker.execute{
            try{
                val t=tokenRequest("$msBase/$tenant/oauth2/v2.0/token",mapOf("client_id" to msId,"grant_type" to "authorization_code","code" to code,"redirect_uri" to callback,"code_verifier" to proof))
                if(waiting==p){store(p,t);waiting=null;providerErrors.remove(p)}
            }catch(_:Exception){if(waiting==p)fail("Microsoft giriş bilgisi doğrulanamadı. Uygulama kimliği, yönlendirme URI ve izinleri kontrol edin.")}
        }
        return true
    }
    fun cancel(p:String){if(waiting==p){waiting=null;state="";verifier="";providerErrors.remove(p)}}
    fun disconnect(p:String){
        provider(p);cancel(p);tokens.remove(key(p));vault(p).clear();providerErrors.remove(p)
    }
    private fun tokenRequest(url:String,values:Map<String,String>):JSONObject{
        val obj=request(url,"POST",null,form(values).toByteArray(),"application/x-www-form-urlencoded")
        require(obj.optString("access_token").isNotBlank()){"Yetkilendirme yanıtı geçersiz."}
        obj.put("expires",System.currentTimeMillis()+obj.optLong("expires_in",3600)*1000)
        return obj
    }
    private fun access(p:String):String{
        val t=saved(p)?:error("Önce hesabınızı bağlayın.")
        if(t.optLong("expires")>System.currentTimeMillis()+30000)return t.getString("access_token")
        val refresh=t.optString("refresh_token").takeIf{it.isNotBlank()&&it!="null"}?:error("Oturum süresi doldu. Hesabı yeniden bağlayın.")
        val endpoint=if(p=="Dropbox")"https://api.dropboxapi.com/oauth2/token" else "$msBase/"+(if(p=="SharePoint")"organizations" else "common")+"/oauth2/v2.0/token"
        val obj=tokenRequest(endpoint,mapOf("client_id" to if(p=="Dropbox")dbKey else msId,"grant_type" to "refresh_token","refresh_token" to refresh))
        if(obj.optString("refresh_token").isBlank())obj.put("refresh_token",refresh)
        store(p,obj);return obj.getString("access_token")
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
        if(status !in 200..299)error(when(status){401->"Oturum geçersiz. Hesabı yeniden bağlayın.";403->"Sağlayıcı izni eksik veya erişim sınırlandırılmış.";429->"Sağlayıcı kullanım sınırı. Biraz sonra tekrar deneyin.";else->"Bulut işlemi başarısız (HTTP $status)."})
    }
    private fun request(url:String,method:String,token:String?,body:ByteArray?=null,type:String?=null):JSONObject{
        val c=connection(url,method,token,type)
        try{
            if(body!=null){c.doOutput=true;c.setFixedLengthStreamingMode(body.size);c.outputStream.use{it.write(body)}}
            checked(c)
            return JSONObject(c.inputStream.bufferedReader().use{it.readText()}.ifBlank{"{}"})
        }finally{c.disconnect()}
    }
    private fun get(url:String,p:String)=request(url,"GET",access(p))
    private fun post(url:String,p:String,body:JSONObject?=null)=request(url,"POST",access(p),(body?.toString()?:"null").toByteArray(),"application/json")
    private fun array(a:JSONArray?):List<JSONObject> = if(a==null)emptyList() else (0 until a.length()).mapNotNull{a.optJSONObject(it)}
    fun account(p:String):Map<String,Any?>{
        provider(p)
        return when(p){
            "Google Drive"->{val a=get("$drive/about?fields=user,storageQuota",p);val u=a.optJSONObject("user")?:JSONObject();val q=a.optJSONObject("storageQuota")?:JSONObject();mapOf("name" to u.optString("displayName"),"email" to u.optString("emailAddress"),"used" to q.optLong("usage",-1),"total" to q.optLong("limit",-1))}
            "Dropbox"->{val a=post("$drop/users/get_current_account",p);val q=post("$drop/users/get_space_usage",p);mapOf("name" to a.optJSONObject("name")?.optString("display_name"),"email" to a.optString("email"),"used" to q.optLong("used",-1),"total" to (q.optJSONObject("allocation")?.optLong("allocated",-1)?:-1))}
            else->{val a=get("$graph/me?\$select=displayName,mail,userPrincipalName",p)
                val d=if(p=="OneDrive")get("$graph/me/drive?\$select=quota",p).optJSONObject("quota") else null
                mapOf("name" to a.optString("displayName"),"email" to a.optString("mail").ifBlank{a.optString("userPrincipalName")},"used" to (d?.optLong("used",-1)?:-1),"total" to (d?.optLong("total",-1)?:-1))}
        }
    }
    private fun directory(p:String,site:String):String{
        if(p!="SharePoint")return "$graph/me/drive"
        val u=Uri.parse(site);require(u.scheme=="https"&&u.host?.endsWith(".sharepoint.com")==true){"SharePoint kuruluş site adresini girin."}
        val path=u.path?.trimEnd('/')?.ifBlank{"/"}?: "/"
        val parts=path.split('/').joinToString("/"){q(it)}
        val s=get("$graph/sites/${u.host}:$parts",p)
        return "$graph/sites/${q(s.getString("id"))}/drive"
    }
    private fun item(id:String,name:String,folder:Boolean,size:Long,downloadable:Boolean=true,modified:String="",mime:String="")=mapOf("id" to id,"name" to name,"folder" to folder,"size" to size,"downloadable" to downloadable,"modified" to modified,"mime" to mime)
    fun list(p:String,folder:String,site:String):Map<String,Any>{
        provider(p);val result=mutableListOf<Map<String,Any>>();var more=false
        when(p){
            "Google Drive"->{
                var next=""
                if(folder.isBlank()&&saved(p)?.optBoolean("full_read")==true)result.add(item("shared_with_me","Benimle paylaşılanlar",true,-1))
                do{
                    val parent=folder.replace("'","").replace("\\","")
                    val query=when(parent){"shared_with_me"->"sharedWithMe and trashed=false";""->if(saved(p)?.optBoolean("full_read")==true)"'root' in parents and trashed=false" else "trashed=false";else->"'$parent' in parents and trashed=false"}
                    val url="$drive/files?"+form(mapOf("q" to query,"fields" to "nextPageToken,files(id,name,mimeType,size,modifiedTime,capabilities(canDownload))","pageSize" to "100","pageToken" to next).filterValues{it.isNotBlank()})
                    val a=get(url,p)
                    for(f in array(a.optJSONArray("files"))){
                        val mime=f.optString("mimeType")
                        val exportable=mime in setOf("application/vnd.google-apps.document","application/vnd.google-apps.spreadsheet","application/vnd.google-apps.presentation")
                        val downloadable=f.optJSONObject("capabilities")?.optBoolean("canDownload",true)!=false&&(!mime.startsWith("application/vnd.google-apps.")||exportable)
                        result.add(item(f.getString("id"),f.optString("name"),mime=="application/vnd.google-apps.folder",f.optLong("size",-1),downloadable,f.optString("modifiedTime"),mime))
                    }
                    next=a.optString("nextPageToken");more=next.isNotBlank()
                }while(more&&result.size<1000)
            }
            "Dropbox"->{
                var a=post("$drop/files/list_folder",p,JSONObject().put("path",folder).put("limit",100))
                while(true){for(f in array(a.optJSONArray("entries"))){val tag=f.optString(".tag");if(tag=="file"||tag=="folder")result.add(item(f.optString("path_lower"),f.optString("name"),tag=="folder",f.optLong("size",-1),true,f.optString("server_modified")))}
                    more=a.optBoolean("has_more");if(!more||result.size>=1000)break
                    a=post("$drop/files/list_folder/continue",p,JSONObject().put("cursor",a.getString("cursor")))
                }
            }
            else->{
                val base=directory(p,site)
                var next=if(folder.isBlank())"$base/root/children" else "$base/items/${q(folder)}/children"
                while(next.isNotBlank()){val a=get(next,p)
                    for(f in array(a.optJSONArray("value")))result.add(item(f.getString("id"),f.optString("name"),f.has("folder"),f.optLong("size",-1),true,f.optString("lastModifiedDateTime"),f.optJSONObject("file")?.optString("mimeType").orEmpty()))
                    next=a.optString("@odata.nextLink").takeIf{it.startsWith(graph+"/")}.orEmpty();more=next.isNotBlank();if(result.size>=1000)break
                }
            }
        }
        return mapOf("items" to result,"more" to more)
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
        provider(p);val dir=File(activity.cacheDir,"cloud_v64/"+UUID.randomUUID()).apply{mkdirs()}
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
                val u=URL(c.getHeaderField("Location")?:error("Dosya indirme adresi bulunamadı."));require(u.protocol=="https")
                val temp=u.openConnection() as HttpURLConnection
                try{temp.instanceFollowRedirects=false;temp.connectTimeout=20000;temp.readTimeout=60000;copyBounded(temp,out)}finally{temp.disconnect()}
            }else copyBounded(c,out)
            require(out.length()>0){"Boş dosya."};return out.absolutePath
        }catch(e:Exception){dir.deleteRecursively();throw e}finally{c.disconnect()}
    }
    fun upload(p:String,folder:String,site:String,path:String,name:String){
        provider(p);val f=File(path).canonicalFile;val root=File(activity.filesDir,"documents").canonicalFile
        require(f.path.startsWith(root.path+File.separator)&&f.isFile&&f.length() in 1L..(40L*1024*1024)){"Arşivden en fazla 40 MB dosya seçin."}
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
