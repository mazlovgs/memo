part of 'main.dart';

/// Stable profile IDs remain independent of localization and category changes.
const scannerCategoriesV693 = <(String,String,String,IconData,List<String?>)>[
  ('Tara','Scan','Scannen',Icons.document_scanner_outlined,[null,'Kitap Tara','Beyaz Tahta','Fiş ve Fatura Tara']),
  ('Kimlik','Identity','Ausweise',Icons.badge_outlined,['Kimlik Tara','Ehliyet','Pasaport','Banka Kartı','Genel Kart','Sertifika']),
  ('Office','Office','Office',Icons.description_outlined,['Word','Excel','Metin OCR']),
  ('Düzenle','Edit','Bearbeiten',Icons.tune,['İmza','Akıllı Sil','Vesikalık','Fotoğraf İyileştirme']),
  ('QR / Barkod','QR / Barcode','QR / Barcode',Icons.qr_code_scanner,['QR']),
];
int scannerCategoryV693(String? profile) {
  final index=scannerCategoriesV693.indexWhere((c)=>c.$5.contains(profile));
  return index<0?0:index;
}
bool scannerBatchDefaultV693(String? profile)=>!['Pasaport','Banka Kartı','Genel Kart','Vesikalık','QR'].contains(profile);
double? scannerGuideRatioV693(String? profile)=>switch(profile){
  'Kimlik Tara'||'Ehliyet'||'Banka Kartı'||'Genel Kart'=>85.6/54,
  'Pasaport'=>125/88,
  'Vesikalık'=>35/45,
  'Beyaz Tahta'=>16/9,
  _=>null,
};
String scannerFilterV693(String? profile)=>switch(profile){
  'Beyaz Tahta'=>'whiteboard',
  'Fotoğraf İyileştirme'=>'photo',
  'Sertifika'||'Banka Kartı'||'Genel Kart'=>'original',
  _=>'paper',
};

/// Sensitive
/// payloads never become history entries and cannot be sent to a search service.
String codePairingProviderV697(String raw){
  if(raw.length>8192)return '';
  try{
    final u=Uri.tryParse(raw.trim());if(u==null)return '';
    final scheme=u.scheme.toLowerCase(),host=u.host.toLowerCase(),path='/${u.pathSegments.join('/').toLowerCase()}';
    final pairing=RegExp(r'login|linked[_/-]?devices|device[_/-]?(?:link|pair)|pairing|link[_/-]?device').hasMatch('$path/$host');
    if(scheme=='tg'&&(host=='login'||path=='/login'))return 'Telegram';
    if((scheme=='whatsapp'&&(['linkdevice','pairing'].contains(host)||pairing))||(['http','https'].contains(scheme)&&['web.whatsapp.com','wa.me','whatsapp.com','www.whatsapp.com'].contains(host)&&pairing))return 'WhatsApp';
  }catch(_){}
  return '';
}
String sensitiveCodeLabelV697(String raw){
  final provider=codePairingProviderV697(raw);
  return provider.isEmpty?_v670('Hassas kod algılandı','Sensitive code detected','Sensibler Code erkannt'):_v670('$provider giriş / cihaz eşleme kodu','$provider sign-in / device pairing code','$provider Anmelde- / Kopplungscode');
}
bool codeSensitiveV693(String raw) {
  final value=raw.trim();
  if(value.length>8192||value.toUpperCase().startsWith('WIFI:')||codePairingProviderV697(value).isNotEmpty||RegExp(r'^[0-9]{1,3}@[A-Za-z0-9+/_=-]{16,}(?:,[A-Za-z0-9+/_=-]{12,}){2,5}$').hasMatch(value))return true;
  final u=Uri.tryParse(value);
  if(u==null||value.length>8192)return true;
  if(u.hasFragment||u.userInfo.isNotEmpty||RegExp(r'linked[_/-]?devices|device[_/-]?link|pairing',caseSensitive:false).hasMatch(u.pathSegments.join('/')))return true;
  final scheme=u.scheme.toLowerCase();
  if(scheme.isNotEmpty&&!['http','https','tel','mailto','sms','smsto','geo'].contains(scheme))return true;
  final secret=RegExp(r'(?:token|password|passwd|secret|auth|session|access[_-]?key|login|otp)',caseSensitive:false);
  try{return secret.hasMatch(value)||secret.hasMatch(u.pathSegments.join('/'))||secret.hasMatch(Uri.decodeComponent(u.query));}catch(_){return true;}
}
// Persistent history intentionally admits only low-risk public origins and
// recognized retail barcode types. All other payloads remain session-only.
bool codePersistableV694(String raw,String format){
  if(codeSensitiveV693(raw))return false;
  final u=Uri.tryParse(raw);
  if(u!=null&&['http','https'].contains(u.scheme)&&u.host.isNotEmpty&&u.userInfo.isEmpty&&!u.hasQuery&&!u.hasFragment&&(u.path.isEmpty||u.path=='/'))return true;
  return ['EAN_8','EAN_13','UPC_A','UPC_E','ITF'].contains(format)&&RegExp(r'^([0-9]{8}|[0-9]{12,14})$').hasMatch(raw);
}
String codeKindV693(String value,String format){
  if(codeSensitiveV693(value))return 'sensitive';
  if(value.trimLeft().toUpperCase().startsWith('BEGIN:VCARD'))return 'contact';
  final a=qrActionV683(value);
  // A numeric QR payload is not necessarily a retail barcode.
  return a=='product'&&format=='QR_CODE'?'text':a;
}
class ScannerCodeV693 {
  ScannerCodeV693(this.value,this.format,{DateTime? time}):time=time??DateTime.now();
  final String value,format;
  final DateTime time;
  String name='';
  String get kind=>codeKindV693(value,format);
  bool get sensitive=>codeSensitiveV693(value);
}

