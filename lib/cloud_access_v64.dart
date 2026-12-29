part of 'main.dart';

class _CloudAccessV64 extends StatefulWidget {
  final String provider, initialAccount;
  final String? selectMime;
  final MethodChannel channel;
  final List<ProcessedItem> archive;
  final bool Function() canAccess;
  final bool testAccess, autoConnect,selectMultipleV668;
  final Future<void> Function(String,String) onImport,onView,onTool;
  final Future<List<_ToolInput>> Function() onPicker;
  final void Function(int) onTab;
  const _CloudAccessV64({required this.provider,required this.channel,required this.archive,required this.canAccess,required this.testAccess,required this.onImport,required this.onPicker,required this.onView,required this.onTool,required this.onTab,this.initialAccount='',this.autoConnect=false,this.selectMime,this.selectMultipleV668=false});
  @override State<_CloudAccessV64> createState()=>_CloudAccessV64State();
}

class _CloudAccessV64State extends State<_CloudAccessV64> {
  bool connected=false,pending=false,busy=false,fullRead=false,configured=true,grid=false,checking=false;
  String query='',filter='all',sort='name',nextCursor='',accountId='';
  String? failure,task;
  List<Map<String,dynamic>> accounts=[],items=[];
  final folders=<Map<String,dynamic>>[];
  final searchController=TextEditingController();
  final thumbs=<String,Future<Uint8List?>>{};
  final tempPaths=<String,String>{};
  final selectedV668=<String,_ToolInput>{};
  Timer? timer;
  Map<String,dynamic>? pendingMutationV665;
  bool addingAccountV665=false;
  String get folder=>folders.reversed.firstWhere((e)=>!['site','drive'].contains(e['kind']),orElse:()=>{})['id']?.toString()??'';
  String get site=>folders.reversed.firstWhere((e)=>['site','drive'].contains(e['kind']),orElse:()=>{})['id']?.toString()??'';
  bool get writableLocation=>connected&&folder!='shared_with_me'&&(widget.provider!='SharePoint'||site.startsWith('drive:')||site.startsWith('https://'));
  Map<String,dynamic> get profile=>accounts.firstWhere((e)=>e['id']==accountId,orElse:()=>{});
  String t(String tr,String en,String de)=>switch(Localizations.localeOf(context).languageCode){'tr'=>tr,'de'=>de,_=>en};
  Map<String,dynamic> map(dynamic value)=>Map<String,dynamic>.from(value as Map);
  List<Map<String,dynamic>> rows(dynamic value)=>(value as List? ?? []).map(map).toList();
  Future<dynamic> call(String action,[Map<String,dynamic> args=const {}])async{
    if(!widget.canAccess()&&!['cancel','disconnect'].contains(action))throw StateError('Premium erişimi sona erdi.');
    return widget.channel.invokeMethod<dynamic>('cloudV64',{'provider':widget.provider,'action':action,'accountId':accountId,'folder':folder,'site':site,...args});
  }
  @override void initState(){
    super.initState();accountId=widget.initialAccount;
    WidgetsBinding.instance.addPostFrameCallback((_)=>unawaited(start()));
  }
  Future<void> start()async{
    if(!mounted)return;
    try{
      final a=rows(await call('accounts'));if(!mounted)return;setState(()=>accounts=a);
      if(widget.autoConnect){await connect(add:true);return;}
      if(accountId.isEmpty&&a.isNotEmpty)accountId=a.first['id'].toString();
      if(accountId.isEmpty){await connect(add:true);return;}
      await checkStatus();
      if(mounted&&(!connected||widget.provider=='Google Drive'&&!fullRead))await connect(add:false);
    }catch(e){if(mounted)setState(()=>failure=message(e));}
  }
  @override void dispose(){timer?.cancel();if(pending)unawaited(widget.channel.invokeMethod<void>('cloudV64',{'provider':widget.provider,'action':'cancel'}).catchError((_){}));searchController.dispose();super.dispose();}
  String message(Object e)=>_errorV664(e);
  String entryName(Map<String,dynamic> e)=>e['id']=='shared_with_me'?t('Benimle paylaşılanlar','Shared with me','Für mich freigegeben'):e['name'].toString();
  void toast(String msg){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(msg)));}
  Future<void> checkStatus()async{
    if(checking)return;checking=true;
    try{
      final r=map(await call('status'));if(!mounted)return;
      final wasPending=pending,wasConnected=connected,wasFull=fullRead;
      final a=rows(r['accounts']);
      if(wasPending&&addingAccountV665&&r['pending']!=true&&a.isNotEmpty&&(r['error']==null||r['error'].toString().contains('Sınırlı erişim'))){
        accountId=a.last['id'].toString();folders.clear();items=[];thumbs.clear();tempPaths.clear();nextCursor='';
      }
      final current=a.firstWhere((x)=>x['id']==accountId,orElse:()=>{});
      setState((){accounts=a;connected=current['connected']==true&&current['expired']!=true;pending=r['pending']==true;fullRead=current['fullRead']==true;configured=r['configured']!=false;failure=r['error']==null?null:_errorV664(r['error'].toString());});
      if(!pending){
        timer?.cancel();timer=null;
        final mutation=pendingMutationV665;
        pendingMutationV665=null;
        if(mutation!=null&&connected&&current['fullWrite']==true&&r['error']==null&&mutation['account']==accountId&&mutation['site']==site&&mutation['folder']==folder){
          await executeMutationV665(mutation);
          return;
        }
      }
      if(connected&&!pending&&(!wasConnected||wasPending||wasFull!=fullRead))await refresh();
    }catch(e){if(mounted)setState(()=>failure=message(e));}
    finally{checking=false;}
  }
  Future<void> connect({required bool add,bool write=false})async{
    if(busy||pending)return;
    addingAccountV665=add;
    if(!write)pendingMutationV665=null;
    setState((){pending=true;failure=null;});
    try{
      await call('connect',{'fullRead':true,'fullWrite':write,'clientId':_AccountV58.googleClientId,'accountId':add?'':accountId});
      await checkStatus();
      if(mounted&&pending){timer?.cancel();timer=Timer.periodic(const Duration(milliseconds:800),(_)=>unawaited(checkStatus()));}
    }catch(e){pendingMutationV665=null;if(mounted)setState((){pending=false;failure=message(e);});}
  }
  Future<void> switchAccount()async{
    final chosen=await showModalBottomSheet<String>(context:context,showDragHandle:true,isScrollControlled:true,builder:(ctx)=>SafeArea(child:Column(mainAxisSize:MainAxisSize.min,children:[
      ListTile(leading:_cloudLogoV663(widget.provider),title:Text(widget.provider,style:Theme.of(ctx).textTheme.titleLarge),subtitle:Text(t('Bağlı hesaplar','Connected accounts','Verbundene Konten'))),
      Flexible(child:ListView(shrinkWrap:true,children:[for(final a in accounts)ListTile(leading:_cloudProfileV663(a),title:Text((a['name']??a['email']??'').toString()),subtitle:Text((a['email']??'').toString()),trailing:a['id']==accountId?const Icon(Icons.check_circle,color:Colors.green):const Icon(Icons.chevron_right),onTap:()=>Navigator.pop(ctx,a['id'].toString()))])),
      Padding(padding:const EdgeInsets.fromLTRB(16,8,16,16),child:SizedBox(width:double.infinity,child:FilledButton.icon(onPressed:()=>Navigator.pop(ctx,'+'),icon:const Icon(Icons.person_add_alt_1),label:Text(t('Hesap ekle','Add account','Konto hinzufügen')))))
    ])));
    if(!mounted||chosen==null)return;
    if(chosen=='+'){await connect(add:true);return;}
    if(chosen==accountId)return;
    setState((){accountId=chosen;connected=false;fullRead=false;folders.clear();items=[];thumbs.clear();tempPaths.clear();nextCursor='';failure=null;query='';searchController.clear();});
    await checkStatus();if(mounted&&!connected)await connect(add:false);
  }
  Future<void> quota()async{
    try{final info=map(await call('account'));if(mounted)await _showQuotaV663(context,widget.provider,{...profile,...info});}
    catch(e){toast(message(e));}
  }
  Future<void> cancel()async{pendingMutationV665=null;try{await call('cancel');if(mounted)setState(()=>pending=false);await checkStatus();}catch(e){toast(message(e));}}
  Future<void> refresh({bool append=false})async{
    if(busy||pending||!connected||append&&nextCursor.isEmpty)return;
    setState((){busy=true;task=null;if(!append){items=[];nextCursor='';}});
    try{
      final r=map(await call('list',{'cursor':append?nextCursor:''}));
      if(!mounted)return;
      final old=append?items:<Map<String,dynamic>>[];
      final merged=<String,Map<String,dynamic>>{for(final e in old)e['id'].toString():e,for(final e in rows(r['items']))e['id'].toString():e};
      setState((){items=merged.values.toList();nextCursor=r['cursor']?.toString()??'';});
    }catch(e){if(mounted)setState(()=>failure=message(e));}
    finally{if(mounted)setState(()=>busy=false);}
  }
  void navigateFolder(Map<String,dynamic> e){setState((){folders.add(e);items=[];query='';searchController.clear();failure=null;});unawaited(refresh());}
  Future<void> breadcrumb(int index)async{
    if(busy||index==folders.length-1)return;setState((){folders.removeRange(index+1,folders.length);items=[];query='';searchController.clear();failure=null;});await refresh();
  }
  String type(Map<String,dynamic> e){
    if(e['folder']==true)return 'folders';
    final n=(e['name']??'').toString().toLowerCase(),m=(e['mime']??'').toString();
    if(n.endsWith('.pdf')||m=='application/pdf'||m.startsWith('application/vnd.google-apps.'))return 'pdf';
    if(m.startsWith('image/')||RegExp(r'\.(jpg|jpeg|png|webp|gif|bmp|heic|tiff)$').hasMatch(n))return 'images';
    return 'docs';
  }
  IconData iconFor(Map<String,dynamic> e)=>switch(type(e)){'folders'=>Icons.folder_rounded,'pdf'=>Icons.picture_as_pdf,'images'=>Icons.image_rounded,_=>Icons.description_rounded};
  String size(dynamic v){
    final n=v is num?v:-1;if(n<0)return '';if(n>=1073741824)return '${(n/1073741824).toStringAsFixed(1)} GB';if(n>=1048576)return '${(n/1048576).toStringAsFixed(1)} MB';if(n>=1024)return '${(n/1024).toStringAsFixed(1)} KB';return '$n B';
  }
  String metadata(Map<String,dynamic> e){
    final date=DateTime.tryParse((e['modified']??'').toString());
    return [if(e['folder']==true)t('Klasör','Folder','Ordner') else if(size(e['size']).isNotEmpty)size(e['size']),if(date!=null)date.toLocal().toIso8601String().substring(0,10),if(e['shared']==true)t('Paylaşılan','Shared','Geteilt'),if(e['favorite']==true)'★'].join(' • ');
  }
  String itemKey(Map<String,dynamic> e)=>'$accountId|$site|${e['id']}|${e['modified']}|${e['size']}';
  Future<Uint8List?> thumb(Map<String,dynamic> e){
    final k=itemKey(e);if(thumbs.length>160)thumbs.remove(thumbs.keys.first);
    return thumbs.putIfAbsent(k,()async{try{return await call('thumbnail',{'id':e['id'],'name':e['name'],'size':e['size'],'modified':e['modified'],'mime':e['mime'],'thumbnail':e['thumbnail']}) as Uint8List?;}catch(_){return null;}});
  }
  Widget thumbnail(Map<String,dynamic> e,{double width=52,double height=60}){
    final col=Theme.of(context).colorScheme;
    final fallback=Center(child:Icon(iconFor(e),size:width*.62,color:col.primary));
    return ClipRRect(borderRadius:BorderRadius.circular(9),child:SizedBox(width:width,height:height,child:ColoredBox(color:col.surfaceContainerHighest,child:!['pdf','images'].contains(type(e))?fallback:FutureBuilder<Uint8List?>(future:thumb(e),builder:(_,s)=>s.data==null?fallback:Image.memory(s.data!,fit:BoxFit.contain,errorBuilder:(_,__,___)=>fallback)))));
  }
  Future<String> fetch(Map<String,dynamic> e)async{
    final k=itemKey(e),old=tempPaths[itemKey(e)];
    if(old!=null&&File(old).existsSync())return old;
    if(e['downloadable']==false)throw StateError('Bu dosya için okuma/indirme izni yok.');
    final path=await call('download',{'id':e['id'],'name':e['name']}) as String;
    tempPaths[k]=path;return path;
  }
  Future<void> fileAction(Map<String,dynamic> e,String action)async{
    if(busy||pending)return;
    if(action=='favorite'){try{await call('favorite',{'id':e['id'],'value':e['favorite']!=true});if(mounted)setState(()=>e['favorite']=e['favorite']!=true);}catch(x){toast(message(x));}return;}
    if(['rename','delete','move','copy'].contains(action)){await mutate(e,action);return;}
    setState((){busy=true;task=t('Dosya hazırlanıyor…','Preparing file…','Datei wird vorbereitet…');failure=null;});
    try{
      final path=await fetch(e),name=path.split('/').last;
      if(!mounted)return;
      setState(()=>task=null);
      if(action=='open')await widget.onView(path,name);
      if(action=='archive'){await widget.onImport(path,name);toast(t('Tospik arşivine kaydedildi.','Saved to Tospik archive.','Im Tospik-Archiv gespeichert.'));}
      if(action=='download'){
        final ok=await widget.channel.invokeMethod<bool>('saveFile',{'sourcePath':path,'fileName':name,'mimeType':_cloudMime(name)});
        if(ok==true)toast(t('Dosya kaydedildi.','File saved.','Datei gespeichert.'));
      }
      if(action=='share')await widget.channel.invokeMethod<void>('shareFile',{'sourcePath':path,'mimeType':_cloudMime(name)});
      if(action=='tool'){Navigator.of(context).pop();await widget.onTool(path,name);}
    }catch(e){if(mounted)setState(()=>failure=message(e));}
    finally{if(mounted)setState((){busy=false;task=null;});}
  }
  bool compatibleV665(Map<String,dynamic> e){
    final mime=widget.selectMime;
    if(mime==null||mime=='*/*'||e['folder']==true)return true;
    final name=(e['name']??'').toString(), actual=(e['mime']??'').toString();
    if(mime=='application/pdf')return type(e)=='pdf';
    if(mime=='image/*')return type(e)=='images';
    return actual==mime||_cloudMime(name)==mime;
  }
  Future<void> open(Map<String,dynamic> e)async{
    if(busy||pending)return;
    if(e['folder']==true){navigateFolder(e);return;}
    if(widget.selectMime==null){await fileAction(e,'open');return;}
    if(!compatibleV665(e))return;
    final key=itemKey(e);
    if(widget.selectMultipleV668&&selectedV668.containsKey(key)){setState(()=>selectedV668.remove(key));return;}
    setState((){busy=true;failure=null;task=t('Dosya hazırlanıyor…','Preparing file…','Datei wird vorbereitet…');});
    try{
      final path=await fetch(e);
      if(!mounted)return;
      final file=File(path);
      if(!await file.exists())throw StateError('Seçilen dosya okunamadı.');
      if(!mounted)return;
      final length=await file.length();if(!mounted)return;
      setState(()=>busy=false);
      final item=_ToolInput(path,file.uri.pathSegments.last,length);
      if(widget.selectMultipleV668){setState(()=>selectedV668[key]=item);}else{Navigator.pop(context,< _ToolInput >[item]);}
    }catch(x){if(mounted)setState(()=>failure=message(x));}
    finally{if(mounted)setState((){busy=false;task=null;});}
  }
  Future<void> mutate(Map<String,dynamic> e,String action)async{
    if(widget.provider=='Google Drive'){
      final capability={'rename':'canRename','delete':'canTrash','copy':'canCopy','move':'canMove'}[action];
      if((profile['fullWrite']==true||e['appAuthorized']==true)&&capability!=null&&e[capability]==false){toast(_ui('DRIVE_ITEM_PERMISSION_DENIED'));return;}
    }
    String name=e['name'].toString(),target='';
    if(action=='rename'){
      final dot=e['folder']==true?-1:name.lastIndexOf('.');
      final extension=dot>0?name.substring(dot):'';
      final c=TextEditingController(text:dot>0?name.substring(0,dot):name);
      final form=GlobalKey<FormState>();
      final result=await showDialog<String>(context:context,builder:(ctx)=>AlertDialog(title:Text(t('Yeniden adlandır','Rename','Umbenennen')),content:Column(mainAxisSize:MainAxisSize.min,children:[
        ListTile(contentPadding:EdgeInsets.zero,leading:thumbnail(e),title:Text(name,maxLines:2,overflow:TextOverflow.ellipsis),subtitle:Text(metadata(e))),
        const SizedBox(height:12),Form(key:form,child:TextFormField(controller:c,autofocus:true,decoration:InputDecoration(labelText:t('Dosya adı','File name','Dateiname'),suffixText:extension,border:const OutlineInputBorder()),validator:(v)=>v==null||v.trim().isEmpty||v.contains('/')||v.contains(String.fromCharCode(92))?t('Geçerli bir ad girin','Enter a valid name','Gültigen Namen eingeben'):null))
      ]),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:Text(t('İptal','Cancel','Abbrechen'))),FilledButton.icon(onPressed:(){if(form.currentState!.validate())Navigator.pop(ctx,c.text.trim()+extension);},icon:const Icon(Icons.check),label:Text(t('Kaydet','Save','Speichern')))]));
      c.dispose();if(result==null||result.isEmpty||result==name)return;name=result;
    }else if(action=='delete'){
      final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:Text(t('Buluttaki dosya silinsin mi?','Delete cloud item?','Cloud-Datei löschen?')),content:Text(name),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:Text(t('İptal','Cancel','Abbrechen'))),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(t('Sil','Delete','Löschen')))]));if(ok!=true)return;
    }else{
      final chosen=await Navigator.push<String>(context,MaterialPageRoute(builder:(_)=>_CloudDestinationV662(channel:widget.channel,provider:widget.provider,accountId:accountId,site:site,sourceId:e['id'].toString(),sourceName:name,title:action=='copy'?t('Kopyalanacak klasör','Copy destination','Kopierziel'):t('Taşınacak klasör','Move destination','Verschiebeziel'))));
      if(chosen==null)return;target=chosen;
    }
    if(!mounted)return;
    final mutation=<String,dynamic>{'action':action,'id':e['id'],'name':name,'target':target,'account':accountId,'site':site,'folder':folder};
    if(widget.provider=='Google Drive'&&profile['fullWrite']!=true&&e['appAuthorized']!=true){
      pendingMutationV665=mutation;
      await connect(add:false,write:true);
      return;
    }
    await executeMutationV665(mutation);
  }
  Future<void> executeMutationV665(Map<String,dynamic> mutation)async{
    if(!mounted||busy||mutation['account']!=accountId||mutation['folder']!=folder||mutation['site']!=site)return;
    final action=mutation['action'] as String;
    setState((){busy=true;failure=null;});
    bool ok=false;
    try{await call(action,{'id':mutation['id'],'name':mutation['name'],'target':mutation['target']});ok=true;toast(action=='copy'&&['OneDrive','SharePoint'].contains(widget.provider)?t('Kopyalama isteği gönderildi.','Copy requested.','Kopie angefordert.'):t('İşlem tamamlandı.','Action completed.','Vorgang abgeschlossen.'));}
    catch(e){if(mounted)setState(()=>failure=message(e));}
    finally{if(mounted)setState(()=>busy=false);}
    if(ok&&mounted)await refresh();
  }
  Future<void> upload()async{
    if(busy||!writableLocation)return;
    final choice=await showModalBottomSheet<String>(context:context,showDragHandle:true,builder:(ctx)=>SafeArea(child:Column(mainAxisSize:MainAxisSize.min,children:[
      ListTile(leading:const Icon(Icons.phone_android),title:Text(t('Telefondan dosya yükle','Upload from device','Vom Gerät hochladen')),onTap:()=>Navigator.pop(ctx,'device')),
      ListTile(leading:const Icon(Icons.folder_copy_outlined),title:Text(t('Tospik arşivinden yükle','Upload from Tospik archive','Aus Tospik-Archiv hochladen')),onTap:()=>Navigator.pop(ctx,'archive')),
      ListTile(leading:const Icon(Icons.create_new_folder_outlined),title:Text(t('Yeni klasör','New folder','Neuer Ordner')),onTap:()=>Navigator.pop(ctx,'mkdir')),
    ])));
    if(choice==null||!mounted)return;
    if(choice=='mkdir'){
      final c=TextEditingController();final name=await showDialog<String>(context:context,builder:(ctx)=>AlertDialog(title:Text(t('Yeni klasör','New folder','Neuer Ordner')),content:TextField(controller:c,autofocus:true),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:Text(t('İptal','Cancel','Abbrechen'))),FilledButton(onPressed:()=>Navigator.pop(ctx,c.text.trim()),child:Text(t('Oluştur','Create','Erstellen')))]));c.dispose();
      if(name==null||name.isEmpty||!mounted)return;
      setState(()=>busy=true);bool ok=false;
      try{await call('mkdir',{'name':name});ok=true;}catch(e){if(mounted)setState(()=>failure=message(e));}
      finally{if(mounted)setState(()=>busy=false);}if(ok&&mounted)await refresh();return;
    }
    List<_ToolInput> files=[];
    if(choice=='device'){try{files=await widget.onPicker();}catch(e){toast(message(e));return;}}
    else{
      final archive=widget.archive.where((x)=>File(x.path).existsSync()).toList();
      if(archive.isEmpty){toast(t('Tospik arşivi boş.','Tospik archive is empty.','Tospik-Archiv ist leer.'));return;}
      final item=await showModalBottomSheet<ProcessedItem>(context:context,showDragHandle:true,builder:(ctx)=>SafeArea(child:ListView(shrinkWrap:true,children:[for(final x in archive)ListTile(leading:const Icon(Icons.description_outlined),title:Text(x.name),onTap:()=>Navigator.pop(ctx,x))])));
      if(item!=null)files=[_ToolInput(item.path,item.name,null)];
    }
    if(files.isEmpty||!mounted)return;setState((){busy=true;failure=null;task=t('Yükleniyor…','Uploading…','Wird hochgeladen…');});
    int count=0;
    try{for(final f in files){await call('upload',{'path':f.path,'name':f.name});count++;}}
    catch(e){if(mounted)setState(()=>failure=message(e));}
    finally{if(mounted)setState((){busy=false;task=null;});}
    if(count>0&&mounted){toast('$count '+t('dosya yüklendi.','file(s) uploaded.','Datei(en) hochgeladen.'));await refresh();}
  }
  Future<void> manualSite()async{
    final c=TextEditingController();final url=await showDialog<String>(context:context,builder:(ctx)=>AlertDialog(title:Text(t('SharePoint site adresi','SharePoint site URL','SharePoint-Website-URL')),content:TextField(controller:c,keyboardType:TextInputType.url,decoration:const InputDecoration(hintText:'https://firma.sharepoint.com/sites/...')),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:Text(t('İptal','Cancel','Abbrechen'))),FilledButton(onPressed:()=>Navigator.pop(ctx,c.text.trim()),child:Text(t('Aç','Open','Öffnen')))]));c.dispose();
    if(url==null||url.isEmpty||!mounted)return;final u=Uri.tryParse(url);
    if(u==null||u.scheme!='https'||!u.host.endsWith('.sharepoint.com')){toast(t('Geçerli SharePoint adresi girin.','Enter a valid SharePoint URL.','Gültige SharePoint-URL eingeben.'));return;}
    setState((){folders.clear();folders.add({'id':url,'kind':'site','name':u.pathSegments.isEmpty?u.host:u.pathSegments.last,'folder':true});failure=null;});await refresh();
  }
  Future<void> disconnect()async{
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:Text(t('Hesabı kaldır?','Disconnect account?','Konto trennen?')),content:Text(t('Bulut dosyaları silinmez.','Cloud files will not be deleted.','Cloud-Dateien werden nicht gelöscht.')),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:Text(t('İptal','Cancel','Abbrechen'))),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(t('Kaldır','Disconnect','Trennen')))]));
    if(ok!=true||!mounted)return;try{await call('disconnect');if(mounted)Navigator.pop(context);}catch(e){toast(message(e));}
  }
  List<PopupMenuEntry<String>> menu(Map<String,dynamic> e){
    final dir=e['folder']==true,virtual=['site','drive','virtual'].contains(e['kind']);
    return [if(!dir)...[
      PopupMenuItem(value:'open',child:_cloudActionV663(Icons.visibility_outlined,Colors.blue,Text(t('Aç ve önizle','Open & preview','Öffnen & Vorschau')))),
      PopupMenuItem(value:'tool',child:_cloudActionV663(Icons.auto_fix_high,Colors.purple,Text(t('Araçlarla işle','Use tools','Werkzeuge verwenden')))),
      PopupMenuItem(value:'archive',child:_cloudActionV663(Icons.folder_copy_outlined,Colors.teal,Text(t('Tospik arşivine kaydet','Save to Tospik','In Tospik speichern')))),
      PopupMenuItem(value:'download',child:_cloudActionV663(Icons.download_rounded,Colors.indigo,Text(t('Telefona indir','Save to device','Auf Gerät speichern')))),
      PopupMenuItem(value:'share',child:_cloudActionV663(Icons.share_outlined,Colors.cyan,Text(t('Paylaş','Share','Teilen')))),
    ],if(!virtual)...[
      PopupMenuItem(value:'favorite',child:_cloudActionV663(Icons.star_rounded,Colors.amber,Text(e['favorite']==true?t('Favoriden kaldır','Remove favorite','Favorit entfernen'):t('Favoriye ekle','Favorite','Favorit hinzufügen')))),
      if((widget.provider=='Google Drive'&&profile['fullWrite']!=true&&e['appAuthorized']!=true||e['canRename']!=false))PopupMenuItem(value:'rename',child:_cloudActionV663(Icons.drive_file_rename_outline,Colors.orange,Text(t('Yeniden adlandır','Rename','Umbenennen')))),
      if((!dir||widget.provider=='Dropbox')&&(widget.provider=='Google Drive'&&profile['fullWrite']!=true&&e['appAuthorized']!=true||e['canCopy']!=false))PopupMenuItem(value:'copy',child:_cloudActionV663(Icons.content_copy_rounded,Colors.blue,Text(t('Kopyala','Copy','Kopieren')))),
      if(folder!='shared_with_me'&&(widget.provider=='Google Drive'&&profile['fullWrite']!=true&&e['appAuthorized']!=true||e['canMove']!=false))PopupMenuItem(value:'move',child:_cloudActionV663(Icons.drive_file_move_outline,Colors.teal,Text(t('Taşı','Move','Verschieben')))),
      if((widget.provider=='Google Drive'&&profile['fullWrite']!=true&&e['appAuthorized']!=true||e['canTrash']!=false))PopupMenuItem(value:'delete',child:_cloudActionV663(Icons.delete_outline,Colors.red,Text(t('Sil','Delete','Löschen'),style:TextStyle(color:Theme.of(context).colorScheme.error)))),
    ]];
  }
  Widget entryMenu(Map<String,dynamic> e)=>widget.selectMime!=null?Icon(e['folder']==true?Icons.chevron_right:widget.selectMultipleV668?(selectedV668.containsKey(itemKey(e))?Icons.check_circle:Icons.radio_button_unchecked):Icons.add_circle_outline,color:selectedV668.containsKey(itemKey(e))?Theme.of(context).colorScheme.primary:null):['site','drive','virtual'].contains(e['kind'])?const Icon(Icons.chevron_right):PopupMenuButton<String>(enabled:!busy&&!pending,itemBuilder:(_)=>menu(e),onSelected:(v)=>unawaited(fileAction(e,v)));
  @override Widget build(BuildContext context){
    final col=Theme.of(context).colorScheme;
    final visible=items.where((e)=>compatibleV665(e)&&(filter=='all'||filter=='favorites'&&e['favorite']==true||type(e)==filter)&&e['name'].toString().toLowerCase().contains(query.toLowerCase())).toList()
      ..sort((a,b){final n=(b['folder']==true?1:0)-(a['folder']==true?1:0);if(n!=0)return n;return switch(sort){'date'=>(b['modified']??'').toString().compareTo((a['modified']??'').toString()),'size'=>((b['size'] as num?)??-1).compareTo((a['size'] as num?)??-1),_=>naturalFileCompareV64(a['name'].toString(),b['name'].toString())};});
    final title=folders.isEmpty?widget.provider:entryName(folders.last);
    return PopScope(canPop:folders.isEmpty&&!busy,onPopInvokedWithResult:(didPop,_) {if(!didPop&&!busy&&folders.isNotEmpty)unawaited(breadcrumb(folders.length-2));},child:Scaffold(
      appBar:AppBar(leading:IconButton(icon:const Icon(Icons.arrow_back),onPressed:busy?null:(){if(folders.isNotEmpty){unawaited(breadcrumb(folders.length-2));}else{Navigator.pop(context);}}),title:Row(children:[_cloudLogoV663(widget.provider,size:30),const SizedBox(width:9),Expanded(child:Text(title,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontWeight:FontWeight.w700)))]),actions:[
        if(connected)IconButton(icon:const Icon(Icons.refresh),tooltip:t('Yenile','Refresh','Aktualisieren'),onPressed:busy?null:()=>refresh()),
        if(connected)IconButton(icon:Icon(grid?Icons.view_list:Icons.grid_view),onPressed:()=>setState(()=>grid=!grid)),
        PopupMenuButton<String>(enabled:!busy&&!pending,onSelected:(v){if(v=='site')manualSite();if(v=='add')connect(add:true);if(v=='disconnect')disconnect();if(v=='refresh')connect(add:false);if(v=='quota')quota();},itemBuilder:(_)=>[
          PopupMenuItem(value:'add',child:Text(t('Hesap ekle','Add account','Konto hinzufügen'))),
          if(widget.provider=='SharePoint'&&connected)PopupMenuItem(value:'site',child:Text(t('Site adresiyle aç','Open site URL','Website-URL öffnen'))),
          if(accountId.isNotEmpty)PopupMenuItem(value:'refresh',child:Text(t('İzinleri yenile','Renew access','Zugriff erneuern'))),
          if(accountId.isNotEmpty)PopupMenuItem(value:'quota',child:Text(t('Depo kapasitesi','Storage quota','Speicherplatz'))),
          if(accountId.isNotEmpty)PopupMenuItem(value:'disconnect',child:Text(t('Hesabı kaldır','Disconnect','Konto trennen'))),
        ])
      ]),
      floatingActionButton:widget.selectMime==null&&writableLocation?FloatingActionButton(heroTag:'cloud-upload-v662',onPressed:busy?null:upload,child:const Icon(Icons.add)):null,
      bottomNavigationBar:widget.selectMime!=null?(widget.selectMultipleV668?SafeArea(child:Padding(padding:const EdgeInsets.fromLTRB(12,6,12,10),child:Row(children:[IconButton(tooltip:_ui('Temizle'),onPressed:busy||selectedV668.isEmpty?null:()=>setState(selectedV668.clear),icon:const Icon(Icons.clear_all)),Expanded(child:FilledButton(onPressed:busy||selectedV668.isEmpty?null:()=>Navigator.pop(context,selectedV668.values.toList()),child:_UiText('${_ui('Tamam')} (${selectedV668.length})')))]))):null):NavigationBar(selectedIndex:1,onDestinationSelected:busy?null:(i){Navigator.pop(context);widget.onTab(i);},destinations:[
        NavigationDestination(icon:const Icon(Icons.home_outlined),label:t('Ana Sayfa','Home','Start')),
        NavigationDestination(icon:const Icon(Icons.folder_open),label:t('Dosyalar','Files','Dateien')),
        NavigationDestination(icon:const Icon(Icons.build_outlined),label:t('Araçlar','Tools','Werkzeuge')),
        NavigationDestination(icon:const Icon(Icons.document_scanner_outlined),label:t('Tarayıcı','Scanner','Scanner')),
        NavigationDestination(icon:const Icon(Icons.settings_outlined),label:t('Ayarlar','Settings','Einstellungen')),
      ]),
      body:SafeArea(child:Column(children:[
        if(pending||busy)const LinearProgressIndicator(),
        if(widget.testAccess)Padding(padding:const EdgeInsets.fromLTRB(12,2,12,2),child:Text(t('Premium test erişimi • Gerçek abonelik veya ödeme değildir.','Premium test access • Not a real subscription or payment.','Premium-Testzugang • Kein echtes Abonnement und keine Zahlung.'),style:Theme.of(context).textTheme.labelSmall)),
        if(pending&&connected)TextButton(onPressed:cancel,child:Text(t('İptal','Cancel','Abbrechen'))),
        if(task!=null)Padding(padding:const EdgeInsets.all(8),child:Text(task!)),
        if(failure!=null)Padding(padding:const EdgeInsets.all(10),child:Text(failure!,style:TextStyle(color:col.error))),
        if(!connected)Expanded(child:Center(child:Column(mainAxisSize:MainAxisSize.min,children:[
          Icon(Icons.cloud_outlined,color:col.primary,size:64),
          if(pending)Text(t('Hesap bağlantısı bekleniyor…','Waiting for account…','Kontoverbindung ausstehend…')),
          if(!pending)FilledButton.icon(onPressed:configured?()=>connect(add:accountId.isEmpty):null,icon:const Icon(Icons.login),label:Text(t('Hesap bağla','Connect account','Konto verbinden'))),
          if(pending)TextButton(onPressed:cancel,child:Text(t('İptal','Cancel','Abbrechen'))),
        ])))else ...[
          if(widget.provider=='Google Drive'&&!fullRead)ListTile(dense:true,leading:const Icon(Icons.info_outline),title:Text(t('Sınırlı erişim','Limited access','Eingeschränkter Zugriff')),trailing:TextButton(onPressed:busy||pending?null:()=>connect(add:false),child:Text(t('İzinleri yenile','Renew access','Erneuern')))),
          Padding(padding:const EdgeInsets.fromLTRB(12,6,12,4),child:Card(elevation:0,color:col.surfaceContainerHighest,child:Padding(padding:const EdgeInsets.all(8),child:Row(children:[
            Expanded(child:InkWell(borderRadius:BorderRadius.circular(12),onTap:busy||pending?null:switchAccount,child:Row(children:[_cloudProfileV663(profile),const SizedBox(width:9),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text((profile['name']??widget.provider).toString(),maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontWeight:FontWeight.w700)),Text((profile['email']??'').toString(),maxLines:1,overflow:TextOverflow.ellipsis,style:Theme.of(context).textTheme.bodySmall)])),const Icon(Icons.expand_more)]))),
            TextButton(onPressed:busy||pending?null:()=>connect(add:true),child:Text(t('Hesap ekle','Add account','Konto hinzufügen'),style:const TextStyle(fontWeight:FontWeight.w700))),
          ])))),

          SizedBox(height:38,child:ListView(scrollDirection:Axis.horizontal,padding:const EdgeInsets.symmetric(horizontal:10),children:[
            if(folders.isEmpty)Padding(padding:const EdgeInsets.symmetric(horizontal:10),child:Center(child:Text(widget.provider,style:TextStyle(color:col.primary,fontWeight:FontWeight.bold)))) else TextButton(onPressed:busy?null:()=>breadcrumb(-1),child:Text(widget.provider)),
            for(int i=0;i<folders.length;i++)...[
              const Icon(Icons.chevron_right,size:16),
              if(i==folders.length-1)Padding(padding:const EdgeInsets.symmetric(horizontal:10),child:Center(child:Text(entryName(folders[i]),style:TextStyle(color:col.primary,fontWeight:FontWeight.bold)))) else TextButton(onPressed:busy?null:()=>breadcrumb(i),child:Text(entryName(folders[i]))),
            ]
          ])),
          Padding(padding:const EdgeInsets.symmetric(horizontal:12),child:Row(children:[
            Expanded(child:TextField(controller:searchController,onChanged:(v)=>setState(()=>query=v),decoration:InputDecoration(isDense:true,prefixIcon:const Icon(Icons.search),hintText:t('Bu konumda ara','Search this folder','In diesem Ordner suchen'),border:const OutlineInputBorder()))),
            PopupMenuButton<String>(icon:const Icon(Icons.sort),onSelected:(v)=>setState(()=>sort=v),itemBuilder:(_)=>[PopupMenuItem(value:'name',child:Text(t('Ad','Name','Name'))),PopupMenuItem(value:'date',child:Text(t('Tarih','Date','Datum'))),PopupMenuItem(value:'size',child:Text(t('Boyut','Size','Größe')))])
          ])),
          SizedBox(height:46,child:ListView(scrollDirection:Axis.horizontal,padding:const EdgeInsets.symmetric(horizontal:12),children:[for(final e in {'all':t('Tümü','All','Alle'),'folders':t('Klasörler','Folders','Ordner'),'pdf':'PDF','images':t('Resimler','Images','Bilder'),'docs':t('Belgeler','Documents','Dokumente'),'favorites':t('Favoriler','Favorites','Favoriten')}.entries)Padding(padding:const EdgeInsets.only(right:6),child:ChoiceChip(label:Text(e.value),selected:filter==e.key,onSelected:(_)=>setState(()=>filter=e.key)))])),
          Expanded(child:visible.isEmpty&&!busy?Center(child:Text(t('Bu konumda dosya bulunamadı.','No files in this location.','Keine Dateien an diesem Ort.'))):grid?GridView.builder(padding:const EdgeInsets.fromLTRB(10,4,10,78),gridDelegate:const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:2,childAspectRatio:.88,crossAxisSpacing:8,mainAxisSpacing:8),itemCount:visible.length,itemBuilder:(_,i){final e=visible[i];return Card(child:InkWell(onTap:busy?null:()=>open(e),child:Column(children:[Expanded(child:Padding(padding:const EdgeInsets.all(6),child:thumbnail(e,width:130,height:140))),Padding(padding:const EdgeInsets.only(left:8),child:Row(children:[Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(entryName(e),maxLines:2,overflow:TextOverflow.ellipsis),Text(metadata(e),maxLines:1,overflow:TextOverflow.ellipsis,style:Theme.of(context).textTheme.bodySmall)])),entryMenu(e)]))])));}):ListView.separated(padding:const EdgeInsets.only(bottom:78),itemCount:visible.length,separatorBuilder:(_,__)=>const Divider(height:1,indent:80),itemBuilder:(_,i){final e=visible[i];return ListTile(leading:thumbnail(e),title:Text(entryName(e),maxLines:2,overflow:TextOverflow.ellipsis),subtitle:Text(metadata(e)),trailing:entryMenu(e),onTap:busy?null:()=>open(e));})),
          if(nextCursor.isNotEmpty)TextButton(onPressed:busy?null:()=>refresh(append:true),child:Text(t('Daha fazla dosya göster','Load more files','Weitere Dateien laden'))),
        ]
      ]))
    ));
  }
}

