part of 'main.dart';

/// No credentials or paid entitlements are saved in ordinary app preferences.
/// Firebase web API key is a public project identifier, not a service-account key.
class _AccountErrorV591 implements Exception {
  const _AccountErrorV591(this.code);
  final String code;
}
class _AccountV58 extends ChangeNotifier {
  static const apiKey=String.fromEnvironment('TOSPIK_FIREBASE_API_KEY');
  static const backend=String.fromEnvironment('TOSPIK_ACCOUNT_API');
  static const googleClientId=String.fromEnvironment('TOSPIK_GOOGLE_WEB_CLIENT_ID');
  static const facebookEnabled=bool.fromEnvironment('TOSPIK_FACEBOOK_ENABLED');
  bool get facebookConfigured=>configured&&facebookEnabled&&firebaseProject.isNotEmpty;
  static const firebaseProject=String.fromEnvironment('TOSPIK_FIREBASE_PROJECT');
  bool get googleConfigured=>configured&&googleClientId.endsWith('.apps.googleusercontent.com')&&firebaseProject.isNotEmpty;
  String? _token, _refresh;
  DateTime? _expires;
  String? uid;
  String name='',email='',photoUrl='';
  Uint8List? localPhoto;
  DateTime? _verificationSent;
  bool get verificationRecentlySent=>_verificationSent!=null&&DateTime.now().difference(_verificationSent!)<const Duration(seconds:60);
  String _photoOwner(String owner)=>'$firebaseProject:$owner';
  Future<void> savePhoto(Uint8List bytes) async {
    final owner=uid;if(owner==null)throw StateError('Sign in required');
    await _vault.invokeMethod<void>('accountPhotoV591',{'action':'write','owner':_photoOwner(owner),'value':base64Encode(bytes)});
    if(uid==owner){localPhoto=bytes;_changed();await persist();}
  }
  Future<void> _restorePhoto(String owner,{Uint8List? legacy}) async {
    try{
      final value=await _vault.invokeMethod<String>('accountPhotoV591',{'action':'read','owner':_photoOwner(owner)});
      if(uid!=owner)return;
      if(value!=null){localPhoto=base64Decode(value);}
      else if(legacy!=null){await savePhoto(legacy);}
      else{localPhoto=null;}
    }catch(_){if(uid==owner)localPhoto=legacy;}
    _changed();
  }
  bool verified=false,busy=false;
  String mailLanguage='tr';
  bool get configured=>apiKey.isNotEmpty;
  bool get serverConfigured=>Uri.tryParse(backend)?.scheme=='https' && Uri.tryParse(backend)?.host.isNotEmpty==true;
  bool get signedIn=>uid!=null;
  bool _closed=false;
  static const _vault=MethodChannel('tospik/saf_picker');
  Future<void> persist() async{
    if(!configured||!signedIn||_token==null||_refresh==null)return;
    try{await _vault.invokeMethod<void>('accountVaultV58',{'action':'write','value':jsonEncode({
      'project':apiKey,'idToken':_token,'refreshToken':_refresh,'expires':_expires?.toIso8601String(),'owner':uid,'photo':localPhoto==null?null:base64Encode(localPhoto!)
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
      final legacy=r['photo'] is String?base64Decode(r['photo'] as String):null;
      await reload();
      if(uid!=null&& (r['owner']==null||r['owner']==uid))await _restorePhoto(uid!,legacy:legacy);
      await persist();
    }catch(_){logout();}finally{busy=false;_changed();}
  }
  void _changed(){if(!_closed)notifyListeners();}
  Future<Map<String,dynamic>> _post(Uri uri,Map<String,dynamic> data,{String? bearer,bool form=false,String? locale}) async {
    if(uri.scheme!='https')throw StateError('HTTPS required');
    final client=HttpClient()..connectionTimeout=const Duration(seconds:15);
    try{
      final request=await client.postUrl(uri).timeout(const Duration(seconds:20));
      request.followRedirects=false;
      request.headers.contentType=form?ContentType('application','x-www-form-urlencoded'):ContentType.json;
      if(bearer!=null)request.headers.set('Authorization','Bearer $bearer');
      if(locale!=null)request.headers.set('X-Firebase-Locale',locale);
      request.write(form?data.entries.map((e)=>'${Uri.encodeQueryComponent(e.key)}=${Uri.encodeQueryComponent(e.value.toString())}').join('&'):jsonEncode(data));
      final response=await request.close().timeout(const Duration(seconds:25));
      final body=await response.transform(utf8.decoder).join().timeout(const Duration(seconds:25));
      if(body.length>200000)throw StateError('Invalid response');
      final decoded=jsonDecode(body);
      if(response.statusCode<200||response.statusCode>=300){
        final error=decoded is Map?decoded['error']:null;
        final code=error is Map?(error['message']?.toString().split(RegExp(r'[: ]')).first??'UNKNOWN'):'UNKNOWN';
        throw _AccountErrorV591(RegExp(r'^[A-Z_]{1,80}$').hasMatch(code)?code:'UNKNOWN');
      }
      if(decoded is! Map)throw StateError('Invalid response');
      return Map<String,dynamic>.from(decoded);
    }finally{client.close(force:true);}
  }
  Future<Map<String,dynamic>> _firebase(String action,Map<String,dynamic> body){
    if(!configured)throw StateError('Account not configured');
    return _post(Uri.https('identitytoolkit.googleapis.com','/v1/accounts:$action',{'key':apiKey}),body,locale:action=='sendOobCode'?mailLanguage:null);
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
    try{final previous=uid;await reload();if(uid!=null&&uid!=previous)await _restorePhoto(uid!);await persist();}catch(_){logout();rethrow;}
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

  }
  Future<bool> sendVerification() async{
    if(verificationRecentlySent)return false;
    await reload();
    if(verified)return false;
    await _firebase('sendOobCode',{'requestType':'VERIFY_EMAIL','idToken':await token()});
    _verificationSent=DateTime.now();return true;
  }
  Future<void> reset(String email) async{await _firebase('sendOobCode',{'requestType':'PASSWORD_RESET','email':email});}
  Future<void> changeName(String value) async{
    final owner=uid;
    final cleaned=value.trim();
    if(owner==null||cleaned.isEmpty)throw const _AccountErrorV591('INVALID_DISPLAY_NAME');
    final r=await _firebase('update',{'idToken':await token(),'displayName':cleaned,'returnSecureToken':true});
    if(uid!=owner)return;
    // Profile updates do not necessarily return a complete new session.
    // The successful update is authoritative; never log out after saving.
    if(r['idToken'] is String && r['refreshToken'] is String){
      _token=r['idToken'] as String;_refresh=r['refreshToken'] as String;
      _expires=DateTime.now().add(Duration(seconds:int.tryParse(r['expiresIn'].toString())??3600));
    }
    name=r['displayName'] as String? ?? cleaned;
    _changed();
    await persist();
  }
  Future<void> delete() async{final owner=uid;await _firebase('delete',{'idToken':await token()});try{if(owner!=null)await _vault.invokeMethod<void>('accountPhotoV591',{'action':'clear','owner':_photoOwner(owner)});}finally{logout();}}
  void logout(){if(googleConfigured)unawaited(_vault.invokeMethod<void>('googleClearV59').catchError((Object _){}));unawaited(_vault.invokeMethod<void>('accountVaultV58',{'action':'clear'}).catchError((Object _){}));_token=null;_refresh=null;_expires=null;uid=null;name='';email='';photoUrl='';localPhoto=null;_verificationSent=null;verified=false;_changed();}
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
  Future<bool> facebookLogin(MethodChannel channel)async{
    if(!facebookConfigured||busy||signedIn)throw StateError('Facebook not configured or account busy');
    busy=true;_changed();
    try{
      final accessToken=await channel.invokeMethod<String>('facebookSignInV600');
      if(accessToken==null||_closed)return false;
      final r=await _firebase('signInWithIdp',{
        'postBody':Uri(queryParameters:{'access_token':accessToken,'providerId':'facebook.com'}).query,
        'requestUri':'https://$firebaseProject.firebaseapp.com','returnSecureToken':true,'returnIdpCredential':true});
      if(_closed)return false;
      if(r['needConfirmation']==true||r['idToken']==null)throw const _AccountErrorV591('ACCOUNT_EXISTS_WITH_DIFFERENT_CREDENTIAL');
      await _accept(r);return true;
    }finally{
      try{await channel.invokeMethod<void>('facebookClearV600');}catch(_){}
      busy=false;_changed();
    }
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
class _AccountPageV58State extends State<_AccountPageV58> with WidgetsBindingObserver{
  final email=TextEditingController(),password=TextEditingController(),firstName=TextEditingController(),lastName=TextEditingController(),repeat=TextEditingController();
  bool busy=false,register=false,showPassword=false;String? status;
  bool statusError=false;
  String t(String tr,String en,String de)=>commerceTextV51(context,tr,en,de);
  Future<void> run(Future<void> Function() task,{String? success}) async{
    if(busy||widget.account.busy)return;
    setState((){busy=true;status=null;statusError=false;});
    widget.account.mailLanguage=Localizations.localeOf(context).languageCode;
    try{await task();if(mounted&&status==null)setState(()=>status=success??t('İşlem tamamlandı.','Action completed.','Vorgang abgeschlossen.'));}
    on _AccountErrorV591 catch(e){if(mounted)setState((){statusError=true;status=errorText(e.code);});}
    catch(_){if(mounted)setState((){statusError=true;status=t('İşlem tamamlanamadı. Bağlantını, bilgilerini veya yeniden giriş gerekip gerekmediğini kontrol et.','Action failed. Check your connection, details or whether you need to sign in again.','Vorgang fehlgeschlagen. Prüfe Verbindung, Daten oder erneute Anmeldung.');});}
    finally{if(mounted)setState(()=>busy=false);}
  }
  Future<void> google() async {
    if(busy||widget.account.busy)return;
    setState((){busy=true;status=null;statusError=false;});
    try{
      final ok=await widget.account.googleLogin(widget.channel);
      if(mounted&&ok)setState(()=>status=t('Google ile giriş başarılı.','Signed in with Google.','Mit Google angemeldet.'));
    }on PlatformException catch(e){
      if(mounted)setState(()=>status=t('Google girişi açılamadı. APK imzasını ve Google Play Hizmetlerini kontrol et.','Google sign-in failed. Check the APK signing certificate and Google Play services.','Google-Anmeldung fehlgeschlagen. APK-Signatur und Google Play-Dienste prüfen.')+' ('+e.code+')');
    }on _AccountErrorV591 catch(e){
      if(mounted)setState((){statusError=true;status=errorText(e.code);});
    }catch(_){
      if(mounted)setState(()=>status=t('Firebase girişi tamamlanamadı. Bağlantıyı ve hesap ayarlarını kontrol et.','Firebase sign-in failed. Check the connection and account settings.','Firebase-Anmeldung fehlgeschlagen. Verbindung und Kontoeinstellungen prüfen.'));
    }finally{if(mounted)setState(()=>busy=false);}
  }
  String errorText(String code){
    switch(code){
      case 'FEDERATED_USER_ID_ALREADY_LINKED':
      case 'ACCOUNT_EXISTS_WITH_DIFFERENT_CREDENTIAL':return t('Bu e-posta başka bir giriş yöntemiyle kayıtlı. Mevcut hesabınla giriş yap; hesabını silme.','This email is already registered with another sign-in method. Sign in with your existing account.','Diese E-Mail ist bereits mit einer anderen Anmeldemethode registriert. Melde dich mit deinem bestehenden Konto an.');
      case 'EMAIL_EXISTS':return t('Bu e-posta zaten kayıtlı. Giriş yap.','This email is already registered. Sign in.','Diese E-Mail ist bereits registriert. Melde dich an.');
      case 'INVALID_LOGIN_CREDENTIALS':
      case 'INVALID_LOGIN_CREDENTIAL':
      case 'INVALID_PASSWORD':
      case 'EMAIL_NOT_FOUND':return t('E-posta veya şifre yanlış.','Incorrect email or password.','E-Mail oder Passwort falsch.');
      case 'USER_DISABLED':return t('Bu hesap devre dışı.','This account is disabled.','Dieses Konto ist deaktiviert.');
      case 'OPERATION_NOT_ALLOWED':return t('Bu giriş yöntemi etkin değil.','This sign-in method is disabled.','Diese Anmeldemethode ist deaktiviert.');
      case 'INVALID_ID_TOKEN':
      case 'TOKEN_EXPIRED':
      case 'CREDENTIAL_TOO_OLD_LOGIN_AGAIN':return t('Oturumu kapatıp tekrar giriş yap.','Sign out and sign in again.','Bitte erneut anmelden.');
      case 'INVALID_DISPLAY_NAME':return t('Ad boş olamaz.','Name cannot be empty.','Name darf nicht leer sein.');
      case 'INVALID_EMAIL':return t('Geçerli bir e-posta yaz.','Enter a valid email address.','Gib eine gültige E-Mail-Adresse ein.');
      case 'WEAK_PASSWORD':return t('Daha güçlü bir şifre seç.','Choose a stronger password.','Wähle ein stärkeres Passwort.');
      case 'TOO_MANY_ATTEMPTS_TRY_LATER':
      case 'QUOTA_EXCEEDED':return t('Çok fazla istek. Gelen kutunu kontrol et ve daha sonra tekrar dene.','Too many requests. Check your inbox and try again later.','Zu viele Anfragen. Prüfe deinen Posteingang und versuche es später.');
      default:return t('Hesap işlemi tamamlanamadı','Account action failed','Kontovorgang fehlgeschlagen')+' ($code)';
    }
  }
  Future<void> submit() async{
    final a=widget.account;
    if(email.text.trim().isEmpty||!email.text.trim().contains('@')||password.text.isEmpty){
      setState((){statusError=true;status=t('E-posta ve şifreni kontrol et.','Check your email and password.','E-Mail und Passwort prüfen.');});return;
    }
    if(register&&(firstName.text.trim().isEmpty||lastName.text.trim().isEmpty||password.text.length<6||password.text!=repeat.text)){
      setState((){statusError=true;status=t('Ad ve soyad gir. Şifreler aynı ve en az 6 karakter olmalı.','Enter first and last name. Passwords must match and have at least 6 characters.','Vor- und Nachname eingeben. Passwörter müssen übereinstimmen und mindestens 6 Zeichen haben.');});return;
    }
    final creating=register, address=email.text.trim(), pass=password.text, fullName='${firstName.text.trim()} ${lastName.text.trim()}';
    await run(()async{
      await a.emailLogin(address,pass,register:creating);
      if(mounted){password.clear();repeat.clear();}
      if(creating){
        try{await a.changeName(fullName);}catch(_){
          if(mounted)setState(()=>status=t('Hesap oluşturuldu. Adını profilden kaydedebilirsin.','Account created. You can save your name in your profile.','Konto erstellt. Du kannst deinen Namen im Profil speichern.'));
          return;
        }
        try{await a.sendVerification();}catch(_){
          if(mounted)setState(()=>status=t('Hesap oluşturuldu. Doğrulama e-postasını profilden tekrar isteyebilirsin.','Account created. You can request verification again from your profile.','Konto erstellt. Bestätigung kann im Profil erneut angefordert werden.'));
          return;
        }
        if(mounted)setState(()=>status=t('Hesap oluşturuldu. Doğrulama e-postanı ve spam klasörünü kontrol et.','Account created. Check your verification email and spam folder.','Konto erstellt. Prüfe die Bestätigungs-E-Mail und den Spamordner.'));
      }
    });
  }
  void switchMode(bool value){setState((){register=value;password.clear();repeat.clear();status=null;statusError=false;showPassword=false;});}
  @override void initState(){super.initState();WidgetsBinding.instance.addObserver(this);}
  @override void didChangeAppLifecycleState(AppLifecycleState state){
    final a=widget.account;
    if(state==AppLifecycleState.resumed&&a.signedIn&&!a.verified&&!busy&&!a.busy){
      unawaited(run(()async{a._expires=DateTime.fromMillisecondsSinceEpoch(0);await a.reload();await a.persist();}));
    }
  }
  @override void dispose(){WidgetsBinding.instance.removeObserver(this);email.dispose();password.dispose();firstName.dispose();lastName.dispose();repeat.dispose();super.dispose();}

  @override Widget build(BuildContext context){
    final a=widget.account,c=widget.commerce;
    return ListenableBuilder(listenable:Listenable.merge([a,c]),builder:(context,_){
      final colors=Theme.of(context).colorScheme;
      return Scaffold(appBar:AppBar(title:Text(a.signedIn?t('Hesabım','My account','Mein Konto'):register?t('Hesap oluştur','Create account','Konto erstellen'):t('Giriş yap','Sign in','Anmelden'))),body:ListView(padding:const EdgeInsets.all(20),children:[
        Center(child:a.signedIn?_AccountAvatarV58(account:a,premium:c.premiumAppearance,size:82):const _TospikBrandV56(size:82)),
        const SizedBox(height:14),
        Text(a.signedIn?(a.name.isEmpty?a.email:a.name):register?t('TospikPDF hesabını oluştur','Create your TospikPDF account','Erstelle dein TospikPDF-Konto'):t('Tekrar hoş geldin','Welcome back','Willkommen zurück'),textAlign:TextAlign.center,style:Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height:16),
        if(!a.signedIn)...[
          if(!a.configured)Card(child:Padding(padding:const EdgeInsets.all(14),child:Text(t('Hesap hizmeti henüz yapılandırılmadı. Misafir olarak kullanabilirsin.','Account service is not configured. You can continue as a guest.','Kontodienst noch nicht eingerichtet. Gastnutzung möglich.')))),
          if(register)...[
            TextField(controller:firstName,enabled:!busy&&!a.busy&&a.configured,textCapitalization:TextCapitalization.words,maxLength:40,decoration:InputDecoration(labelText:t('Ad','First name','Vorname'),border:const OutlineInputBorder())),
            TextField(controller:lastName,enabled:!busy&&!a.busy&&a.configured,textCapitalization:TextCapitalization.words,maxLength:40,decoration:InputDecoration(labelText:t('Soyad','Last name','Nachname'),border:const OutlineInputBorder())),
          ],
          TextField(controller:email,enabled:!busy&&!a.busy&&a.configured,keyboardType:TextInputType.emailAddress,autofillHints:const [AutofillHints.email],decoration:InputDecoration(labelText:t('E-posta','Email','E-Mail'),border:const OutlineInputBorder())),
          const SizedBox(height:12),
          TextField(controller:password,enabled:!busy&&!a.busy&&a.configured,obscureText:!showPassword,autofillHints:[register?AutofillHints.newPassword:AutofillHints.password],decoration:InputDecoration(labelText:t('Şifre','Password','Passwort'),suffixIcon:IconButton(onPressed:()=>setState(()=>showPassword=!showPassword),icon:Icon(showPassword?Icons.visibility_off:Icons.visibility)),border:const OutlineInputBorder())),
          if(register)...[const SizedBox(height:12),TextField(controller:repeat,enabled:!busy&&!a.busy&&a.configured,obscureText:!showPassword,decoration:InputDecoration(labelText:t('Şifre tekrar','Confirm password','Passwort wiederholen'),border:const OutlineInputBorder()))],
          const SizedBox(height:12),
          FilledButton(onPressed:busy||a.busy||!a.configured?null:submit,child:Text(register?t('Kaydol','Create account','Registrieren'):t('Giriş yap','Sign in','Anmelden'))),
          if(!register)TextButton(onPressed:busy||a.busy||!a.configured?null:()=>run(()=>a.reset(email.text.trim()),success:t('Şifre sıfırlama isteği gönderildi. Gelen kutunu kontrol et.','Password reset requested. Check your inbox.','Passwort-Reset angefordert. Prüfe deinen Posteingang.')),child:Text(t('Şifremi unuttum','Forgot password','Passwort vergessen'))),
          OutlinedButton(onPressed:busy||a.busy?null:()=>switchMode(!register),child:Text(register?t('Zaten hesabım var','I have an account','Ich habe ein Konto'):t('Yeni hesap oluştur','Create an account','Konto erstellen'))),
          if(!register)const Divider(),
          if(!register)for(final provider in ['Google','Facebook'])OutlinedButton.icon(
            icon:provider=='Google'?Image.asset('assets/google_g.png',width:20,height:20):const Icon(Icons.facebook,color:Color(0xff1877f2)),
            onPressed:busy||a.busy||!a.configured?null:provider=='Facebook'&&a.facebookConfigured?()=>run(()async{final ok=await a.facebookLogin(widget.channel);if(mounted&&!ok)setState(()=>status=t('Facebook girişi iptal edildi.','Facebook sign-in cancelled.','Facebook-Anmeldung abgebrochen.'));}):provider=='Google'&&a.googleConfigured?google:!a.serverConfigured?()=>setState(()=>status=t('Facebook girişi için sunucu bağlantısı henüz etkin değil.','Facebook sign-in is not configured yet.','Facebook-Anmeldung ist noch nicht eingerichtet.')):()=>run(()=>a.social(provider.toLowerCase(),widget.channel,(code)async{
              if(!mounted)return false;
              return await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:Text(provider),content:Text(t('Tarayıcıdaki kod bununla aynı olmalı: ','Match this code in your browser: ','Der Browsercode muss übereinstimmen: ')+code),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:Text(t('İptal','Cancel','Abbrechen'))),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(t('Devam','Continue','Weiter')))]))==true;
            })),
            label:Text(t('$provider ile giriş','Continue with $provider','Mit $provider anmelden'))),
        ]else...[
          ListTile(title:Text(a.email),subtitle:Text(a.verified?t('E-posta doğrulandı','Email verified','E-Mail bestätigt'):t('E-posta doğrulanmalı','Verify email','E-Mail bestätigen')),leading:Icon(a.verified?Icons.verified_user:Icons.mail_outline,color:colors.primary)),
          if(!a.verified)...[
            OutlinedButton(onPressed:busy||a.busy?null:()=>run(()async{final sent=await a.sendVerification();if(mounted)setState(()=>status=a.verified?t('E-posta zaten doğrulanmış.','Email is already verified.','E-Mail bereits bestätigt.'):sent?t('Doğrulama e-postası gönderildi.','Verification email sent.','Bestätigungs-E-Mail gesendet.'):t('E-posta kısa süre önce gönderildi. Gelen kutunu kontrol et.','Email was sent recently. Check your inbox.','E-Mail wurde kürzlich gesendet. Prüfe deinen Posteingang.'));}),child:Text(t('Doğrulama e-postası gönder','Send verification email','Bestätigung senden'))),
          ],
            TextButton(onPressed:busy||a.busy?null:()=>run(()async{a._expires=DateTime.fromMillisecondsSinceEpoch(0);await a.reload();await a.persist();}),child:Text(t('Durumu yenile','Refresh status','Status aktualisieren'))),
          ListTile(leading:const Icon(Icons.photo_camera_outlined),title:Text(t('Profil fotoğrafı (cihazda)','Profile photo (on device)','Profilfoto (auf Gerät)')),onTap:busy||a.busy?null:()=>run(()async{final b=await widget.pickPhoto();if(b!=null){await a.savePhoto(b);}})),
          ListTile(leading:const Icon(Icons.edit_outlined),title:Text(t('Adı düzenle','Edit name','Namen ändern')),onTap:busy||a.busy?null:()async{
            String value=a.name;
            final result=await showDialog<String>(context:context,builder:(ctx)=>AlertDialog(title:Text(t('Ad','Name','Name')),content:TextFormField(initialValue:value,maxLength:80,onChanged:(v)=>value=v),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,value.trim()),child:Text(t('Kaydet','Save','Speichern')))]));
            if(result!=null&&mounted)await run(()=>a.changeName(result));
          }),
          if(c.preview)ListTile(leading:const Icon(Icons.workspace_premium,color:Color(0xffbd923b)),title:Text(t('Premium görünüm testi','Premium appearance preview','Premium-Ansichtstest')),trailing:TextButton(onPressed:()=>c.setPreview(false),child:Text(t('Bitir','End','Beenden')))),
          if(c.premium)ListTile(leading:const Icon(Icons.workspace_premium),title:const Text('Tospik Premium'),subtitle:Text(t('Aktif üyelik','Active membership','Aktive Mitgliedschaft')),onTap:()=>widget.channel.invokeMethod<void>('openHttpsV58',{'url':'https://play.google.com/store/account/subscriptions'})),
          OutlinedButton(onPressed:busy||a.busy?null:(){c.setPreview(false);a.logout();c.clearEntitlementV58();},child:Text(t('Çıkış yap','Sign out','Abmelden'))),
          TextButton(onPressed:busy||a.busy?null:()async{
            final yes=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:Text(t('Hesabı sil?','Delete account?','Konto löschen?')),content:Text(t('Hesabın silinir. Cihazdaki belgeler ve Google Play aboneliği otomatik silinmez.','Your account is deleted. Local files and Play subscriptions are not automatically deleted.','Das Konto wird gelöscht. Lokale Dateien und Play-Abos bleiben bestehen.')),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:Text(t('İptal','Cancel','Abbrechen'))),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(t('Hesabı sil','Delete account','Konto löschen')))]));
            if(yes==true&&mounted)await run(()async{await a.delete();c.setPreview(false);c.clearEntitlementV58();});
          },child:Text(t('Hesabı sil','Delete account','Konto löschen'),style:TextStyle(color:colors.error))),
        ],
        if(busy||a.busy)const LinearProgressIndicator(),
        if(status!=null)Padding(padding:const EdgeInsets.all(10),child:Text(status!,style:TextStyle(color:statusError?colors.error:colors.onSurface))),
      ]));
    });
  }
}
class _AccountAvatarV58 extends StatelessWidget{
  const _AccountAvatarV58({required this.account,required this.premium,this.size=36});
  final _AccountV58 account;final bool premium;final double size;
  @override Widget build(BuildContext context){
    final colors=Theme.of(context).colorScheme;
    return SizedBox(width:size,height:size,child:Stack(clipBehavior:Clip.none,children:[
      Positioned.fill(child:Container(padding:EdgeInsets.all(premium?2.5:0),
        decoration:BoxDecoration(shape:BoxShape.circle,border:premium?Border.all(color:const Color(0xffd9ab4e),width:2):null),
        child:CircleAvatar(backgroundColor:colors.primaryContainer,foregroundColor:colors.onPrimaryContainer,
        foregroundImage:account.localPhoto!=null?MemoryImage(account.localPhoto!):(Uri.tryParse(account.photoUrl)?.scheme=='https'?NetworkImage(account.photoUrl):null),
        onForegroundImageError:(account.localPhoto!=null||Uri.tryParse(account.photoUrl)?.scheme=='https')?(_,__){}:null,
        child:account.signedIn&&account.name.isNotEmpty?Text(String.fromCharCode(account.name.runes.first).toUpperCase()):Icon(Icons.person_outline,size:size*.62)))),
      if(premium)Positioned(right:-3,top:-5,child:Container(key:const ValueKey('premium-crown-v593'),padding:const EdgeInsets.all(2),decoration:const BoxDecoration(color:Color(0xffefc46a),shape:BoxShape.circle),child:Text('👑',style:TextStyle(fontSize:size*.36)))),
    ]));
  }
}