class _ScannerCodeDetailsV693 extends StatefulWidget {
  const _ScannerCodeDetailsV693({required this.codes,required this.channel,required this.onDelete,this.history=false});
  final bool history;
  final List<ScannerCodeV693> codes;
  final MethodChannel channel;
  final ValueChanged<ScannerCodeV693> onDelete;
  @override State<_ScannerCodeDetailsV693> createState()=>_ScannerCodeDetailsV693State();
}
class _ScannerCodeDetailsV693State extends State<_ScannerCodeDetailsV693>{
  late final List<ScannerCodeV693> codes=List.of(widget.codes);
  Future<void> _act(ScannerCodeV693 code,String action)async{
    try{await widget.channel.invokeMethod<void>('codeActionV683',{'action':action,'value':code.value});}
    catch(_){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(_v670('İşlem açılamadı.','Action unavailable.','Aktion nicht verfügbar.'))));}
  }
  Future<void> _rename(ScannerCodeV693 code)async{
    final c=TextEditingController(text:code.name);
    final name=await showDialog<String>(context:context,builder:(ctx)=>AlertDialog(title:Text(_v670('Yeniden adlandır','Rename','Umbenennen')),content:TextField(controller:c,maxLength:80,autofocus:true),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const _UiText('İptal')),FilledButton(onPressed:()=>Navigator.pop(ctx,c.text.trim()),child:const _UiText('Kaydet'))]));
    c.dispose();if(mounted&&name!=null)setState(()=>code.name=name);
  }
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(widget.history?_v670('Tarama geçmişi','Scan history','Scanverlauf'):_v670('Kod bilgileri','Code details','Code-Details'))),body:ListView(padding:const EdgeInsets.all(16),children:[
    if(codes.isEmpty)Text(_v670('Henüz kayıt yok.','No scans yet.','Noch keine Scans.')),
    for(final code in codes)Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Row(children:[const Icon(Icons.qr_code_scanner),const SizedBox(width:10),Expanded(child:Text(code.sensitive?sensitiveCodeLabelV697(code.value):code.name.isEmpty?code.format:code.name,style:Theme.of(context).textTheme.titleMedium)),
        if(!code.sensitive)IconButton(icon:const Icon(Icons.edit_outlined),tooltip:_v670('Yeniden adlandır','Rename','Umbenennen'),onPressed:()=>_rename(code)),
        IconButton(icon:const Icon(Icons.delete_outline),tooltip:_ui('Sil'),onPressed:(){widget.onDelete(code);setState(()=>codes.remove(code));}),
      ]),
      Text('${code.format} • ${code.time.toLocal().toString().substring(0,19)}',style:Theme.of(context).textTheme.bodySmall),
      const SizedBox(height:8),
      if(code.sensitive)Text(_v670('Hassas veya özel bağlantı. Geçmişe kaydedilmez ve otomatik açılmaz.','Sensitive or special link. Not saved in history or opened automatically.','Sensible oder spezielle Verknüpfung. Kein Verlauf oder automatisches Öffnen.'),style:TextStyle(color:Theme.of(context).colorScheme.error)),
      if(!code.sensitive)SelectableText(code.value) else Text(_v670('Giriş veya cihaz eşleme kodu gizlendi. İlgili uygulamadan okutun.','Sign-in or device pairing code hidden. Scan using its own app.','Anmelde- oder Kopplungscode verborgen. In der jeweiligen App scannen.')),
      const SizedBox(height:12),
      Wrap(spacing:8,runSpacing:6,children:[
        if(!code.sensitive&&['url','tel','mail','sms','geo','product'].contains(code.kind))
          FilledButton.tonalIcon(onPressed:()=>_act(code,code.kind),icon:Icon(code.kind=='product'?Icons.search:Icons.open_in_new),label:Text(code.kind=='product'?_v670('Ürünü ara','Search product','Produkt suchen'):_v670('Aç','Open','Öffnen'))),
        if(!code.sensitive)OutlinedButton.icon(onPressed:()async{await Clipboard.setData(ClipboardData(text:code.value));if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(_v670('Kopyalandı','Copied','Kopiert'))));},icon:const Icon(Icons.copy),label:const _UiText('Kopyala')),
        if(!code.sensitive)TextButton.icon(onPressed:()=>_act(code,'share'),icon:const Icon(Icons.share),label:const _UiText('Paylaş')),
      ]),
    ]))),
    Text(_v670('Yalnızca güvenli ürün kodları ve genel web adresleri cihazda saklanır. Diğer kodlar oturumluk tutulur.','Only low-risk product codes and public web origins are stored on device. Other codes are session-only.','Nur risikoarme Produktcodes und öffentliche Webadressen werden gespeichert. Andere Codes bleiben sitzungsbezogen.'),style:Theme.of(context).textTheme.bodySmall),
  ]));
}

