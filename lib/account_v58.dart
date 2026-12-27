part of 'main.dart';

/// No credentials or paid entitlements are saved in ordinary app preferences.
/// Firebase web API key is a public project identifier, not a service-account key.
class _AccountV58 extends ChangeNotifier {
  static const apiKey=String.fromEnvironment('TOSPIK_FIREBASE_API_KEY');
  static const backend=String.fromEnvironment('TOSPIK_ACCOUNT_API');
  static const googleClientId=String.fromEnvironment('TOSPIK_GOOGLE_WEB_CLIENT_ID');
  static const firebaseProject=String.fromEnvironment('TOSPIK_FIREBASE_PROJECT');
  bool get googleConfigured=>configured&&googleClientId.endsWith('.apps.googleusercontent.com')&&firebaseProject.isNotEmpty;
  String? _token, _refresh;
  DateTime? _expires;
  String? uid;
  String name='',email='',photoUrl='';
  Uint8List? localPhoto;
  bool verified=false,busy=false;
  bool get configured=>apiKey.isNotEmpty;
  bool get serverConfigured=>Uri.tryParse(backend)?.scheme=='https' && Uri.tryParse(backend)?.host.isNotEmpty==true;
  bool get signedIn=>uid!=null;
  bool _closed=false;
  static const _vault=MethodChannel('tospik/saf_picker');
  Future<void> persist() async{
    if(!configured||!signedIn||_token==null||_refresh==null)return;
    try{await _vault.invokeMethod<void>('accountVaultV58',{'action':'write','value':jsonEncode({
      'project':apiKey,'idToken':_token,'refreshToken':_refresh,'expires':_expires?.toIso8601String(),'photo':localPhoto==null?null:base64Encode(localPhoto!)
    })});}catch(_){}
  }
  Future<void> hydrate() async{
    if(!configured||signedIn||busy)return;
    busy=true;_changed();
    try{
      final raw=await _vault.invokeMethod<String>('accountVaultV58',{'action':'read'});
      if(raw==null||_closed)return;
      final r=jsonDecode(raw) as Map;
      if(r['project']!=apiKey)return;
      _token=r['idToken'] as String;_refresh=r['refreshToken'] as String;_expires=DateTime.tryParse(r['expires']?.toString()??'');
      localPhoto=r['photo'] is String?base64Decode(r['photo'] as String):null;
      await reload();await persist();
    }catch(_){logout();}finally{busy=false;_changed();}
  }
  void _changed(){if(!_closed)notifyListeners();}
  Future<Map<String,dynamic>> _post(Uri uri,Map<String,dynamic> data,{String? bearer,bool form=false}) async {
    if(uri.scheme!='https')throw StateError('HTTPS required');
    final client=HttpClient()..connectionTimeout=const Duration(seconds:15);
    try{
      final request=await client.postUrl(uri).timeout(const Duration(seconds:20));
      request.followRedirects=false;
      request.headers.contentType=form?ContentType('application','x-www-form-urlencoded'):ContentType.json;
      if(bearer!=null)request.headers.set('Authorization','Bearer $bearer');
      request.write(form?data.entries.map((e)=>'${Uri.encodeQueryComponent(e.key)}=${Uri.encodeQueryComponent(e.value.toString())}').join('&'):jsonEncode(data));
      final response=await request.close().timeout(const Duration(seconds:25));
      final body=await response.transform(utf8.decoder).join().timeout(const Duration(seconds:25));
      if(body.length>200000)throw StateError('Invalid response');
      final decoded=jsonDecode(body);
      if(response.statusCode<200||response.statusCode>=300||decoded is! Map)throw StateError('Account request failed');
      return Map<String,dynamic>.from(decoded);
    }finally{client.close(force:true);}
  }
  Future<Map<String,dynamic>> _firebase(String action,Map<String,dynamic> body){
    if(!configured)throw StateError('Account not configured');
    return _post(Uri.https('identitytoolkit.googleapis.com','/v1/accounts:$action',{'key':apiKey}),body);
  }
  Future<String> token() async {
    if(_token==null||_refresh==null)throw StateError('Sign in required');
    if(_expires?.isAfter(DateTime.now().add(const Duration(minutes:2)))==true)return _token!;
    final r=await _post(Uri.https('securetoken.googleapis.com','/v1/token',{'key':apiKey}),{'grant_type':'refresh_token','refresh_token':_refresh},form:true);
    _token=r['id_token'] as String;_refresh=r['refresh_token'] as String;
    _expires=DateTime.now().add(Duration(seconds:int.tryParse(r['expires_in'].toString())??3600));
    return _token!;
  }
  Future<void> _accept(Map<String,dynamic> r) async{
    _token=r['idToken'] as String;_refresh=r['refreshToken'] as String;
    _expires=DateTime.now().add(Duration(seconds:int.tryParse(r['expiresIn'].toString())??3600));
    try{await reload();await persist();}catch(_){logout();rethrow;}
  }
  Future<void> reload() async{
    final r=await _firebase('lookup',{'idToken':await token()});
    final u=Map<String,dynamic>.from((r['users'] as List).single as Map);
    uid=u['localId'] as String;email=u['email'] as String? ?? '';name=u['displayName'] as String? ?? '';
    photoUrl=u['photoUrl'] as String? ?? '';verified=u['emailVerified']==true;_changed();
  }
  Future<void> emailLogin(String email,String password,{bool register=false}) async{
    final r=await _firebase(register?'signUp':'signInWithPassword',{'email':email,'password':password,'returnSecureToken':true});
    await _accept(r);
    if(register)await sendVerification();
  }
  Future<void> sendVerification() async{await _firebase('sendOobCode',{'requestType':'VERIFY_EMAIL','idToken':await token()});}
  Future<void> reset(String email) async{await _firebase('sendOobCode',{'requestType':'PASSWORD_RESET','email':email});}
  Future<void> changeName(String value) async{
    final r=await _firebase('update',{'idToken':await token(),'displayName':value,'returnSecureToken':true});
    await _accept(r);
  }
  Future<void> delete() async{await _firebase('delete',{'idToken':await token()});logout();}
  void logout(){if(googleConfigured)unawaited(_vault.invokeMethod<void>('googleClearV59').catchError((Object _){}));unawaited(_vault.invokeMethod<void>('accountVaultV58',{'action':'clear'}).catchError((Object _){}));_token=null;_refresh=null;_expires=null;uid=null;name='';email='';photoUrl='';localPhoto=null;verified=false;_changed();}
  Future<Map<String,dynamic>> server(String path,Map<String,dynamic> body,{bool auth=true}) async{
    if(!serverConfigured)throw StateError('Server not configured');
    final uri=Uri.parse(backend);
    return _post(uri.replace(path:uri.path.replaceFirst(RegExp(r'/+$'),'')+path,query:null,fragment:null),body,bearer:auth?await token():null);
  }
  Future<bool> googleLogin(MethodChannel channel) async {
    if(!googleConfigured||busy||signedIn)throw StateError("Google not configured or account busy");
    busy=true;_changed();
    try{
      final idToken=await channel.invokeMethod<String>("googleSignInV59",{"clientId":googleClientId});
      if(idToken==null)return false;
      if(_closed)throw StateError("Account closed");
      final r=await _firebase("signInWithIdp",{
        "postBody":Uri(queryParameters:{"id_token":idToken,"providerId":"google.com"}).query,
        "requestUri":"https://$firebaseProject.firebaseapp.com",
        "returnSecureToken":true,
        "returnIdpCredential":true,
      });
      if(_closed)throw StateError("Account closed");
      await _accept(r);return true;
    }finally{busy=false;_changed();}
  }
  Future<void> social(String provider,MethodChannel channel,Future<bool> Function(String) confirm) async{
    if(!configured||!serverConfigured)throw StateError('Provider not configured');
    final start=await server('/v1/device/start',{'provider':provider},auth:false);
    final id=start['id'] as String,secret=start['secret'] as String;
    final url=Uri.parse(start['url'] as String);
    if(url.scheme!='https'||url.origin!=Uri.parse(backend).origin)throw StateError('Untrusted sign-in URL');
    if(!await confirm(start['code'] as String))return;
    await channel.invokeMethod<void>('openHttpsV58',{'url':url.toString()});
    for(var i=0;i<60&&!_closed;i++){
      await Future<void>.delayed(const Duration(seconds:3));
      final r=await server('/v1/device/poll',{'id':id,'secret':secret},auth:false);
      if(r['status']=='pending')continue;
      final custom=r['customToken'] as String;
      await _accept(await _firebase('signInWithCustomToken',{'token':custom,'returnSecureToken':true}));return;
    }
    throw StateError('Sign-in expired');
  }
  Future<DateTime?> verifyPurchase(String product,String purchaseToken) async{
    if(!signedIn||!verified||!serverConfigured)return null;
    final owner=uid;
    final r=await server('/v1/play/verify',{'productId':product,'purchaseToken':purchaseToken});
    if(owner!=uid)return null;
    final expiry=DateTime.tryParse(r['expiresAt']?.toString()??'');
    return expiry?.isAfter(DateTime.now())==true?expiry:null;
  }
  @override void dispose(){_closed=true;_token=null;_refresh=null;super.dispose();}
}
class _AccountPageV58 extends StatefulWidget {
  const _AccountPageV58({required this.account,required this.channel,required this.commerce,required this.pickPhoto});
  final _AccountV58 account;final MethodChannel channel;final CommerceV51 commerce;
  final Future<Uint8List?> Function() pickPhoto;
  @override State<_AccountPageV58> createState()=>_AccountPageV58State();
}
class _AccountPageV58State extends State<_AccountPageV58>{
  final email=TextEditingController(),password=TextEditingController();
  bool busy=false,register=false;String? status;
  String t(String tr,String en,String de)=>commerceTextV51(context,tr,en,de);
  Future<void> run(Future<void> Function() task) async{
    if(busy||widget.account.busy)return;
    setState((){busy=true;status=null;});
    try{await task();if(mounted)setState(()=>status=t('İşlem tamamlandı.','Action completed.','Vorgang abgeschlossen.'));}
    catch(_){if(mounted)setState(()=>status=t('İşlem tamamlanamadı. Bağlantını, bilgilerini veya yeniden giriş gerekip gerekmediğini kontrol et.','Action failed. Check your connection, details or whether you need to sign in again.','Vorgang fehlgeschlagen. Prüfe Verbindung, Daten oder erneute Anmeldung.'));}
    finally{if(mounted)setState(()=>busy=false);}
  }
  Future<void> google() async {
    if(busy||widget.account.busy)return;
    setState((){busy=true;status=null;});
    try{
      final ok=await widget.account.googleLogin(widget.channel);
      if(mounted&&ok)setState(()=>status=t('Google ile giriş başarılı.','Signed in with Google.','Mit Google angemeldet.'));
    }on PlatformException catch(e){
      if(mounted)setState(()=>status=t('Google girişi açılamadı. APK imzasını ve Google Play Hizmetlerini kontrol et.','Google sign-in failed. Check the APK signing certificate and Google Play services.','Google-Anmeldung fehlgeschlagen. APK-Signatur und Google Play-Dienste prüfen.')+' ('+e.code+')');
    }catch(_){
      if(mounted)setState(()=>status=t('Firebase girişi tamamlanamadı. Bağlantıyı ve hesap ayarlarını kontrol et.','Firebase sign-in failed. Check the connection and account settings.','Firebase-Anmeldung fehlgeschlagen. Verbindung und Kontoeinstellungen prüfen.'));
    }finally{if(mounted)setState(()=>busy=false);}
  }
  @override void dispose(){email.dispose();password.dispose();super.dispose();}
  @override Widget build(BuildContext context){
    final a=widget.account,c=widget.commerce;
    return Scaffold(appBar:AppBar(title:Text(t('Hesabım','My account','Mein Konto'))),body:ListenableBuilder(listenable:Listenable.merge([a,c]),builder:(context,_){
      final colors=Theme.of(context).colorScheme;
      return ListView(padding:const EdgeInsets.all(20),children:[
        Center(child:_AccountAvatarV58(account:a,premium:c.premium,size:82)),
        const SizedBox(height:14),
        Text(a.signedIn?(a.name.isEmpty?a.email:a.name):t('Belgelerin, hesabın','Your documents, your account','Deine Dokumente, dein Konto'),textAlign:TextAlign.center,style:Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height:16),
        if(!a.signedIn)...[
          if(!a.configured)Card(child:Padding(padding:const EdgeInsets.all(14),child:Text(t('Hesap hizmeti henüz yapılandırılmadı. Misafir olarak kullanabilirsin.','Account service is not configured. You can continue as a guest.','Kontodienst noch nicht eingerichtet. Gastnutzung möglich.')))),
          TextField(controller:email,enabled:!busy&&!a.busy&&a.configured,keyboardType:TextInputType.emailAddress,autofillHints:const [AutofillHints.email],decoration:InputDecoration(labelText:t('E-posta','Email','E-Mail'),border:const OutlineInputBorder())),
          const SizedBox(height:12),
          TextField(controller:password,enabled:!busy&&!a.busy&&a.configured,obscureText:true,autofillHints:[register?AutofillHints.newPassword:AutofillHints.password],decoration:InputDecoration(labelText:t('Şifre','Password','Passwort'),border:const OutlineInputBorder())),
          const SizedBox(height:12),
          FilledButton(onPressed:busy||a.busy||!a.configured?null:()=>run(()async{await a.emailLogin(email.text.trim(),password.text,register:register);password.clear();}),child:Text(register?t('Kaydol','Create account','Registrieren'):t('Giriş yap','Sign in','Anmelden'))),
          TextButton(onPressed:busy||a.busy||!a.configured?null:()=>run(()=>a.reset(email.text.trim())),child:Text(t('Şifremi unuttum','Forgot password','Passwort vergessen'))),
          TextButton(onPressed:busy||a.busy?null:()=>setState(()=>register=!register),child:Text(register?t('Zaten hesabım var','I have an account','Ich habe ein Konto'):t('Yeni hesap oluştur','Create an account','Konto erstellen'))),
          const Divider(),
          for(final provider in ['Google','Facebook'])OutlinedButton.icon(
            icon:Icon(provider=='Google'?Icons.account_circle_outlined:Icons.facebook),
            onPressed:busy||a.busy||!a.configured?null:provider=='Google'&&a.googleConfigured?google:!a.serverConfigured?null:()=>run(()=>a.social(provider.toLowerCase(),widget.channel,(code)async{
              if(!mounted)return false;
              return await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:Text(provider),content:Text(t('Tarayıcıdaki kod bununla aynı olmalı: ','Match this code in your browser: ','Der Browsercode muss übereinstimmen: ')+code),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:Text(t('İptal','Cancel','Abbrechen'))),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(t('Devam','Continue','Weiter')))]))==true;
            })),
            label:Text(t('$provider ile giriş','Continue with $provider','Mit $provider anmelden'))),
        ]else...[
          ListTile(title:Text(a.email),subtitle:Text(a.verified?t('E-posta doğrulandı','Email verified','E-Mail bestätigt'):t('E-posta doğrulanmalı','Verify email','E-Mail bestätigen')),leading:Icon(a.verified?Icons.verified_user:Icons.mail_outline,color:colors.primary)),
          if(!a.verified)...[
            OutlinedButton(onPressed:busy||a.busy?null:()=>run(a.sendVerification),child:Text(t('Doğrulama e-postası gönder','Send verification email','Bestätigung senden'))),
            TextButton(onPressed:busy||a.busy?null:()=>run(()async{a._expires=DateTime.fromMillisecondsSinceEpoch(0);await a.reload();await a.persist();}),child:Text(t('Durumu yenile','Refresh status','Status aktualisieren'))),
          ],
          ListTile(leading:const Icon(Icons.photo_camera_outlined),title:Text(t('Profil fotoğrafı (cihazda)','Profile photo (on device)','Profilfoto (auf Gerät)')),onTap:busy||a.busy?null:()=>run(()async{final b=await widget.pickPhoto();if(b!=null){a.localPhoto=b;a._changed();await a.persist();}})),
          ListTile(leading:const Icon(Icons.edit_outlined),title:Text(t('Adı düzenle','Edit name','Namen ändern')),onTap:busy||a.busy?null:()async{
            String value=a.name;
            final result=await showDialog<String>(context:context,builder:(ctx)=>AlertDialog(title:Text(t('Ad','Name','Name')),content:TextFormField(initialValue:value,maxLength:80,onChanged:(v)=>value=v),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,value.trim()),child:Text(t('Kaydet','Save','Speichern')))]));
            if(result!=null&&mounted)await run(()=>a.changeName(result));
          }),
          if(c.premium)ListTile(leading:const Icon(Icons.workspace_premium),title:const Text('Tospik Premium'),subtitle:Text(t('Aktif üyelik','Active membership','Aktive Mitgliedschaft')),onTap:()=>widget.channel.invokeMethod<void>('openHttpsV58',{'url':'https://play.google.com/store/account/subscriptions'})),
          OutlinedButton(onPressed:busy||a.busy?null:(){a.logout();c.clearEntitlementV58();},child:Text(t('Çıkış yap','Sign out','Abmelden'))),
          TextButton(onPressed:busy||a.busy?null:()async{
            final yes=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:Text(t('Hesabı sil?','Delete account?','Konto löschen?')),content:Text(t('Hesabın silinir. Cihazdaki belgeler ve Google Play aboneliği otomatik silinmez.','Your account is deleted. Local files and Play subscriptions are not automatically deleted.','Das Konto wird gelöscht. Lokale Dateien und Play-Abos bleiben bestehen.')),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:Text(t('İptal','Cancel','Abbrechen'))),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(t('Hesabı sil','Delete account','Konto löschen')))]));
            if(yes==true&&mounted)await run(()async{await a.delete();c.clearEntitlementV58();});
          },child:Text(t('Hesabı sil','Delete account','Konto löschen'),style:TextStyle(color:colors.error))),
        ],
        if(busy||a.busy)const LinearProgressIndicator(),
        if(status!=null)Padding(padding:const EdgeInsets.all(10),child:Text(status!)),
      ]);
    }));
  }
}
class _AccountAvatarV58 extends StatelessWidget{
  const _AccountAvatarV58({required this.account,required this.premium,this.size=36});
  final _AccountV58 account;final bool premium;final double size;
  @override Widget build(BuildContext context){
    final colors=Theme.of(context).colorScheme;
    return SizedBox(width:size,height:size,child:Stack(clipBehavior:Clip.none,children:[
      Positioned.fill(child:CircleAvatar(backgroundColor:colors.primaryContainer,foregroundColor:colors.onPrimaryContainer,
        foregroundImage:account.localPhoto!=null?MemoryImage(account.localPhoto!):(Uri.tryParse(account.photoUrl)?.scheme=='https'?NetworkImage(account.photoUrl):null),
        onForegroundImageError:(account.localPhoto!=null||Uri.tryParse(account.photoUrl)?.scheme=='https')?(_,__){}:null,
        child:account.signedIn&&account.name.isNotEmpty?Text(String.fromCharCode(account.name.runes.first).toUpperCase()):Icon(Icons.person_outline,size:size*.62))),
      if(premium)Positioned(right:-2,top:-5,child:Icon(Icons.workspace_premium,color:const Color(0xffc29936),size:size*.48)),
    ]));
  }
}

