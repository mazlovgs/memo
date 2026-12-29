part of 'main.dart';

String _smartTextV669(String tr,String en,String de)=>switch(UiStringsV472.language){'en'=>en,'de'=>de,_=>tr};
String _smartCategoryV669(String id)=>switch(id){
  'groceries'=>_smartTextV669('Market','Groceries','Lebensmittel'),
  'health'=>_smartTextV669('Sağlık','Health','Gesundheit'),
  'transport'=>_smartTextV669('Ulaşım','Transport','Verkehr'),
  'food'=>_smartTextV669('Restoran','Restaurant','Gastronomie'),
  'receipt'=>_smartTextV669('Fiş / fatura','Receipt / invoice','Beleg / Rechnung'),
  'form'=>_smartTextV669('Form','Form','Formular'),
  'resume'=>_smartTextV669('Özgeçmiş','Resume','Lebenslauf'),
  'contract'=>_smartTextV669('Sözleşme','Contract','Vertrag'),
  _=>_smartTextV669('Belirlenemedi','Unknown','Unbekannt')
};
String _stageNameV669(String id)=>switch(id){
  'blank'=>_smartTextV669('Boş sayfaları kaldır','Remove blank pages','Leerseiten entfernen'),
  'ocr'=>'OCR PDF',
  'compress'=>_smartTextV669('Sıkıştır','Compress','Komprimieren'),
  'pdfa'=>_smartTextV669('PDF/A adayı','PDF/A candidate','PDF/A-Kandidat'),
  'txt'=>_smartTextV669('Metni dışa aktar','Export text','Text exportieren'),
  _=>id
};
class _SmartDestinationV669{
  final String? path,tool;
  const _SmartDestinationV669({this.path,this.tool});
}
class _SmartHubV669 extends StatefulWidget{
  const _SmartHubV669({required this.channel,required this.pick});
  final MethodChannel channel;
  final Future<List<_ToolInput>> Function(String,bool) pick;
  @override State<_SmartHubV669> createState()=>_SmartHubStateV669();
}
class _SmartHubStateV669 extends State<_SmartHubV669> with WidgetsBindingObserver{
  String tab='workflow',error='';
  bool busy=false;
  _ToolInput? file;
  Map<String,dynamic>? analysis;
  List<String> stages=['ocr','compress'];
  List<Map<String,dynamic>> jobs=[],templates=[],receipts=[],vault=[];
  String selectedPeriod='monthly';
  final name=TextEditingController();
  String t(String tr,String en,String de)=>_smartTextV669(tr,en,de);
  Future<dynamic> call(String action,[Map<String,dynamic> args=const {}])=>widget.channel.invokeMethod<dynamic>('smartV669',{'action':action,...args});
  Future<dynamic> vaultCall(String action,[Map<String,dynamic> args=const {}])=>widget.channel.invokeMethod<dynamic>('vaultV669',{'action':action,...args});
  List<Map<String,dynamic>> maps(dynamic value)=>(value as List? ?? []).map((e)=>Map<String,dynamic>.from(e as Map)).toList();
  Future<void> run(Future<void> Function() task)async{
    if(busy||!mounted)return;
    setState((){busy=true;error='';});
    try{await task();}catch(e){if(mounted)error=_errorV664(e);}
    finally{if(mounted)setState(()=>busy=false);}
  }
  Future<void> load()async{
    jobs=maps(await call('jobs'));templates=maps(await call('templates'));receipts=maps(await call('receipts'));
  }
  @override void initState(){super.initState();WidgetsBinding.instance.addObserver(this);WidgetsBinding.instance.addPostFrameCallback((_)=>run(load));}
  @override void didChangeAppLifecycleState(AppLifecycleState state){if(state==AppLifecycleState.paused||state==AppLifecycleState.detached){if(mounted)setState(()=>vault=[]);}}
  @override void dispose(){WidgetsBinding.instance.removeObserver(this);name.dispose();super.dispose();}
  Future<bool> confirm(String message)async{
    if(!mounted)return false;
    return await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(content:Text(message),actions:[
      TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const _UiText('İptal')),
      FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const _UiText('Devam'))
    ]))==true;
  }
  Future<void> pick()async{
    final result=await widget.pick('application/pdf',false);
    if(!mounted||result.isEmpty)return;
    file=result.first;analysis=null;name.text=file!.name.replaceFirst(RegExp(r'\.pdf$',caseSensitive:false),'');
    analysis=Map<String,dynamic>.from(await call('analyze',{'path':file!.path}) as Map);
    if(analysis!['name'] is String)name.text=(analysis!['name'] as String).replaceFirst(RegExp(r'\.pdf$',caseSensitive:false),'');
  }
  Future<void> start()async{
    if(file==null||stages.isEmpty)return;
    if(stages.contains('blank')&&!await confirm(t('Yalnızca boş olarak algılanan sayfalar yeni kopyadan çıkarılır. Orijinal korunur.','Only detected blank pages are removed from the new copy. The original is retained.','Nur erkannte Leerseiten werden aus der neuen Kopie entfernt. Das Original bleibt erhalten.')))return;
    if(stages.contains('pdfa')&&!await confirm(t('PDF/A adayında form ve bağlantılar kaybolabilir. Standart doğrulaması harici yapılmalıdır.','The PDF/A candidate may lose forms and links. External standards validation is required.','Beim PDF/A-Kandidaten können Formulare und Links verloren gehen. Externe Normprüfung erforderlich.')))return;
    final job=Map<String,dynamic>.from(await call('prepare',{'path':file!.path,'stages':stages,'name':name.text}) as Map);
    if(mounted)setState(()=>tab='jobs');
    try{await call('resume',{'id':job['id']});}finally{await load();}
  }
  void finish(String path){if(mounted){setState(()=>busy=false);Navigator.pop(context,_SmartDestinationV669(path:path));}}
  Future<void> saveTemplate()async{
    final value=await showDialog<String>(context:context,builder:(ctx){
      String label='';
      return AlertDialog(title:Text(t('İşlem şablonu','Workflow template','Ablaufvorlage')),content:TextField(maxLength:60,onChanged:(v)=>label=v,decoration:const InputDecoration(label:_UiText('Dosya adı'))),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const _UiText('İptal')),FilledButton(onPressed:()=>Navigator.pop(ctx,label.trim()),child:const _UiText('Kaydet'))]);
    });
    if(value==null||value.isEmpty)return;
    await call('saveTemplate',{'name':value,'stages':stages});await load();
  }
  Widget documentPanel(){
    final a=analysis;
    return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      ListTile(contentPadding:EdgeInsets.zero,leading:const Icon(Icons.insert_drive_file_outlined),title:Text(file?.name??t('Kaynak belge seç','Choose document','Dokument auswählen'),maxLines:1,overflow:TextOverflow.ellipsis),subtitle:a==null?null:Text(a['pages'].toString()+' • '+((a['bytes'] as num)/1024).toStringAsFixed(0)+' KB'),trailing:IconButton(onPressed:busy?null:()=>run(pick),icon:const Icon(Icons.folder_open))),
      if(file==null)FilledButton.tonalIcon(onPressed:busy?null:()=>run(pick),icon:const Icon(Icons.add),label:const _UiText('PDF seç')),
      if(a!=null)...[
        Card(child:Padding(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text(_smartCategoryV669(a['category']?.toString()??''),style:Theme.of(context).textTheme.titleMedium),
          Text(t('İlk sayfa üzerinden öneri; doğrulanmış sınıflandırma değildir.','Suggestion based on the first page; not a verified classification.','Vorschlag anhand der ersten Seite; keine bestätigte Klassifizierung.')),
          _horizontalV668([for(final id in (a['tools'] as List? ?? []).cast<String>()) ActionChip(label:Text(AppStrings(UiStringsV472.language).tool(id,id)),onPressed:busy?null:()=>Navigator.pop(context,_SmartDestinationV669(path:file!.path,tool:id)))]),
        ]))),
        TextField(controller:name,enabled:!busy,maxLength:70,decoration:InputDecoration(labelText:t('Önerilen çıktı adı','Suggested output name','Vorgeschlagener Dateiname'))),
      ],
      Text(t('İşlem sırası','Workflow order','Ablaufreihenfolge'),style:Theme.of(context).textTheme.titleMedium),
      _horizontalV668([for(var i=0;i<stages.length;i++)InputChip(label:Text((i+1).toString()+'. '+_stageNameV669(stages[i])),onDeleted:busy?null:()=>setState(()=>stages.removeAt(i)))]),
      Wrap(spacing:6,runSpacing:4,children:[for(final s in ['blank','ocr','compress','pdfa','txt'])if(!stages.contains(s))ActionChip(avatar:const Icon(Icons.add,size:16),label:Text(_stageNameV669(s)),onPressed:busy?null:()=>setState((){if(stages.contains('txt'))stages.insert(stages.indexOf('txt'),s);else stages.add(s);}))]),
      if(templates.isNotEmpty)_horizontalV668([for(final preset in templates)ActionChip(avatar:const Icon(Icons.bookmark_outline,size:16),label:Text(preset['name'].toString()),onPressed:busy?null:()=>setState(()=>stages=(preset['stages'] as List).cast<String>().toList()))]),
      OutlinedButton.icon(onPressed:busy||stages.isEmpty?null:()=>run(saveTemplate),icon:const Icon(Icons.bookmark_add_outlined),label:Text(t('Şablonu kaydet','Save template','Vorlage speichern'))),
    ]);
  }
  Widget jobPanel(){
    if(jobs.isEmpty)return Center(child:Text(t('Henüz kayıtlı iş akışı yok.','No saved workflow yet.','Noch keine gespeicherten Abläufe.')));
    return ListView.separated(itemCount:jobs.length,separatorBuilder:(_,__)=>const Divider(height:1),itemBuilder:(_,i){
      final j=jobs[i],steps=(j['stages'] as List).cast<String>(),versions=(j['versions'] as List).cast<String>(),done=(j['next'] as num).toInt();
      final id=j['id'].toString();
      return Card(child:Padding(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        Row(children:[Expanded(child:Text(j['name'].toString(),maxLines:1,overflow:TextOverflow.ellipsis,style:Theme.of(context).textTheme.titleMedium)),IconButton(onPressed:busy?null:()=>run(()async{if(await confirm(t('Bu iş akışının özel kopyalarını sil?','Delete private copies of this workflow?','Private Kopien dieses Ablaufs löschen?'))){await call('deleteJob',{'id':id});await load();}}),icon:const Icon(Icons.delete_outline))]),
        LinearProgressIndicator(value:done/steps.length),
        Text(done.toString()+' / '+steps.length.toString()+' • '+(j['complete']==true?t('Tamamlandı','Completed','Fertig'):t('Devam ettirilebilir','Resumable','Fortsetzbar'))),
        _horizontalV668([for(var k=0;k<versions.length;k++)ActionChip(avatar:const Icon(Icons.history,size:16),label:Text(k==0?t('Orijinal','Original','Original'):k.toString()+' • '+_stageNameV669(steps[k-1])),onPressed:busy?null:()=>run(()async{finish(await call('version',{'id':id,'index':k}) as String);}))]),
        if(done<steps.length)FilledButton.tonalIcon(onPressed:busy?null:()=>run(()async{try{await call('resume',{'id':id});}finally{await load();}}),icon:const Icon(Icons.play_arrow),label:Text(t('Devam ettir','Resume','Fortsetzen')))
        else FilledButton.icon(onPressed:busy?null:()=>run(()async{finish(await call('version',{'id':id,'index':done}) as String);}),icon:const Icon(Icons.save_alt),label:Text(t('Son sürümü kaydet','Save last version','Letzte Version speichern'))),
      ])));
    });
  }
  String? periodOf(String raw){
    final s=raw.trim();final iso=RegExp(r'^(\d{4})-(\d{1,2})-(\d{1,2})$').firstMatch(s);
    final eu=RegExp(r'^(\d{1,2})[./-](\d{1,2})[./-](\d{4})$').firstMatch(s);
    if(iso==null&&eu==null)return null;
    final year=int.parse(iso?.group(1)??eu!.group(3)!);
    final month=int.parse(iso?.group(2)??eu!.group(2)!);
    final day=int.parse(iso?.group(3)??eu!.group(1)!);
    if(year<1900||year>2200||month<1||month>12||day<1||day>31)return null;
    final d=DateTime(year,month,day);if(d.day!=day||d.month!=month)return null;
    return selectedPeriod=='annual'?year.toString():year.toString()+'-'+month.toString().padLeft(2,'0');
  }
  int? cents(String raw){
    final s=raw.trim().replaceAll(RegExp(r'\s'),'').replaceAll('−','-');
    if(!RegExp(r'^-?(?:\d{1,3}(?:[.,]\d{3})+|\d+)[.,]\d{2}$').hasMatch(s))return null;
    final n=int.tryParse(s.replaceAll(RegExp(r'[.,]'),''));
    return n!=null&&n.abs()<100000000000?n:null;
  }
  String currency(String raw)=>const {'€':'EUR','₺':'TRY','£':'GBP','TL':'TRY'}[raw.trim().toUpperCase()]??raw.trim().toUpperCase();
  Widget receiptPanel(){
    final totals=<String,int>{};
    for(final r in receipts){
      if(r['possibleDuplicate']==true)continue;
      final p=periodOf(r['date']?.toString()??''),c=currency(r['currency']?.toString()??''),n=cents(r['total']?.toString()??'');
      if(p!=null&&const ['EUR','TRY','USD','GBP','CHF'].contains(c)&&n!=null){final key='$p • $c';totals[key]=(totals[key]??0)+n;}
    }
    final sorted=totals.keys.toList()..sort((a,b)=>b.compareTo(a));
    return Column(children:[
      Row(children:[Expanded(child:Text(t('Harcama raporu','Expense report','Ausgabenbericht'),style:Theme.of(context).textTheme.titleMedium)),DropdownButton<String>(value:selectedPeriod,items:[
        DropdownMenuItem(value:'monthly',child:Text(t('Aylık','Monthly','Monatlich'))),DropdownMenuItem(value:'annual',child:Text(t('Yıllık','Yearly','Jährlich')))
      ],onChanged:busy?null:(v){if(v!=null)setState(()=>selectedPeriod=v);})]),
      if(sorted.isNotEmpty)SizedBox(height:84,child:ListView(scrollDirection:Axis.horizontal,children:[for(final p in sorted)Card(child:Padding(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(p),Text((totals[p]!/100).toStringAsFixed(2),style:Theme.of(context).textTheme.titleLarge)])))])),
      Text(t('Şüpheli tekrarlar ve geçersiz tarih/tutarlar toplama dahil edilmez.','Possible duplicates and invalid dates/amounts are excluded from totals.','Mögliche Duplikate und ungültige Daten/Beträge werden nicht summiert.'),style:Theme.of(context).textTheme.bodySmall),
      Expanded(child:receipts.isEmpty?Center(child:Text(t('Fiş bilgilerini doğrula ve arşivle.','Confirm receipt details and archive.','Belegdaten bestätigen und archivieren.'))):ListView.builder(itemCount:receipts.length,itemBuilder:(_,i){
        final r=receipts[i];
        return Card(child:ListTile(leading:Icon(r['possibleDuplicate']==true?Icons.warning_amber:Icons.receipt_long),title:Text(r['seller']?.toString()??'',maxLines:1,overflow:TextOverflow.ellipsis),subtitle:Text((r['date']??'').toString()+' • '+(r['total']??'').toString()+' '+(r['currency']??'').toString()),onTap:()=>showDialog<void>(context:context,builder:(ctx)=>AlertDialog(title:Text(r['seller']?.toString()??''),content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[
          for(final k in ['date','total','currency','tax','net','payment','category','number'])Text(k+': '+(r[k]??'').toString()),
          for(final q in maps(r['items']))Text(q['name'].toString()+' • '+q['quantity'].toString()+' • '+q['amount'].toString()),
          if(r['possibleDuplicate']==true)Text(t('Olası mükerrer fiş','Possible duplicate','Mögliches Duplikat')),
        ])),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const _UiText('Tamam'))])),trailing:IconButton(icon:const Icon(Icons.delete_outline),onPressed:busy?null:()=>run(()async{if(await confirm(t('Fiş kaydını sil?','Delete receipt record?','Belegeintrag löschen?'))){await call('deleteReceipt',{'id':r['id']});await load();}}))));
      })),
      _horizontalV668([for(final f in ['csv','xlsx','pdf'])FilledButton.tonal(onPressed:busy||receipts.isEmpty?null:()=>run(()async{finish(await call('receiptReport',{'format':f,'language':UiStringsV472.language}) as String);}),child:Text(f.toUpperCase()))]),
    ]);
  }
  Widget vaultPanel(){
    return Column(children:[
      Text(t('Kasa şifreli kopyalar saklar. Orijinal dosyaları silmez. Android 11+ ve ekran kilidi gerekli.','The vault keeps encrypted copies. Originals are not deleted. Android 11+ and screen lock required.','Der Tresor speichert verschlüsselte Kopien. Originale bleiben erhalten. Android 11+ und Displaysperre erforderlich.')),
      Row(children:[
        Expanded(child:OutlinedButton.icon(onPressed:busy?null:()=>run(()async{vault=maps(await vaultCall('list'));}),icon:const Icon(Icons.lock_open),label:Text(t('Kilidi aç','Unlock','Entsperren')))),
        const SizedBox(width:8),
        Expanded(child:FilledButton.tonalIcon(onPressed:busy?null:()=>run(()async{final f=await widget.pick('application/pdf',false);if(f.isEmpty)return;vault=maps(await vaultCall('add',{'path':f.first.path,'name':f.first.name}));}),icon:const Icon(Icons.lock),label:Text(t('Kopya ekle','Add copy','Kopie hinzufügen')))),
      ]),
      Expanded(child:ListView.builder(itemCount:vault.length,itemBuilder:(_,i){
        final item=vault[i];
        return ListTile(leading:const Icon(Icons.lock_outline),title:Text(item['name'].toString()),onTap:busy?null:()=>run(()async{if(await confirm(t('Belgenin şifresiz bir dışa aktarım kopyası oluşturulsun mu?','Create an unencrypted exported copy?','Eine unverschlüsselte Exportkopie erstellen?')))finish(await vaultCall('export',{'id':item['id']}) as String);}),trailing:IconButton(onPressed:busy?null:()=>run(()async{if(await confirm(t('Bu şifreli kopya silinsin mi?','Delete this encrypted copy?','Diese verschlüsselte Kopie löschen?'))){vault=maps(await vaultCall('delete',{'id':item['id']}));}}),icon:const Icon(Icons.delete_outline)));
      })),
    ]);
  }
  @override Widget build(BuildContext context)=>PopScope(canPop:!busy,child:Scaffold(
    appBar:AppBar(title:const Text('Smart Workflow')),
    body:SafeArea(child:Padding(padding:const EdgeInsets.fromLTRB(12,4,12,10),child:Column(children:[
      _horizontalV668([for(final item in [('workflow',t('İş akışı','Workflow','Ablauf'),Icons.route),('jobs',t('Sürümler','Versions','Versionen'),Icons.history),('receipts',t('Fiş arşivi','Receipts','Belege'),Icons.receipt_long),('vault',t('Kasa','Vault','Tresor'),Icons.lock_outline)])ChoiceChip(avatar:Icon(item.$3,size:16),label:Text(item.$2),selected:tab==item.$1,onSelected:busy?null:(_)=>setState((){tab=item.$1;error='';if(tab!='vault')vault=[];}))]),
      if(busy)const LinearProgressIndicator(),
      if(error.isNotEmpty)Padding(padding:const EdgeInsets.all(6),child:Text(error,style:TextStyle(color:Theme.of(context).colorScheme.error))),
      Expanded(child:switch(tab){'jobs'=>jobPanel(),'receipts'=>receiptPanel(),'vault'=>vaultPanel(),_=>SingleChildScrollView(child:documentPanel())}),
      if(tab=='workflow')SizedBox(width:double.infinity,child:FilledButton.icon(onPressed:busy||file==null||stages.isEmpty?null:()=>run(start),icon:const Icon(Icons.play_arrow),label:Text(t('İş akışını başlat','Start workflow','Ablauf starten')))),
    ]))),
  ));
}