class _TourV58 extends StatefulWidget {
  const _TourV58({required this.openQuick});final Future<void> Function() openQuick;
  @override State<_TourV58> createState()=>_TourV58State();
}
class _TourV58State extends State<_TourV58>{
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
      Expanded(child:ListView(padding:const EdgeInsets.fromLTRB(20,12,20,20),children:[
        const SceneV597(asset:'intro',height:260),
        const SizedBox(height:20),
        Text(t('Belgelerinin kontrolü sende','Take control of your documents','Deine Dokumente im Griff'),
          style:Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight:FontWeight.w800)),
        const SizedBox(height:10),
        Text(t('Okumak, düzenlemek ve paylaşmak için ihtiyaç duyduğun araçlar tek yerde.','Read, edit and share in one workspace.','Lesen, bearbeiten und teilen an einem Ort.'),style:Theme.of(context).textTheme.bodyLarge),
        const SizedBox(height:22),
        for(final (i,item) in items.indexed) Padding(padding:const EdgeInsets.only(bottom:16),child:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
          SizedBox(width:94,child:SceneV597(asset:const ['tool_30','tool_19','tool_22','tool_03','guide'][i],height:94)),
          const SizedBox(width:14),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Text(item.$2,style:Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight:FontWeight.w700)),
            const SizedBox(height:5),Text(item.$3),
          ])),
        ])),
      ])),
      Padding(padding:const EdgeInsets.fromLTRB(20,8,20,16),child:FilledButton.icon(
        style:FilledButton.styleFrom(minimumSize:const Size.fromHeight(52),backgroundColor:colors.primary),
        onPressed:() async {await widget.openQuick();},icon:const Icon(Icons.menu_book_rounded),
        label:Text(t('Araçlarla oku · 7 sayfa','Explore the tools · 7 pages','Werkzeuge entdecken · 7 Seiten')))),
    ])));
  }
}