String _cloudMime(String name){
  final n=name.toLowerCase();
  if(n.endsWith('.pdf'))return 'application/pdf';
  if(n.endsWith('.jpg')||n.endsWith('.jpeg'))return 'image/jpeg';
  if(n.endsWith('.png'))return 'image/png';
  if(n.endsWith('.webp'))return 'image/webp';
  if(n.endsWith('.gif'))return 'image/gif';
  if(n.endsWith('.bmp'))return 'image/bmp';
  if(n.endsWith('.heic'))return 'image/heic';
  if(n.endsWith('.svg'))return 'image/svg+xml';
  if(n.endsWith('.txt'))return 'text/plain';
  if(n.endsWith('.csv'))return 'text/csv';
  if(n.endsWith('.md'))return 'text/markdown';
  if(n.endsWith('.html'))return 'text/html';
  if(n.endsWith('.rtf'))return 'application/rtf';
  if(n.endsWith('.epub'))return 'application/epub+zip';
  if(n.endsWith('.docx'))return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
  if(n.endsWith('.xlsx'))return 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
  if(n.endsWith('.pptx'))return 'application/vnd.openxmlformats-officedocument.presentationml.presentation';
  return 'application/octet-stream';
}

class _CloudDestinationV662 extends StatefulWidget{
  final MethodChannel channel;final String provider,accountId,site,sourceId,sourceName,title;
  const _CloudDestinationV662({required this.channel,required this.provider,required this.accountId,required this.site,required this.sourceId,required this.sourceName,required this.title});
  @override State<_CloudDestinationV662> createState()=>_CloudDestinationV662State();
}
class _CloudDestinationV662State extends State<_CloudDestinationV662>{
  final stack=<Map<String,dynamic>>[];List<Map<String,dynamic>> entries=[];bool busy=false;String? error;String cursor='';
  String get folder=>stack.isEmpty?'':stack.last['id'].toString();
  @override void initState(){super.initState();unawaited(load());}
  Future<void> load({bool append=false})async{
    if(busy)return;setState((){busy=true;error=null;});
    try{
      final r=Map<String,dynamic>.from(await widget.channel.invokeMethod<dynamic>('cloudV64',{'provider':widget.provider,'accountId':widget.accountId,'site':widget.site,'folder':folder,'action':'list','cursor':append?cursor:''}) as Map);
      final list=(r['items'] as List? ?? []).map((x)=>Map<String,dynamic>.from(x as Map)).where((e)=>e['folder']==true&&e['id']!=widget.sourceId&&!['site','drive','virtual'].contains(e['kind'])).toList();
      if(mounted)setState((){entries=append?[...entries,...list]:list;cursor=r['cursor']?.toString()??'';});
    }catch(e){if(mounted)setState(()=>error=_errorV664(e));}
    finally{if(mounted)setState(()=>busy=false);}
  }
  String t(String tr,String en,String de)=>switch(Localizations.localeOf(context).languageCode){'tr'=>tr,'de'=>de,_=>en};
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(widget.title)),body:Column(children:[
    if(busy)const LinearProgressIndicator(),
    Card(margin:const EdgeInsets.all(12),child:ListTile(leading:_cloudLogoV663(widget.provider),title:Text(widget.sourceName,maxLines:2,overflow:TextOverflow.ellipsis),subtitle:Text(widget.provider))),
    if(error!=null)Padding(padding:const EdgeInsets.all(12),child:Text(error!,style:TextStyle(color:Theme.of(context).colorScheme.error))),
    ListTile(leading:IconButton(icon:const Icon(Icons.arrow_upward),onPressed:stack.isEmpty||busy?null:(){setState(()=>stack.removeLast());load();}),title:Text(stack.isEmpty?t('Kök klasör','Root folder','Stammordner'):stack.last['name'].toString()),subtitle:Text([widget.provider,...stack.map((e)=>e['name'].toString())].join(' / '),maxLines:2,overflow:TextOverflow.ellipsis)),
    Expanded(child:entries.isEmpty&&!busy?Center(child:Text(t('Alt klasör yok','No subfolders','Keine Unterordner'))):ListView.builder(padding:const EdgeInsets.symmetric(horizontal:12),itemCount:entries.length,itemBuilder:(_,i)=>Card(elevation:0,child:ListTile(leading:const Icon(Icons.folder_rounded,color:Colors.amber,size:38),title:Text(entries[i]['name'].toString()),trailing:const Icon(Icons.chevron_right),onTap:busy?null:(){setState(()=>stack.add(entries[i]));load();})))),
    if(cursor.isNotEmpty)TextButton(onPressed:busy?null:()=>load(append:true),child:Text(t('Daha fazla','Load more','Mehr laden'))),
    SafeArea(child:Padding(padding:const EdgeInsets.all(16),child:SizedBox(width:double.infinity,child:FilledButton.icon(onPressed:busy||error!=null?null:()=>Navigator.pop(context,folder),icon:const Icon(Icons.check_circle_outline),label:Text(t('Bu klasörü seç','Select this folder','Diesen Ordner wählen'))))))
  ]));
}