/// Copies independent editing state; original image remains immutable/shared.
ScanPageDraft duplicateScanPageV693(ScanPageDraft d,String id)=>ScanPageDraft(
  id:id,sourcePath:d.sourcePath,processedPreviewPath:d.processedPreviewPath,
  filter:d.filter,rotateDeg:d.rotateDeg,contrast:d.contrast,brightness:d.brightness,
  distortionEnabled:d.distortionEnabled,watermarkText:d.watermarkText,signaturePath:d.signaturePath,
  textOverlays:List.of(d.textOverlays),corners:List.of(d.corners),signatureXV675:d.signatureXV675,
  signatureYV675:d.signatureYV675,signatureWidthV675:d.signatureWidthV675,inkOnlyV675:d.inkOnlyV675,
  sharpenV675:d.sharpenV675,eraseRegionsV674:List.of(d.eraseRegionsV674),eraseBrushV683:List.of(d.eraseBrushV683),
  stampV674:d.stampV674,captureSeed:List.of(d.captureSeed),captureFallback:d.captureFallback,
  captureAnalyzed:d.captureAnalyzed,softFocus:d.softFocus,
);

class _ScannerGridV693 extends CustomPainter {
  @override void paint(Canvas canvas,Size size){
    final p=Paint()..color=Colors.white38..strokeWidth=.8;
    for(final f in [1/3,2/3]){
      canvas.drawLine(Offset(size.width*f,0),Offset(size.width*f,size.height),p);
      canvas.drawLine(Offset(0,size.height*f),Offset(size.width,size.height*f),p);
    }
  }
  @override bool shouldRepaint(covariant _ScannerGridV693 oldDelegate)=>false;
}
