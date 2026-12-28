part of 'main.dart';

class _CloudAccessV64 extends StatefulWidget {
  final String provider;
  final MethodChannel channel;
  final List<ProcessedItem> archive;
  final bool Function() canAccess;
  final bool testAccess;
  final Future<void> Function(String,String) onImport;
  final Future<void> Function() onPicker;
  const _CloudAccessV64({required this.provider,required this.channel,required this.archive,required this.canAccess,required this.testAccess,required this.onImport,required this.onPicker});
  @override
  State<_CloudAccessV64> createState()=>_CloudAccessV64State();
}

class _CloudAccessV64State extends State<_CloudAccessV64> {
  bool connected=false,pending=false,busy=false,more=false;
  String? failure;
  Map<String,dynamic> account={};
  List<Map<String,dynamic>> items=[];
  final folders=<(String,String)>[];
  final siteController=TextEditingController();
  Timer? timer;
  bool checking=false;
  String get folder=>folders.isEmpty?'':folders.last.$1;
  String get site=>siteController.text.trim();
  String t(String tr,String en,String de)=>switch(Localizations.localeOf(context).languageCode){'tr'=>tr,'de'=>de,_=>en};
  Future<dynamic> call(String action,[Map<String,dynamic> args=const {}])async{
    if(!widget.canAccess()&&!['cancel','disconnect'].contains(action))throw StateError('Premium erişimi sona erdi.');
    return widget.channel.invokeMethod<dynamic>('cloudV64',{
    'provider':widget.provider,'action':action,'folder':folder,'site':site,...args,
  });}
  Map<String,dynamic> asMap(dynamic value)=>Map<String,dynamic>.from(value as Map);
  @override
  void initState(){super.initState();unawaited(checkStatus());}
  @override
  void dispose(){timer?.cancel();if(pending)unawaited(widget.channel.invokeMethod<void>('cloudV64',{'provider':widget.provider,'action':'cancel'}).catchError((_){}));siteController.dispose();super.dispose();}
  String message(Object e)=>e is PlatformException?e.message??e.code:e.toString();
  void toast(String msg){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(msg)));}
  Future<void> checkStatus()async{
    if(checking)return;
    checking=true;
    try{
      final r=asMap(await call('status'));
      if(!mounted)return;
      final was=connected;
      setState((){connected=r['connected']==true;pending=r['pending']==true;failure=r['error'] as String?;});
      if(!pending){timer?.cancel();timer=null;}
      if(connected&&!was){await refresh();}
    }catch(e){if(mounted)setState(()=>failure=message(e));}
    finally{checking=false;}
  }
  Future<void> connect()async{
    if(busy||pending)return;
    setState((){pending=true;failure=null;});
    try{
      await call('connect');
      await checkStatus();
      if(mounted&&pending){timer?.cancel();timer=Timer.periodic(const Duration(milliseconds:800),(_)=>unawaited(checkStatus()));}
    }catch(e){if(mounted)setState((){pending=false;failure=message(e);});}
  }
  Future<void> cancel()async{
    try{await call('cancel');await checkStatus();}catch(e){toast(message(e));}
  }
  Future<void> refresh({bool profile=true})async{
    if(busy||!connected)return;
    setState((){busy=true;failure=null;});
    try{
      if(profile){
        try{
          final a=asMap(await call('account'));
          if(mounted)setState(()=>account=a);
        }catch(e){if(mounted)setState(()=>failure=message(e));}
      }
      if(widget.provider=='SharePoint'&&site.isEmpty){if(mounted)setState(()=>items=[]);return;}
      final r=asMap(await call('list'));
      final rows=(r['items'] as List? ?? []).map(asMap).toList();
      rows.sort((a,b){
        final n=(b['folder']==true?1:0)-(a['folder']==true?1:0);
        return n==0?naturalFileCompareV64(a['name'].toString(),b['name'].toString()):n;
      });
      if(mounted)setState((){items=rows;more=r['more']==true;});
    }catch(e){if(mounted)setState(()=>failure=message(e));}
    finally{if(mounted)setState(()=>busy=false);}
  }
  Future<void> open(Map<String,dynamic> entry)async{
    if(busy)return;
    if(entry['folder']==true){
      setState((){folders.add((entry['id'].toString(),entry['name'].toString()));items=[];});
      await refresh(profile:false);return;
    }
    if(entry['downloadable']==false){
      toast(t('Bu Google belgesi doğrudan indirilemiyor.','This Google document cannot be downloaded directly.','Dieses Google-Dokument kann nicht direkt heruntergeladen werden.'));return;
    }
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:Text(entry['name'].toString()),
      content:Text(t('Tospik arşivine indirilsin mi?','Download to the Tospik archive?','Ins Tospik-Archiv herunterladen?')),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:Text(t('Vazgeç','Cancel','Abbrechen'))),
        FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(t('İndir','Download','Herunterladen')))],
    ));
    if(ok!=true||!mounted)return;
    setState((){busy=true;failure=null;});
    try{
      final path=await call('download',{'id':entry['id'],'name':entry['name']}) as String;
      await widget.onImport(path,path.split('/').last);
      final f=File(path);
      try{await f.delete();}catch(_){}
      toast(t('Dosya arşive kaydedildi.','Saved to archive.','Im Archiv gespeichert.'));
    }catch(e){if(mounted)setState(()=>failure=message(e));}
    finally{if(mounted)setState(()=>busy=false);}
  }
  Future<void> upload()async{
    if(busy||!connected)return;
    final archive=widget.archive.where((x)=>File(x.path).existsSync()).toList();
    if(archive.isEmpty){toast(t('Arşivde aktarılacak belge yok.','No documents in the archive.','Keine Dokumente im Archiv.'));return;}
    final item=await showModalBottomSheet<ProcessedItem>(context:context,showDragHandle:true,builder:(ctx)=>SafeArea(
      child:ListView(shrinkWrap:true,children:[
        ListTile(title:Text(t('Arşivden yükle','Upload from archive','Aus Archiv hochladen'))),
        for(final x in archive)ListTile(leading:const Icon(Icons.description_outlined),title:Text(x.name),onTap:()=>Navigator.pop(ctx,x)),
      ]),
    ));
    if(item==null||!mounted)return;
    setState((){busy=true;failure=null;});
    var success=false;
    try{
      await call('upload',{'path':item.path,'name':item.name});
      success=true;toast(t('Dosya yüklendi.','File uploaded.','Datei hochgeladen.'));
    }catch(e){if(mounted)setState(()=>failure=message(e));}
    finally{if(mounted)setState(()=>busy=false);}
    if(success&&mounted)await refresh(profile:false);
  }
  Future<void> disconnect()async{
    setState(()=>busy=true);
    try{
      await call('disconnect');
      if(mounted)setState((){connected=false;pending=false;account={};folders.clear();items=[];failure=null;});
    }catch(e){toast(message(e));}
    finally{if(mounted)setState(()=>busy=false);}
  }
  String size(dynamic value){
    final n=value is num?value:0;
    if(n<0)return '';
    if(n>=1073741824)return '${(n/1073741824).toStringAsFixed(1)} GB';
    if(n>=1048576)return '${(n/1048576).toStringAsFixed(1)} MB';
    if(n>=1024)return '${(n/1024).toStringAsFixed(1)} KB';
    return '$n B';
  }
  @override
  Widget build(BuildContext context){
    final colors=Theme.of(context).colorScheme;
    final used=account['used'],total=account['total'];
    final quota=used is num&&total is num&&used>=0&&total>0;
    final scopeNote=widget.provider=='Google Drive'
      ?t('Yalnızca Tospik ile oluşturulan veya Tospik’e erişim verilen Drive dosyaları listelenir.','Only files created by or shared with Tospik are listed.','Nur mit Tospik erstellte oder für Tospik freigegebene Dateien werden angezeigt.')
      :widget.provider=='SharePoint'?t('Kuruluş hesabı ve site erişim izni gerekir.','An organizational account and site access are required.','Organisationskonto und Websitezugriff erforderlich.'):null;
    return Scaffold(
      appBar:AppBar(title:Text(widget.provider),actions:[
        if(connected)IconButton(icon:const Icon(Icons.refresh),onPressed:busy?null:()=>refresh(),tooltip:t('Yenile','Refresh','Aktualisieren')),
        if(connected)IconButton(icon:const Icon(Icons.logout),onPressed:busy?null:disconnect,tooltip:t('Bağlantıyı kes','Disconnect','Trennen')),
      ]),
      body:SafeArea(child:LayoutBuilder(builder:(context,limits)=>Column(children:[
        ConstrainedBox(constraints:BoxConstraints(maxHeight:limits.maxHeight*.78),child:SingleChildScrollView(child:Padding(padding:const EdgeInsets.fromLTRB(16,12,16,8),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          if(widget.testAccess)Text(t('Premium test erişimi • Gerçek abonelik veya ödeme değildir.','Premium test access • Not a real subscription or payment.','Premium-Testzugang • Kein echtes Abonnement und keine Zahlung.'),style:Theme.of(context).textTheme.bodySmall),
          if(!connected)...[
            Icon(Icons.cloud_outlined,size:58,color:colors.primary),
            Text(t('Bulut hesabını bağla','Connect your cloud account','Cloud-Konto verbinden'),textAlign:TextAlign.center,style:Theme.of(context).textTheme.titleLarge),
            const SizedBox(height:8),
            Text(t('Güvenli sağlayıcı girişi. Dosyalar Tospik içinde açılır.','Secure provider sign-in. Files open inside Tospik.','Sichere Anbieter-Anmeldung. Dateien öffnen in Tospik.'),textAlign:TextAlign.center),
            const SizedBox(height:12),
            FilledButton.icon(onPressed:pending?null:connect,icon:const Icon(Icons.login),label:Text(t('Giriş yap','Sign in','Anmelden'))),
            if(pending)TextButton(onPressed:cancel,child:Text(t('Girişi iptal et','Cancel sign-in','Anmeldung abbrechen'))),
          ]else...[
            ListTile(contentPadding:EdgeInsets.zero,leading:CircleAvatar(child:Icon(Icons.person_outline,color:colors.primary)),title:Text(account['name']?.toString().isNotEmpty==true?account['name'].toString():t('Bağlı hesap','Connected account','Verbundenes Konto')),subtitle:Text(account['email']?.toString()??widget.provider)),
            if(quota)...[
              LinearProgressIndicator(value:((used as num)/(total as num)).clamp(0.0,1.0).toDouble()),
              const SizedBox(height:5),Text('${size(used)} / ${size(total)}'),
            ],
            if(widget.provider=='SharePoint')...[
              TextField(controller:siteController,enabled:!busy,keyboardType:TextInputType.url,decoration:InputDecoration(labelText:t('SharePoint site adresi','SharePoint site URL','SharePoint-Website-URL'),hintText:'https://firma.sharepoint.com/sites/...')),
              TextButton(onPressed:busy?null:(){setState((){folders.clear();items=[];});refresh(profile:false);},child:Text(t('Siteyi aç','Open site','Website öffnen'))),
            ],
            if(widget.provider!='SharePoint'||site.isNotEmpty)FilledButton.icon(onPressed:busy?null:upload,icon:const Icon(Icons.cloud_upload_outlined),label:Text(t('Arşivden yükle','Upload from archive','Aus Archiv hochladen'))),
            if(folders.isNotEmpty)TextButton.icon(onPressed:busy?null:(){setState((){folders.removeLast();items=[];});refresh(profile:false);},icon:const Icon(Icons.arrow_back),label:Text(folders.last.$2)),
          ],
          if(scopeNote!=null)Padding(padding:const EdgeInsets.symmetric(vertical:6),child:Text(scopeNote,style:Theme.of(context).textTheme.bodySmall)),
          if(widget.provider=='Google Drive')TextButton(onPressed:busy||pending||!widget.canAccess()?null:()async{Navigator.of(context).pop();await widget.onPicker();},child:Text(t('Android üzerinden başka dosya seç','Choose another file via Android','Andere Datei über Android auswählen'))),
          if(failure!=null)Text(failure!,style:TextStyle(color:colors.error)),
        ])))),
        if(busy||pending)const LinearProgressIndicator(),
        if(connected&&!busy&&items.isEmpty)Padding(padding:const EdgeInsets.all(22),child:Text(t('Bu konumda erişilebilir dosya yok.','No accessible files at this location.','Keine zugänglichen Dateien an diesem Ort.'))),
        Expanded(child:ListView.separated(itemCount:items.length,separatorBuilder:(_,__)=>const Divider(height:1),itemBuilder:(_,i){
          final e=items[i];final dir=e['folder']==true;
          return ListTile(leading:Icon(dir?Icons.folder_outlined:Icons.description_outlined,color:colors.primary),title:Text(e['name'].toString()),subtitle:dir?null:Text(size(e['size'])),trailing:Icon(dir?Icons.chevron_right:Icons.file_download_outlined),onTap:busy?null:()=>open(e));
        })),
        if(more)Padding(padding:const EdgeInsets.all(8),child:Text(t('İlk 1000 sonuç gösteriliyor.','Showing the first 1000 results.','Die ersten 1000 Ergebnisse werden angezeigt.'))),
      ]))),
    );
  }
}