/// Original round, layered metal medallion. Path-based drawing stays crisp at tiny sizes.
class _GoldCrownV662 extends StatelessWidget{
  final double size;final bool dark;
  const _GoldCrownV662({super.key,required this.size,this.dark=false});
  @override Widget build(BuildContext context)=>Semantics(label:'Premium',child:SizedBox(width:size,height:size,child:CustomPaint(painter:_GoldCrownPainterV662(dark))));
}
class _GoldCrownPainterV662 extends CustomPainter{
  final bool dark;const _GoldCrownPainterV662(this.dark);
  @override void paint(Canvas canvas,Size size){
    canvas.save();canvas.scale(size.width/100,size.height/100);
    final rect=Rect.fromCircle(center:const Offset(50,49),radius:45);
    final rim=Paint()..shader=const LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:[Color(0xFFFFFCD8),Color(0xFFD8A935),Color(0xFF754200),Color(0xFFFFDD82),Color(0xFFAA6908)],stops:[0,.28,.52,.76,1]).createShader(rect);
    canvas.drawCircle(const Offset(50,52),46,Paint()..color=const Color(0x55482A00)..maskFilter=const MaskFilter.blur(BlurStyle.normal,2));
    canvas.drawCircle(const Offset(50,49),45,rim);
    canvas.drawCircle(const Offset(50,49),40,Paint()..shader=RadialGradient(center:const Alignment(-.35,-.65),colors:dark?const [Color(0xFF535555),Color(0xFF131617),Color(0xFF080B0D)]:const [Color(0xFFFFF3B4),Color(0xFFDFAC3A),Color(0xFF9C5C05)]).createShader(rect));
    canvas.drawCircle(const Offset(50,49),39,Paint()..style=PaintingStyle.stroke..strokeWidth=1.3..color=const Color(0x99FFF4C0));
    final crown=Path()..moveTo(20,33)..lineTo(36,43)..lineTo(50,21)..lineTo(64,43)..lineTo(80,33)..lineTo(72,65)..quadraticBezierTo(50,70,28,65)..close();
    canvas.save();canvas.translate(0,3);canvas.drawPath(crown,Paint()..color=const Color(0x990B0906));canvas.restore();
    final gold=Paint()..shader=const LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:[Color(0xFFFFF9C9),Color(0xFFFFD35B),Color(0xFF9A5A04),Color(0xFFF9D16A),Color(0xFFB36B04)],stops:[0,.26,.56,.78,1]).createShader(const Rect.fromLTRB(20,20,80,74));
    canvas.drawPath(crown,gold);canvas.drawPath(crown,Paint()..style=PaintingStyle.stroke..strokeWidth=1.6..color=const Color(0xFFFCE59A));
    final facet=Path()..moveTo(50,23)..lineTo(50,64)..lineTo(29,63)..lineTo(21,34)..lineTo(36,44)..close();
    canvas.drawPath(facet,Paint()..color=const Color(0x33FFFFFF));
    final base=RRect.fromRectAndRadius(const Rect.fromLTRB(28,69,72,76),const Radius.circular(3));
    canvas.drawRRect(base,gold);canvas.drawRRect(base,Paint()..style=PaintingStyle.stroke..strokeWidth=1.2..color=const Color(0xFFF7D77B));
    final jewel=Path()..moveTo(50,45)..lineTo(57,53)..lineTo(50,61)..lineTo(43,53)..close();
    canvas.drawPath(jewel,Paint()..color=dark?const Color(0xFF141719):const Color(0xFF9F5F12));canvas.drawPath(jewel,Paint()..style=PaintingStyle.stroke..strokeWidth=1.3..color=const Color(0xFFFFEEB5));
    for(final point in const [Offset(20,32),Offset(50,20),Offset(80,32)]){
      canvas.drawCircle(point,4.7,gold);canvas.drawCircle(point.translate(-1,-1),1.6,Paint()..color=const Color(0xFFFFFBE2));
    }
    canvas.drawArc(const Rect.fromLTRB(9,8,91,90),3.7,1.25,false,Paint()..color=const Color(0xAAFFFFFF)..style=PaintingStyle.stroke..strokeWidth=2.2..strokeCap=StrokeCap.round);
    canvas.restore();
  }
  @override bool shouldRepaint(covariant _GoldCrownPainterV662 old)=>old.dark!=dark;
}