class _TourV58 extends StatefulWidget {
  const _TourV58({required this.openQuick});final Future<void> Function() openQuick;
  @override State<_TourV58> createState()=>_TourV58State();
}
class _TourV58State extends State<_TourV58>{
  final controller=PageController();int index=0;
  @override void dispose(){controller.dispose();super.dispose();}
  @override Widget build(BuildContext context){
    String t(String tr,String en,String de)=>commerceTextV51(context,tr,en,de);
    final items=[
      (Icons.document_scanner_outlined,t('Kâğıttan PDF’ye','Paper to PDF','Vom Papier zum PDF'),t('Köşeleri algıla, filtreyi seç ve birden fazla sayfayı tek belgede sakla.','Capture corners, choose a filter and save several pages in one document.','Ecken erfassen, Filter wählen und mehrere Seiten in einem Dokument speichern.')),
      (Icons.draw_outlined,t('Sayfanın üzerinde çalış','Work on the page','Auf der Seite arbeiten'),t('Metin, imza, çizim ve vurgulama ekle. Önizlemeyi kontrol et.','Add text, signatures, drawings and highlights. Review the preview.','Text, Unterschriften, Zeichnungen und Markierungen hinzufügen. Vorschau prüfen.')),
      (Icons.join_inner,t('Belgeleri düzenle','Organize documents','Dokumente ordnen'),t('Sayfaları birleştir, ayır, sırala veya döndür.','Merge, split, reorder or rotate pages.','Seiten verbinden, trennen, umsortieren oder drehen.')),
      (Icons.swap_horiz,t('Biçimler arasında geçiş','Switch file formats','Dateiformate wechseln'),t('PDF, Office ve görsel araçlarını kullan. Dönüştürülen dosyayı kontrol et.','Use PDF, Office and image tools. Inspect the converted file.','PDF-, Office- und Bildwerkzeuge nutzen. Konvertierte Datei prüfen.')),
      (Icons.folder_copy_outlined,t('Dosyaların elinin altında','Keep files within reach','Dateien griffbereit'),t('İzin verdiğin yerel dosyaları aç, arşivle ve paylaş.','Open, archive and share local files you allow access to.','Freigegebene lokale Dateien öffnen, archivieren und teilen.')),
    ];
    final colors=Theme.of(context).colorScheme;
    return Scaffold(appBar:AppBar(title:const Text('TospikPDF')),body:SafeArea(child:Column(children:[
      Expanded(child:PageView.builder(controller:controller,itemCount:items.length,onPageChanged:(v)=>setState(()=>index=v),itemBuilder:(context,i){
        final item=items[i];
        return LayoutBuilder(builder:(context,box)=>SingleChildScrollView(padding:const EdgeInsets.all(24),child:Column(children:[
          Container(height:math.min(box.maxHeight*.42,230.0),width:double.infinity,decoration:BoxDecoration(
            gradient:LinearGradient(colors:[colors.primaryContainer,colors.secondaryContainer]),borderRadius:BorderRadius.circular(26)),
            child:Center(child:Icon(item.$1,size:92,color:colors.onPrimaryContainer))),
          const SizedBox(height:24),Text(item.$2,style:Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight:FontWeight.w800),textAlign:TextAlign.center),
          const SizedBox(height:12),Text(item.$3,textAlign:TextAlign.center,style:Theme.of(context).textTheme.bodyLarge),
        ])));
      })),
      Row(mainAxisAlignment:MainAxisAlignment.center,children:[for(var i=0;i<items.length;i++)AnimatedContainer(duration:const Duration(milliseconds:180),margin:const EdgeInsets.all(4),height:8,width:i==index?24:8,decoration:BoxDecoration(color:i==index?colors.primary:colors.outlineVariant,borderRadius:BorderRadius.circular(10)))]),
      Padding(padding:const EdgeInsets.all(20),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        if(index<items.length-1)FilledButton(onPressed:()=>controller.nextPage(duration:const Duration(milliseconds:200),curve:Curves.easeOut),child:Text(t('Devam','Next','Weiter'))),
        OutlinedButton.icon(onPressed:widget.openQuick,icon:const Icon(Icons.picture_as_pdf_outlined),label:Text(t('7 sayfalık hızlı rehberi aç','Open 7-page quick guide','7-seitigen Schnellstart öffnen'))),
      ])),
    ])));
  }
}