Widget _cloudLogoV663(String provider,{double size=40}){
  final asset=const {'Google Drive':'drive','Dropbox':'dropbox','OneDrive':'onedrive','SharePoint':'sharepoint'}[provider];
  return Image.asset('assets/cloud_v598/$asset.png',width:size,height:size,fit:BoxFit.contain,errorBuilder:(_,__,___)=>Icon(Icons.cloud_outlined,size:size));
}
Widget _cloudProfileV663(Map<String,dynamic> info){
  final name=(info['name']??info['email']??'').toString().trim(),photo=(info['photo']??'').toString();
  final fallback=name.isEmpty?const Icon(Icons.person_outline):Text(name.substring(0,1).toUpperCase());
  return CircleAvatar(radius:20,foregroundImage:Uri.tryParse(photo)?.scheme=='https'?NetworkImage(photo):null,onForegroundImageError:Uri.tryParse(photo)?.scheme=='https'?(_,__){}:null,child:fallback);
}
Widget _cloudActionV663(IconData icon,Color color,Widget label)=>Row(children:[
  Container(width:34,height:34,decoration:BoxDecoration(borderRadius:BorderRadius.circular(10),gradient:LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:[color.withOpacity(.16),color.withOpacity(.32)])),child:Icon(icon,color:color,size:21)),
  const SizedBox(width:12),Expanded(child:label),
]);
String _quotaBytesV663(num n){
  if(n<0)return '—';
  if(n>=1073741824)return '${(n/1073741824).toStringAsFixed(2)} GB';
  if(n>=1048576)return '${(n/1048576).toStringAsFixed(2)} MB';
  if(n>=1024)return '${(n/1024).toStringAsFixed(1)} KB';
  return '$n B';
}
Future<void> _showQuotaV663(BuildContext context,String provider,Map<String,dynamic> info,{Widget? avatar})async{
  final used=(info['used'] as num?)??-1,total=(info['total'] as num?)??-1;
  final known=used>=0&&total>0;
  final ratio=known?(used/total).clamp(0.0,1.0).toDouble():0.0;
  String t(String tr,String en,String de)=>switch(Localizations.localeOf(context).languageCode){'tr'=>tr,'de'=>de,_=>en};
  await showModalBottomSheet<void>(context:context,isScrollControlled:true,showDragHandle:true,builder:(ctx){
    final col=Theme.of(ctx).colorScheme;
    return SafeArea(child:SingleChildScrollView(padding:const EdgeInsets.fromLTRB(20,0,20,24),child:Column(mainAxisSize:MainAxisSize.min,children:[
      ListTile(contentPadding:EdgeInsets.zero,leading:_cloudLogoV663(provider),title:Text(t('Depolama alanı','Storage','Speicherplatz'),style:Theme.of(ctx).textTheme.titleLarge?.copyWith(fontWeight:FontWeight.bold)),subtitle:Text(provider),trailing:avatar??_cloudProfileV663(info)),
      Text((info['email']??info['name']??'').toString(),maxLines:2,overflow:TextOverflow.ellipsis),
      const SizedBox(height:24),SizedBox(width:158,height:158,child:Stack(alignment:Alignment.center,children:[
        SizedBox.expand(child:CircularProgressIndicator(value:1,strokeWidth:14,color:col.surfaceContainerHighest)),
        if(known)SizedBox.expand(child:CircularProgressIndicator(value:ratio,strokeWidth:14,color:col.primary,strokeCap:StrokeCap.round)),
        Column(mainAxisSize:MainAxisSize.min,children:[Text(known?'${(used/total*100).toStringAsFixed(1)}%':'—',style:Theme.of(ctx).textTheme.headlineMedium?.copyWith(fontWeight:FontWeight.bold)),Text(t('Kullanılan','Used','Belegt'))])
      ])),const SizedBox(height:24),
      for(final row in [(t('Kullanılan','Used','Belegt'),used,col.primary),(t('Boş alan','Available','Frei'),known?math.max(0,total-used):-1,Colors.teal),(t('Toplam','Total','Gesamt'),total,col.onSurfaceVariant)])
        Padding(padding:const EdgeInsets.only(bottom:8),child:Row(children:[Icon(Icons.circle,size:12,color:row.$3),const SizedBox(width:10),Expanded(child:Text(row.$1)),Text(_quotaBytesV663(row.$2),style:const TextStyle(fontWeight:FontWeight.w700))])),
      if(!known)Text(t('Sağlayıcı bu hesap için toplam kapasite bilgisi döndürmedi.','The provider did not return a total quota for this account.','Der Anbieter hat kein Gesamtkontingent für dieses Konto zurückgegeben.')),
      const SizedBox(height:14),SizedBox(width:double.infinity,child:FilledButton(onPressed:()=>Navigator.pop(ctx),child:Text(t('Kapat','Close','Schließen'))))
    ])));
  });
}
