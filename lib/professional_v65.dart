part of 'main.dart';

/// Direct form route for a previously selected file.
Widget smartFormPageV683({required String path,required MethodChannel channel,required void Function(String,Map<String,dynamic>) onSubmit,String lang='tr'})=>_ProV65Page(
  mode:'Akıllı Form Doldur',lang:lang,channel:channel,initial:[_ToolInput(path,path.split('/').last,null)],
  pick:()async=>[],pickImage:()async=>null,submit:(job)=>onSubmit(job.action,job.args),edit:(_,__) {},
);

class _ProV65Page extends StatefulWidget {
  final String mode,lang;
  final MethodChannel channel;
  final List<_ToolInput> initial;
  final Future<List<_ToolInput>> Function() pick;
  final Future<String?> Function() pickImage;
  final void Function(_ProJobV66) submit;
  final void Function(String,String) edit;
  const _ProV65Page({required this.mode,required this.lang,required this.channel,required this.initial,required this.pick,required this.pickImage,required this.submit,required this.edit});
  @override
  State<_ProV65Page> createState()=>_ProV65State();
}
class _ProV65State extends State<_ProV65Page>{
  late List<_ToolInput> files=List.of(widget.initial);
  bool busy=false,night=false,maskZoom=true,manualFormV672=false;
  int formIndex=0,comparisonIndex=0;
  final formPagesV673=<int>{};
  String receiptRaw="";
  List<String> receiptWarningsV673=[];
  List<Map<String,dynamic>> receiptItemsV669=[];
  bool receiptItemsManualV669=false,archiveReceiptV669=true;
  final receiptPageDraftsV669=<int,Map<String,dynamic>>{};
  Map<String,dynamic>? textDiffV669;
  int? textDiffPageV669;
  String t669(String tr,String en,String de)=>_smartTextV669(tr,en,de);
  final manualReceipt=<String>{};
  String status='',text='',unit='KB',compressionPreset='recommended';
  late String speechLanguage=const ['tr','de','en'].contains(widget.lang)?widget.lang:'tr';
  String? filledPath;
  int count=0,page=0;
  Uint8List? image;
  double aspect=1;
  Offset? start,end;
  final _zoomV680=TransformationController();
  final _pointersV680=<int>{};
  bool _pinchV680=false;
  int _maskIndexV680=-1,_fieldSequenceV680=0,_historyRevisionV680=0;
  final _undoV680=<Map<String,dynamic>>[],_redoV680=<Map<String,dynamic>>[];
  Map<String,dynamic> _snapshotV680()=>{'fields':fields.map((f)=>Map<String,dynamic>.of(f)).toList(),'masks':masks.map((f)=>Map<String,dynamic>.of(f)).toList(),'values':Map<String,String>.of(values)};
  void _checkpointV680(){_undoV680.add(_snapshotV680());if(_undoV680.length>50)_undoV680.removeAt(0);_redoV680.clear();}
  void _historyV680(bool redo){
    final from=redo?_redoV680:_undoV680,to=redo?_undoV680:_redoV680;
    if(from.isEmpty)return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState((){to.add(_snapshotV680());final saved=from.removeLast();
      fields=List<Map<String,dynamic>>.of(saved['fields'] as List<Map<String,dynamic>>);
      masks..clear()..addAll(saved['masks'] as List<Map<String,dynamic>>);
      values..clear()..addAll(saved['values'] as Map<String,String>);
      formIndex=0;_maskIndexV680=-1;_historyRevisionV680++;status='';
    });
  }
  Map<String,dynamic>? get _selectedV680=>form?(fields.isEmpty?null:fields[formIndex.clamp(0,fields.length-1).toInt()]):(_maskIndexV680>=0&&_maskIndexV680<masks.length?masks[_maskIndexV680]:null);
  void _adjustV680(String key,double value){
    final m=_selectedV680;if(m==null)return;
    setState((){
      if(key=='x'||key=='y'){final extent=(m[key=='x'?'w':'h'] as num).toDouble();m[key]=value.clamp(0.0,math.max(0.0,math.min(1.0-extent,.994))).toDouble();}
      else if(key=='w'||key=='h'){final origin=(m[key=='w'?'x':'y'] as num).toDouble();m[key]=value.clamp(.006,math.max(.006,1.0-origin)).toDouble();}
      else{m[key]=value.round();}
    });
  }
  Widget _regionToolsV680(){
    final m=_selectedV680;
    if(m==null||form&&m['candidate']!=true||m['page']!=page)return Text(t669('Belge üzerinde düzenlenecek alanı seç.','Select a region on the document.','Bereich auf dem Dokument auswählen.'));
    return _controlGroupV668([
      _horizontalV668([
        IconButton(tooltip:_ui('Sil'),onPressed:busy?null:(){_checkpointV680();setState((){if(form){values.remove(m['name']);fields.remove(m);formIndex=0;}else{masks.remove(m);_maskIndexV680=-1;}status='';});},icon:const Icon(Icons.delete_outline)),
        IconButton(tooltip:t669('Çoğalt','Duplicate','Duplizieren'),onPressed:busy||form&&fields.length>=100||!form&&masks.length>=1000?null:(){_checkpointV680();setState((){
          final copy=Map<String,dynamic>.of(m);
          copy['y']=math.min(1-(m['h'] as num).toDouble(),(m['y'] as num).toDouble()+.025);
          if(form){final id='manual/$page/${++_fieldSequenceV680}';copy['name']=id;values[id]=values[m['name']]??'';fields.add(copy);formIndex=fields.length-1;}
          else{masks.add(copy);_maskIndexV680=masks.length-1;}
        });},icon:const Icon(Icons.copy)),
        for(final color in [0x000000,0xffffff,0x1565c0,0x00695c])ChoiceChip(label:CircleAvatar(radius:10,backgroundColor:Color(0xff000000|color)),selected:(m['color']??0)==color,onSelected:busy?null:(_){_checkpointV680();setState(()=>m['color']=color);}),
      ]),
      for(final entry in [('x','X'),('y','Y'),('w',t669('Genişlik','Width','Breite')),('h',t669('Yükseklik','Height','Höhe'))])
        Row(children:[SizedBox(width:76,child:Text(entry.$2)),Expanded(child:Slider(value:(m[entry.$1] as num).toDouble().clamp(0.0,1.0).toDouble(),min:0,max:1,onChangeStart:busy?null:(_)=>_checkpointV680(),onChanged:busy?null:(v)=>_adjustV680(entry.$1,v)))]),
      if(form)FilterChip(label:const _UiText('Kalın'),selected:m['bold']==true,onSelected:busy?null:(b){_checkpointV680();setState(()=>m['bold']=b);}),
      if(form)Row(children:[const Text('pt'),Expanded(child:Slider(value:((m['fontSize'] as num?)?.toDouble()??14).clamp(5.0,36.0).toDouble(),min:5,max:36,divisions:31,onChangeStart:busy?null:(_)=>_checkpointV680(),onChanged:busy?null:(v)=>_adjustV680('fontSize',v)))]),
    ]);
  }
  Widget _historyBarV680()=>Row(mainAxisSize:MainAxisSize.min,children:[
    IconButton(tooltip:_ui('Geri al'),onPressed:busy||_undoV680.isEmpty?null:()=>_historyV680(false),icon:const Icon(Icons.undo)),
    IconButton(tooltip:t669('Yinele','Redo','Wiederholen'),onPressed:busy||_redoV680.isEmpty?null:()=>_historyV680(true),icon:const Icon(Icons.redo)),
    IconButton(tooltip:t669('Yakınlaştırmayı sıfırla','Reset zoom','Zoom zurücksetzen'),onPressed:()=>setState(()=>_zoomV680.value=Matrix4.identity()),icon:const Icon(Icons.fit_screen)),
  ]);

  final masks=<Map<String,dynamic>>[];
  final draftNotes=<int,String>{};
  List<Map<String,dynamic>> fields=[];
  final values=<String,String>{};
  final target=TextEditingController(text:'500'),note=TextEditingController();
  Map<String,dynamic>? comparison;
  bool get receipt=>widget.mode=='Fiş ve Fatura Bilgileri';
  final receiptSeller=TextEditingController(),receiptDate=TextEditingController(),receiptTotal=TextEditingController();
  final receiptExtra={for(final key in ['time','tax','net','currency','number','category','payment'])key:TextEditingController()};
  bool get reader=>widget.mode=='Profesyonel Okuyucu';
  bool get redact=>widget.mode=='Kalıcı Bilgi Gizle';
  bool get form=>widget.mode=='Akıllı Form Doldur';
  bool get compare=>widget.mode=='PDF Karşılaştır';
  bool get compress=>widget.mode=='Hedef Boyuta Sıkıştır';
  Future<dynamic> call(String action,[Map<String,dynamic> args=const {}])=>widget.channel.invokeMethod<dynamic>('professionalV65',{'action':action,'path':files.first.path,...args});
  @override
  void initState(){super.initState();if(files.isNotEmpty)WidgetsBinding.instance.addPostFrameCallback((_)=>work(load));}
  @override
  void dispose(){if(reader)unawaited(widget.channel.invokeMethod<void>('ttsStopV65').catchError((Object _){}));_zoomV680.dispose();target.dispose();note.dispose();receiptSeller.dispose();receiptDate.dispose();receiptTotal.dispose();for(final c in receiptExtra.values)c.dispose();super.dispose();}
  Future<void> work(Future<void> Function() task)async{
    if(busy||!mounted)return;
    setState((){busy=true;status='';});
    try{await task();}catch(e){if(mounted)status=_errorV664(e);}
    finally{if(mounted)setState(()=>busy=false);}
  }
  Future<void> select()async{
    final picked=await widget.pick();if(!mounted||picked.isEmpty)return;
    if(compare&&files.length+picked.length>2){status='Karşılaştırma için iki belge seç.';return;}
    files=compare?[...files,...picked]:[picked.first];
    _zoomV680.value=Matrix4.identity();_undoV680.clear();_redoV680.clear();_maskIndexV680=-1;count=0;page=0;image=null;manualFormV672=false;formPagesV673.clear();masks.clear();fields=[];values.clear();comparison=null;filledPath=null;text='';draftNotes.clear();note.clear();manualReceipt.clear();receiptRaw='';receiptWarningsV673=[];receiptItemsV669=[];receiptItemsManualV669=false;receiptPageDraftsV669.clear();textDiffV669=null;textDiffPageV669=null;formIndex=0;comparisonIndex=0;receiptSeller.clear();receiptDate.clear();receiptTotal.clear();for(final c in receiptExtra.values)c.clear();
    await load();
  }
  Future<void> load()async{
    if(form){
      final raw=await call('fields') as List?;
      fields=(raw??[]).map((e)=>Map<String,dynamic>.from(e as Map)).toList();
      for(final f in fields){values[f['name'] as String]=f['value']?.toString()??'';}
    }
    if(reader||redact||receipt||form||compress){count=await widget.channel.invokeMethod<int>('pdfReaderInfo',{'path':files.first.path})??0;if(count<1)throw StateError('PDF sayfası bulunamadı.');if(reader){final saved=await call('bookmark') as int? ?? 0;page=saved.clamp(0,count-1).toInt();}await preview();}
    if(form&&fields.isEmpty&&mounted){try{await detectFormV672();}catch(e){if(mounted)status=_errorV664(e);}}
    if(receipt&&mounted){try{await receiptHints();}catch(e){if(mounted)status=_errorV664(e);}}
  }
  Future<void> preview()async{
    final bytes=await widget.channel.invokeMethod<Uint8List>('pdfReaderPage',{'path':files.first.path,'page':page,'maxSide':1600});
    if(bytes==null)throw StateError('Sayfa açılamadı.');
    final codec=await ui.instantiateImageCodec(bytes);
    try{final frame=await codec.getNextFrame();aspect=frame.image.width/frame.image.height;frame.image.dispose();}finally{codec.dispose();}
    image=bytes;
  }
  Future<void> go(int p)async{
    if(reader)await widget.channel.invokeMethod<void>('ttsStopV65');
    if(receipt){
      final controllers={'seller':receiptSeller,'date':receiptDate,'total':receiptTotal,...receiptExtra};
      receiptPageDraftsV669[page]={'values':{for(final e in controllers.entries)e.key:e.value.text},'manual':manualReceipt.toList(),'raw':receiptRaw,'warnings':receiptWarningsV673,'items':[for(final row in receiptItemsV669)Map<String,dynamic>.from(row)],'manualItems':receiptItemsManualV669};
      final saved=receiptPageDraftsV669[p];final savedValues=saved?['values'] as Map? ?? {};
      for(final e in controllers.entries)e.value.text=savedValues[e.key]?.toString()??'';
      manualReceipt..clear()..addAll((saved?['manual'] as List? ?? []).cast<String>());
      receiptRaw=saved?['raw']?.toString()??'';receiptWarningsV673=(saved?['warnings'] as List? ?? []).cast<String>();
      receiptItemsV669=(saved?['items'] as List? ?? []).map((e)=>Map<String,dynamic>.from(e as Map)).toList();
      receiptItemsManualV669=saved?['manualItems']==true;
    }
    draftNotes[page]=note.text;_zoomV680.value=Matrix4.identity();_maskIndexV680=-1;page=p;manualFormV672=false;image=null;text='';note.text=draftNotes[p]??'';start=null;end=null;
    await preview();if(receipt&&!receiptPageDraftsV669.containsKey(p))await receiptHints();
    if(form&&fields.every((f)=>f['candidate']==true)&&!formPagesV673.contains(p))await detectFormV672();
  }
  void submit(String action,Map<String,dynamic> args){
    widget.submit(_ProJobV66(action,{'path':files.first.path,...args}));
  }
  Future<bool> confirm(String title,String message)async{
    if(!mounted)return false;
    return await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:_UiText(title),content:_UiText(message),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const _UiText('İptal')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const _UiText('Devam'))]))==true;
  }
  Future<void> run()async{
    if(receipt){
      submit('receipt',{'page':page,'archive':archiveReceiptV669,'items':receiptItemsV669,'values':{'seller':receiptSeller.text,'date':receiptDate.text,'total':receiptTotal.text,for(final e in receiptExtra.entries)e.key:e.value.text,'language':UiStringsV472.language}});
    }else if(form){
      final changed=<String,String>{for(final f in fields)if(values[f['name']]!=(f['value']?.toString()??''))(f['name'] as String):values[f['name']]??''};
      if(changed.isEmpty){if(filledPath!=null){submit('ready',{'paths':[filledPath!]});return;}status='Formda değişiklik yok.';return;}
      if(fields.any((f)=>f['candidate']==true&&(changed[f['name']]??'').isNotEmpty)){
        if(await confirm(t669('Algılanan alanlar','Detected fields','Erkannte Felder'),t669('Konumları önizlemede doğrula. Değerler yeni PDF üzerine yazılır.','Verify positions in the preview. Values are written on a new PDF.','Positionen in der Vorschau prüfen. Werte werden in eine neue PDF geschrieben.')))submit('fillDetected',{'entries':[for(final f in fields)if(f['candidate']==true&&changed.containsKey(f['name'])&&(changed[f['name']]??'').isNotEmpty){...f,'value':changed[f['name']]}],'nativeValues':{for(final f in fields)if(f['candidate']!=true&&changed.containsKey(f['name']))(f['name'] as String):changed[f['name']]}});
      }else{submit('fill',{'values':{for(final f in fields)if(f['candidate']!=true&&changed.containsKey(f['name']))(f['name'] as String):changed[f['name']]}});}
    }else if(compress){
      final n=double.tryParse(target.text.replaceAll(',','.'));
      final source=await File(files.first.path).length();
      final bytes=compressionPreset=='manual'?(n==null||!n.isFinite?0:(n*(unit=='MB'?1048576:1024)).round()):(source*({'minimum':.8,'recommended':.5,'maximum':.2}[compressionPreset]??.5)).round().clamp(1024,209715200).toInt();
      if(bytes<1024||bytes>209715200)throw StateError('Hedef boyut 1 KB ile 200 MB arasında olmalı.');
      submit('target',{'bytes':bytes});
    }else if(redact){
      if(masks.isEmpty)throw StateError('Önce gizlenecek alanları seçin.');
      if(await confirm('Kalıcı gizleme','Yeni PDF sadece gizlenmiş sayfa görüntülerini içerir. Metin arama, form ve bağlantılar kaybolur. Orijinal değişmez. Paylaşmadan önce çıktıyı kontrol edin.'))submit('redact',{'masks':masks});
    }else if(compare){
      comparison=Map<String,dynamic>.from(await call('compare',{'other':files[1].path}) as Map);
    }else{submit('images',{});}
  }
  Future<void> receiptHints({bool enhanced=false})async{
    final r=Map<String,dynamic>.from(await call('receiptHints',{'page':page,'enhanced':enhanced}) as Map);
    if(!mounted)return;
    receiptRaw=r['rawText']?.toString()??'';receiptWarningsV673=(r['warningsV673'] as List? ?? []).cast<String>();
    if(!receiptItemsManualV669)receiptItemsV669=(r['items'] as List? ?? []).map((e)=>Map<String,dynamic>.from(e as Map)).toList();
    final controllers={'seller':receiptSeller,'date':receiptDate,'total':receiptTotal,...receiptExtra};
    for(final e in controllers.entries){
      final raw=e.key=='category'&&(r['categoryId']?.toString()??'').isNotEmpty?_smartCategoryV669(r['categoryId'].toString()):r[e.key]?.toString()??'';
      final hint=e.key=='payment'?(raw=='card'?_ui('Kart'):raw=='cash'?_ui('Nakit'):raw):raw;
      if(!manualReceipt.contains(e.key))e.value.text=hint;
    }
    status=receiptRaw.trim().isEmpty?'Okunabilir metin yok.':'OCR önerilerini kontrol edip düzeltin; otomatik değerler doğrulanmış değildir.';
  }
  Future<void> read(bool speak)async{
    text=await call('text',{'page':page}) as String? ?? '';
    if(text.trim().isEmpty){status='Okunabilir metin yok.';return;}
    if(speak)await widget.channel.invokeMethod<void>('ttsSpeakV65',{'text':text,'lang':speechLanguage});
  }
  Offset norm(Offset p,BoxConstraints c)=>Offset((p.dx/c.maxWidth).clamp(0,1).toDouble(),(p.dy/c.maxHeight).clamp(0,1).toDouble());
  Future<void> detectFormV672()async{
    final raw=await call('detectFields',{'page':page}) as List? ?? [];
    if(!mounted)return;_checkpointV680();formPagesV673.add(page);
    for(final r in raw.whereType<Map>()){
      final e=Map<String,dynamic>.from(r);
      if(e['name'] is String && ['x','y','w','h'].every((k)=>e[k] is num&&(e[k] as num).isFinite) && (e['x'] as num)>=0 && (e['y'] as num)>=0 && (e['w'] as num)>0 && (e['h'] as num)>0 && (e['x'] as num)+(e['w'] as num)<=1.001 && (e['y'] as num)+(e['h'] as num)<=1.001 && !fields.any((f)=>f['name']==e['name'])&&fields.length<100){fields.add(e);values[e['name'] as String]='';}
    }
    if(fields.isNotEmpty){formIndex=math.max(0,fields.indexWhere((f)=>f['page']==page));}
    status=raw.isEmpty&&!fields.any((f)=>f['page']==page)?t669('Boş alan bulunamadı; elle ekleyebilirsin.','No blank field found; add one manually.','Kein Leerfeld gefunden; manuell hinzufügen.'):t669('Alanları önizlemede doğrula.','Confirm fields in the preview.','Felder in der Vorschau prüfen.');
  }
  Map<String,dynamic>? addManualFieldV672(Rect r){
    if(r.width<.008||r.height<.008||fields.length>=100)return null;
    final id=(page+1).toString()+': '+t669('Alan','Field','Feld')+' '+(++_fieldSequenceV680).toString();
    fields.add({'name':id,'kind':'text','value':'','options':<String>[],'candidate':true,'page':page,'x':r.left,'y':r.top,'w':r.width,'h':r.height});
    values[id]='';formIndex=fields.length-1;manualFormV672=false;status='';return fields.last;
  }
  Future<void> _editFieldV683(Map<String,dynamic> field)async{
    if(busy||!mounted)return;
    final id=field['name'] as String;
    setState(()=>formIndex=fields.indexOf(field));
    String draft=values[id]??'';
    final check=field['kind']=='checkCandidate'||field['kind']=='check';
    final choices=(field['options'] as List? ?? []).map((v)=>v.toString()).toSet().toList();
    final on=field['kind']=='checkCandidate'?'On':choices.firstWhere((v)=>v!='Off',orElse:()=>'On');
    final result=await showDialog<String>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,local)=>AlertDialog(
      title:Text(t669('Form alanını düzenle','Edit form field','Formularfeld bearbeiten')),
      content:check?SwitchListTile(title:Text(t669('İşaretle','Check','Markieren')),value:draft==on,onChanged:(v)=>local(()=>draft=v?on:'Off')):field['kind']=='choice'?DropdownButtonFormField<String>(value:choices.contains(draft)?draft:null,isExpanded:true,items:choices.map((v)=>DropdownMenuItem(value:v,child:Text(v,overflow:TextOverflow.ellipsis))).toList(),onChanged:(v)=>local(()=>draft=v??'')):TextFormField(initialValue:draft,autofocus:true,maxLength:field['candidate']==true?250:4000,minLines:1,maxLines:3,onChanged:(v)=>draft=v,decoration:InputDecoration(labelText:field['label']?.toString()??t669('Metin','Text','Text'))),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const _UiText('İptal')),FilledButton(onPressed:()=>Navigator.pop(ctx,draft),child:const _UiText('Uygula'))],
    )));
    if(mounted&&result!=null&&fields.contains(field)){_checkpointV680();setState((){values[id]=result;_historyRevisionV680++;});}
  }
  Widget pageView(){
    if(image==null)return const SizedBox(height:180,child:Center(child:CircularProgressIndicator()));
    return AspectRatio(aspectRatio:aspect,child:LayoutBuilder(builder:(_,c){
      final current=masks.where((m)=>m['page']==page);
      Rect region(Map<String,dynamic> m)=>Rect.fromLTWH((m['x'] as num).toDouble()*c.maxWidth,(m['y'] as num).toDouble()*c.maxHeight,(m['w'] as num).toDouble()*c.maxWidth,(m['h'] as num).toDouble()*c.maxHeight);
      final drawing=(redact&&!maskZoom||form&&manualFormV672)&&!busy;
      return Listener(behavior:HitTestBehavior.opaque,
        onPointerDown:(e){
          _pointersV680.add(e.pointer);
          if(_pointersV680.length>1){_pinchV680=true;setState((){start=null;end=null;});return;}
          if(drawing&&!_pinchV680)setState((){start=norm(e.localPosition,c);end=start;});
        },
        onPointerMove:(e){if(drawing&&!_pinchV680&&start!=null)setState(()=>end=norm(e.localPosition,c));},
        onPointerUp:(e){
          _pointersV680.remove(e.pointer);
          if(drawing&&!_pinchV680&&start!=null&&end!=null){
            final r=Rect.fromPoints(start!,norm(e.localPosition,c));
            Map<String,dynamic>? added;
            if(r.width>.006&&r.height>.006){_checkpointV680();setState((){if(form)added=addManualFieldV672(r);else if(masks.length<1000){masks.add({'page':page,'x':r.left,'y':r.top,'w':r.width,'h':r.height});_maskIndexV680=masks.length-1;maskZoom=true;}});}
            if(added!=null)unawaited(_editFieldV683(added!));
          }
          if(_pointersV680.isEmpty){_pinchV680=false;setState((){start=null;end=null;});}
        },
        onPointerCancel:(e){_pointersV680.remove(e.pointer);if(_pointersV680.isEmpty)_pinchV680=false;setState((){start=null;end=null;});},
        child:Stack(fit:StackFit.expand,children:[
          Image.memory(image!,fit:BoxFit.fill),
          for(final m in current)Positioned.fromRect(rect:region(m),child:GestureDetector(onTap:drawing?null:()=>setState(()=>_maskIndexV680=masks.indexOf(m)),child:DecoratedBox(decoration:BoxDecoration(color:Color(0xff000000|((m['color'] as int?)??0)),border:identical(m,_selectedV680)?Border.all(color:Colors.cyanAccent,width:2):null)))) ,
          if(form)for(final f in fields.where((f)=>f['page']==page&&['x','y','w','h'].every((k)=>f[k] is num)))
            Positioned.fromRect(rect:region(f),child:GestureDetector(key:ValueKey("form-box/${f['name']}"),behavior:HitTestBehavior.opaque,onTap:busy||manualFormV672?null:()=>unawaited(_editFieldV683(f)),child:DecoratedBox(decoration:BoxDecoration(border:Border.all(color:identical(_selectedV680,f)?Colors.teal:Colors.blueAccent,width:1.5),color:Colors.teal.withValues(alpha:.12)),child:FittedBox(alignment:Alignment.centerLeft,fit:BoxFit.scaleDown,child:Text((f['kind']=='checkCandidate'||f['kind']=='check')?((values[f['name']]??'Off')!='Off'&&(values[f['name']]??'').isNotEmpty?'✓':''):(values[f['name']]??''),style:TextStyle(color:Color(0xff000000|((f['color'] as int?)??0)),fontWeight:f['bold']==true?FontWeight.bold:FontWeight.normal)))))),
          if(start!=null&&end!=null)Positioned.fromRect(rect:Rect.fromPoints(Offset(start!.dx*c.maxWidth,start!.dy*c.maxHeight),Offset(end!.dx*c.maxWidth,end!.dy*c.maxHeight)),child:const ColoredBox(color:Colors.black54))
        ]));
    }));
  }
  // Prepare a temporary copy with current AcroForm values, then edit/sign it
  // in the same canvas. Cancel leaves the original fields and values intact.
  Future<void> editFormV665()async{
    final changed=<String,String>{for(final f in fields)if(values[f['name']]!=(f['value']?.toString()??''))(f['name'] as String):values[f['name']]??''};
    final source=changed.isEmpty?files.first.path:fields.any((f)=>f['candidate']==true&&(changed[f['name']]??'').isNotEmpty)?
      await call('fillDetected',{'entries':[for(final f in fields)if(f['candidate']==true&&changed.containsKey(f['name'])&&(changed[f['name']]??'').isNotEmpty){...f,'value':changed[f['name']]}],'nativeValues':{for(final f in fields)if(f['candidate']!=true&&changed.containsKey(f['name']))(f['name'] as String):changed[f['name']]}}) as String:
      await call('fill',{'values':{for(final f in fields)if(f['candidate']!=true&&changed.containsKey(f['name']))(f['name'] as String):changed[f['name']]}}) as String;
    if(!mounted)return;
    final canvasValues=<String,dynamic>{};
    bool editorBusy=false;
    final edited=await Navigator.push<String>(context,MaterialPageRoute(builder:(_)=>StatefulBuilder(builder:(ctx,update)=>PopScope(canPop:!editorBusy,child:Scaffold(
      appBar:AppBar(title:const _UiText('Metin ve imza')),
      body:PdfCanvasV48(channel:widget.channel,path:source,name:files.first.name,operation:'edit',values:canvasValues,
        pickImage:widget.pickImage,changeFile:()async{},allowChangeFileV665:false,onBusy:(v){if(ctx.mounted)update(()=>editorBusy=v);},busy:editorBusy,error:'',
        save:()async{
          update(()=>editorBusy=true);
          try{
            final result=await widget.channel.invokeMethod<String>('editPdfV44',{'path':source,'name':files.first.name,'operation':'edit',...canvasValues});
            if(result==null||result.isEmpty)throw StateError('PDF oluşturulamadı.');
            if(ctx.mounted){update(()=>editorBusy=false);Navigator.pop(ctx,result);}
          }catch(e){if(ctx.mounted)ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content:Text(_errorV664(e))));}
          finally{if(ctx.mounted)update(()=>editorBusy=false);}
        },),
    )))));
    if(!mounted||edited==null)return;
    filledPath=edited;
    files=[_ToolInput(edited,files.first.name,await File(edited).length())];
    fields=[];values.clear();page=0;image=null;
    await load();
  }
  Widget formFields(){
    final f=fields.isEmpty?null:fields[formIndex.clamp(0,fields.length-1).toInt()];
    return _controlGroupV668([
      if(f==null)Text(t669('Boş alan ara veya belge üzerinde alan çiz.','Find blank fields or draw a field on the document.','Leerfelder suchen oder auf dem Dokument ein Feld zeichnen.')),
      FilledButton.tonalIcon(onPressed:busy?null:()=>setState(()=>manualFormV672=!manualFormV672),icon:Icon(manualFormV672?Icons.pan_tool_outlined:Icons.crop_free),label:Text(manualFormV672?t669('Çizimden çık / taşı','Exit drawing / pan','Zeichnen beenden / verschieben'):t669('Elle alan ekle','Add field manually','Feld manuell hinzufügen'))),
      FilledButton.tonalIcon(onPressed:busy?null:()=>work(detectFormV672),icon:const Icon(Icons.auto_awesome),label:Text(t669('Bu sayfada boş alan ara','Find blank fields on this page','Leerfelder auf dieser Seite suchen'))),
      if(f!=null)...[
        DropdownButtonFormField<int>(value:formIndex.clamp(0,fields.length-1).toInt(),isExpanded:true,
          decoration:const InputDecoration(label:_UiText('Form alanı')),
          items:[for(var i=0;i<fields.length;i++)DropdownMenuItem(value:i,child:Text((fields[i]['label']??fields[i]['name']).toString(),maxLines:1,overflow:TextOverflow.ellipsis))],
          onChanged:busy?null:(i){if(i!=null){setState(()=>formIndex=i);final p=fields[i]['page'];if(p is int&&p!=page)unawaited(work(()=>go(p)));}}),
        const SizedBox(height:8),
        if(f['kind']=='checkCandidate')SwitchListTile(title:Text(t669('Kutuyu işaretle','Check box','Kästchen markieren')),value:values[f['name']]=='On',onChanged:busy?null:(v)=>setState(()=>values[f['name'] as String]=v?'On':'Off'))
        else if(f['kind']=='text')TextFormField(key:ValueKey(files.first.path+f['name'].toString()+_historyRevisionV680.toString()),maxLength:f['candidate']==true?250:4000,initialValue:values[f['name']],enabled:!busy,
          decoration:InputDecoration(labelText:(f['label']??f['name']).toString(),border:const OutlineInputBorder()),onChanged:(v){_checkpointV680();setState(()=>values[f['name'] as String]=v);})
        else DropdownButtonFormField<String>(value:(f['options'] as List).contains(values[f['name']])?values[f['name']]:null,isExpanded:true,
          decoration:InputDecoration(labelText:(f['label']??f['name']).toString(),border:const OutlineInputBorder()),
          items:(f['options'] as List).cast<String>().toSet().map((v)=>DropdownMenuItem(value:v,child:Text(v,overflow:TextOverflow.ellipsis))).toList(),
          onChanged:busy?null:(v){if(v!=null)setState(()=>values[f['name'] as String]=v);}),
      ],
      FilledButton.tonalIcon(onPressed:busy?null:()=>work(editFormV665),icon:const Icon(Icons.draw_outlined),label:const _UiText('Metin ve imza')),
      if(filledPath!=null)const _UiText('Düzenlenen taslak hazır. Form alanlarını değiştirmeye devam edebilirsin.'),
    ]);
  }
  Widget comparisonView(){
    final c=comparison!,changed=(c['changed'] as List).cast<int>();
    final p=changed.isEmpty?1:changed[comparisonIndex.clamp(0,changed.length-1).toInt()];
    return _controlGroupV668([
      _UiText('A: '+c['a'].toString()+' sayfa • B: '+c['b'].toString()+' sayfa'),
      _UiText(changed.isEmpty?'Görsel fark bulunmadı (1000 px).':'Farklı / eksik sayfalar: '+changed.length.toString()),
      if(changed.isNotEmpty)Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
        IconButton(onPressed:comparisonIndex==0?null:()=>setState(()=>comparisonIndex--),icon:const Icon(Icons.chevron_left)),
        _UiText('Sayfa $p'),
        IconButton(onPressed:comparisonIndex+1>=changed.length?null:()=>setState(()=>comparisonIndex++),icon:const Icon(Icons.chevron_right)),
      ]),
      const _UiText('Sayfa sırasına göre görsel karşılaştırma; iç PDF yapısının aynı olduğunu kanıtlamaz.'),
      if(p<=(c['a'] as num)&&p<=(c['b'] as num))FilledButton.tonalIcon(onPressed:busy?null:()=>work(()async{
        textDiffV669=Map<String,dynamic>.from(await call('textDiff',{'other':files[1].path,'page':p-1}) as Map);
        textDiffPageV669=p;
      }),icon:const Icon(Icons.difference_outlined),label:Text(t669('Metin farklarını bul','Find text differences','Textunterschiede suchen'))),
      if(textDiffV669!=null&&textDiffPageV669==p)...[
        for(final key in ['removed','added'])...[
          Text(key=='removed'?t669('Çıkarılan','Removed','Entfernt'):t669('Eklenen','Added','Hinzugefügt'),style:const TextStyle(fontWeight:FontWeight.bold)),
          Text((textDiffV669![key] as List).isEmpty?'—':(textDiffV669![key] as List).join('\n'),style:TextStyle(color:key=='removed'?Theme.of(context).colorScheme.error:Theme.of(context).colorScheme.primary)),
        ],
        if(textDiffV669!['truncated']==true)Text(t669('Fark analizi satır sınırına ulaştı.','Text diff line limit reached.','Zeilenlimit erreicht.')),
        Text(t669('OCR sonucu eksik olabilir; boş fark tam eşitlik kanıtı değildir.','OCR may be incomplete; no differences does not prove equality.','OCR kann unvollständig sein; keine Unterschiede beweisen keine Gleichheit.')),
      ],

    ]);
  }
  Widget comparisonPreview(){
    final c=comparison!,changed=(c['changed'] as List).cast<int>();
    final p=changed.isEmpty?1:changed[comparisonIndex.clamp(0,changed.length-1).toInt()];
    return Row(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      for(int i=0;i<2;i++)Expanded(child:Column(children:[Text(i==0?'A':'B'),
        Expanded(child:p<=(c[i==0?'a':'b'] as num)?FutureBuilder<Uint8List?>(
          key:ValueKey('compare/$i/$p'),
          future:widget.channel.invokeMethod<Uint8List>('pdfReaderPage',{'path':files[i].path,'page':p-1,'maxSide':1000}),
          builder:(_,snap)=>snap.hasError?const Center(child:_UiText('Önizleme kullanılamıyor.')):snap.hasData?InteractiveViewer(minScale:1,maxScale:5,child:Center(child:Image.memory(snap.data!,fit:BoxFit.contain))):const Center(child:CircularProgressIndicator())):const Center(child:_UiText('Sayfa yok'))),
      ])),
    ]);
  }
  Widget compressionOptionsV665()=>Card(child:Padding(padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    const _UiText('Sıkıştırma düzeyi',style:TextStyle(fontWeight:FontWeight.w700,fontSize:17)),
    _horizontalV668([for(final preset in const [('minimum','Minimum sıkıştırma'),('recommended','Önerilen'),('maximum','Maksimum sıkıştırma'),('manual','Özel hedef')])
      ChoiceChip(label:_UiText(preset.$2),selected:compressionPreset==preset.$1,onSelected:busy?null:(_)=>setState(()=>compressionPreset=preset.$1))]),
    _UiText(const {'minimum':'Hedef: özgün boyutun %80’i','recommended':'Hedef: özgün boyutun %50’si','maximum':'Hedef: özgün boyutun %20’si','manual':'KB veya MB olarak gir'}[compressionPreset]!),
    if(compressionPreset=='manual')Row(children:[Expanded(child:TextField(controller:target,enabled:!busy,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:const InputDecoration(label:_UiText('Hedef boyut')))),const SizedBox(width:12),DropdownButton<String>(value:unit,items:const [DropdownMenuItem(value:'KB',child:Text('KB')),DropdownMenuItem(value:'MB',child:Text('MB'))],onChanged:busy?null:(v){if(v!=null)setState(()=>unit=v);})]),
    const SizedBox(height:8),const _UiText('Hedef garanti değildir. Ulaşılamazsa en küçük geçerli sonuç gösterilir.'),
  ])));
  Widget _receiptHeaderV667() {
    final color=Theme.of(context).colorScheme;
    return Padding(padding:const EdgeInsets.fromLTRB(12,10,12,4),child:Card(
      elevation:0,color:color.primaryContainer,
      child:Padding(padding:const EdgeInsets.all(10),child:Row(children:[
        InkWell(onTap:image==null||busy?null:()async{
          final bytes=image;
          if(bytes==null)return;
          await Navigator.push<void>(context,MaterialPageRoute(builder:(_)=>Scaffold(
            appBar:AppBar(title:Text(files.first.name,maxLines:1,overflow:TextOverflow.ellipsis)),
            body:SafeArea(child:Center(child:InteractiveViewer(minScale:1,maxScale:5,child:Image.memory(bytes,fit:BoxFit.contain)))))));
        },child:Container(width:70,height:96,decoration:BoxDecoration(color:color.surface,borderRadius:BorderRadius.circular(6)),
          clipBehavior:Clip.antiAlias,child:image==null?const Icon(Icons.receipt_long_outlined):Image.memory(image!,fit:BoxFit.contain))),
        const SizedBox(width:12),
        Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text(files.first.name,maxLines:2,overflow:TextOverflow.ellipsis,style:const TextStyle(fontWeight:FontWeight.w700)),
          Text(File(files.first.path).existsSync()?'${(File(files.first.path).lengthSync()/1024).toStringAsFixed(1)} KB • PDF':'PDF'),
          if(count>0)Row(children:[
            IconButton(tooltip:_ui('Önceki sayfa'),visualDensity:VisualDensity.compact,onPressed:busy||page==0?null:()=>work(()=>go(page-1)),icon:const Icon(Icons.chevron_left)),
            Text('${page+1}/$count'),
            IconButton(tooltip:_ui('Sonraki sayfa'),visualDensity:VisualDensity.compact,onPressed:busy||page+1>=count?null:()=>work(()=>go(page+1)),icon:const Icon(Icons.chevron_right)),
          ]),
        ])),
        IconButton(tooltip:_ui('PDF değiştir'),onPressed:busy?null:()=>work(select),icon:const Icon(Icons.swap_horiz)),
      ]))));
  }

  Future<void> editReceiptItemV669(int? index)async{
    final data=<String,dynamic>{if(index!=null)...receiptItemsV669[index]};
    final result=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:Text(t669('Ürün bilgisi','Item details','Artikelangaben')),
      content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
        for(final e in [('name',t669('Ürün','Item','Artikel')),('quantity',t669('Adet','Quantity','Menge')),('unitPrice',t669('Birim fiyat','Unit price','Stückpreis')),('amount',t669('Tutar','Amount','Betrag'))])
          TextFormField(initialValue:data[e.$1]?.toString()??'',maxLength:200,decoration:InputDecoration(labelText:e.$2),onChanged:(v)=>data[e.$1]=v)
      ])),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const _UiText('İptal')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const _UiText('Kaydet'))]));
    if(result==true&&mounted&&(data['name']?.toString()??'').trim().isNotEmpty)setState((){
      if(index==null){receiptItemsV669.add(data);}else{receiptItemsV669[index]=data;}receiptItemsManualV669=true;
    });
  }
  Widget receiptItemsPanelV669()=>_controlGroupV668([
    Text(t669('OCR ürün önerilerini doğrula.','Review OCR item suggestions.','OCR-Artikelvorschläge prüfen.')),
    for(var i=0;i<receiptItemsV669.length;i++)ListTile(dense:true,contentPadding:EdgeInsets.zero,title:Text(receiptItemsV669[i]['name']?.toString()??''),subtitle:Text(receiptItemsV669[i]['amount']?.toString()??''),onTap:busy?null:()=>editReceiptItemV669(i),trailing:IconButton(onPressed:busy?null:()=>setState((){receiptItemsV669.removeAt(i);receiptItemsManualV669=true;}),icon:const Icon(Icons.close))),
    TextButton.icon(onPressed:busy||receiptItemsV669.length>=200?null:()=>editReceiptItemV669(null),icon:const Icon(Icons.add),label:Text(t669('Ürün ekle','Add item','Artikel hinzufügen'))),
  ]);
  Widget _receiptField(String key,String label,TextEditingController controller)=>TextField(
    controller:controller,enabled:!busy,onChanged:(_)=>manualReceipt.add(key),
    decoration:InputDecoration(labelText:_ui(label),border:const OutlineInputBorder()));
  Widget _pageNavigation()=>Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
    IconButton(onPressed:busy||page==0?null:()=>work(()=>go(page-1)),icon:const Icon(Icons.chevron_left)),
    Text('${page+1} / $count'),
    IconButton(onPressed:busy||page+1>=count?null:()=>work(()=>go(page+1)),icon:const Icon(Icons.chevron_right)),
  ]);
  Widget _fixedPreview(){
    return LayoutBuilder(builder:(_,c){
      final maxW=math.min(c.maxWidth,math.max(1.0,c.maxHeight)*aspect);
      final preview=Center(child:SizedBox(width:maxW,height:maxW/aspect,child:pageView()));
      return InteractiveViewer(key:ValueKey('pro-preview/$page'),transformationController:_zoomV680,panEnabled:!(redact&&!maskZoom||form&&manualFormV672),minScale:1,maxScale:5,
        child:ColorFiltered(colorFilter:night?const ColorFilter.matrix([-1,0,0,0,255,0,-1,0,0,255,0,0,-1,0,255,0,0,0,1,0]):const ColorFilter.mode(Colors.transparent,BlendMode.dst),child:preview));
    });
  }
  List<_WorkbenchPanelV668> _panels(){
    if(receipt)return [
      _WorkbenchPanelV668('OCR',Icons.document_scanner,_controlGroupV668([
        FilledButton.tonalIcon(onPressed:busy?null:()=>work(()=>receiptHints(enhanced:true)),icon:const Icon(Icons.refresh),label:const _UiText('Ayrıntılı yeniden tara')),
        OutlinedButton.icon(onPressed:busy||receiptRaw.isEmpty?null:()=>showDialog<void>(context:context,builder:(ctx)=>AlertDialog(
          title:const _UiText('OCR metni'),content:SingleChildScrollView(child:SelectableText(receiptRaw)),
          actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const _UiText('Tamam'))])),icon:const Icon(Icons.text_snippet),label:const _UiText('OCR metni')),
        const _UiText('OCR önerileri otomatik olarak güncellenir; elle düzenlenen alanlar korunur.'),
      ])),
      _WorkbenchPanelV668(t669('Ürünler','Items','Artikel'),Icons.shopping_basket_outlined,receiptItemsPanelV669()),
      _WorkbenchPanelV668(t669('Arşiv','Archive','Archiv'),Icons.inventory_2_outlined,_controlGroupV668([
        SwitchListTile(contentPadding:EdgeInsets.zero,value:archiveReceiptV669,onChanged:busy?null:(v)=>setState(()=>archiveReceiptV669=v),title:Text(t669('Doğrulanan fişi arşivle','Archive confirmed receipt','Bestätigten Beleg archivieren'))),
        FilledButton.tonalIcon(onPressed:busy?null:()async{
          final result=await Navigator.push<_SmartDestinationV669>(context,MaterialPageRoute(builder:(_)=>_SmartHubV669(channel:widget.channel,initialTab:'receipts',pick:(_,__)async=>[])));
          if(mounted&&result?.path!=null)submit('ready',{'paths':[result!.path!]});
        },icon:const Icon(Icons.receipt_long),label:Text(t669('Fiş arşivi ve raporlar','Receipt archive and reports','Belegarchiv und Berichte'))),
      ])),
      _WorkbenchPanelV668(t669('Bilgiler','Details','Angaben'),Icons.storefront,_controlGroupV668([_receiptField('seller','Satıcı',receiptSeller),const SizedBox(height:8),Row(children:[Expanded(child:_receiptField('date','Tarih',receiptDate)),const SizedBox(width:8),Expanded(child:_receiptField('time','Saat',receiptExtra['time']!))]),const SizedBox(height:8),_receiptField('number','Fatura numarası',receiptExtra['number']!)])),
      _WorkbenchPanelV668('Tutar',Icons.payments_outlined,_controlGroupV668([
        Row(children:[Expanded(child:_receiptField('total','Toplam',receiptTotal)),const SizedBox(width:8),Expanded(child:_receiptField('currency','Para birimi',receiptExtra['currency']!))]),
        const SizedBox(height:8),Row(children:[Expanded(child:_receiptField('tax','Vergi',receiptExtra['tax']!)),const SizedBox(width:8),Expanded(child:_receiptField('net','Net tutar',receiptExtra['net']!))]),
      ])),
      _WorkbenchPanelV668(t669('Ödeme','Payment','Zahlung'),Icons.credit_card,_controlGroupV668([_receiptField('payment','Ödeme yöntemi',receiptExtra['payment']!),const SizedBox(height:8),_receiptField('category','Kategori',receiptExtra['category']!)])),
    ];
    if(form)return [_WorkbenchPanelV668('Form alanları',Icons.edit_note,formFields()),_WorkbenchPanelV668(t669('Konum ve biçim','Position and style','Position und Stil'),Icons.tune,_regionToolsV680())];
    if(compress)return [_WorkbenchPanelV668('Hedef boyut',Icons.compress,compressionOptionsV665())];
    if(redact)return [
      _WorkbenchPanelV668('Alan seç',Icons.crop_free,_controlGroupV668([
        OutlinedButton.icon(onPressed:busy?null:()=>work(()async{
          final raw=await call('sensitive',{'page':page}) as List? ?? [];
          final found=raw.map((e)=>Map<String,dynamic>.from(e as Map)).toList();
          if(found.isEmpty){status=t669('Bu sayfada hassas bilgi adayı bulunamadı. Elle kontrol et.','No sensitive-data candidate found. Review manually.','Keine Kandidaten gefunden. Manuell prüfen.');return;}
          if(await confirm(t669('Hassas bilgi adayları','Sensitive data candidates','Kandidaten für sensible Daten'),t669('Bulunan OCR bölgeleri işaretlenecek. Kaydetmeden önce her alanı kontrol et.','Detected OCR regions will be marked. Review each area before saving.','Erkannte OCR-Bereiche werden markiert. Vor dem Speichern alle prüfen.'))){
            _checkpointV680();masks.addAll(found.where((f)=>!masks.any((m)=>m['page']==f['page']&&m['x']==f['x']&&m['y']==f['y']&&m['w']==f['w']&&m['h']==f['h'])));
            maskZoom=true;
          }
        }),icon:const Icon(Icons.privacy_tip_outlined),label:Text(t669('Hassas bilgileri ara','Find sensitive data','Sensible Daten suchen'))),

        FilledButton.tonalIcon(onPressed:busy?null:()=>setState((){maskZoom=!maskZoom;start=null;end=null;}),icon:Icon(maskZoom?Icons.draw:Icons.zoom_in),label:_UiText(maskZoom?'Çizim modunu aç':'Yakınlaştır')),
        _UiText(maskZoom?'Gizlemek için çizim modunu aç.':'Gizlenecek alanı sürükleyerek seç.'),
        Text('${masks.length} • '+_ui('Seçili alanlar')),
        OutlinedButton.icon(onPressed:busy||masks.isEmpty?null:(){_checkpointV680();setState((){masks.removeLast();_maskIndexV680=-1;});},icon:const Icon(Icons.undo),label:const _UiText('Son alanı geri al')),
      ])),
      _WorkbenchPanelV668(t669('Konum ve renk','Position and color','Position und Farbe'),Icons.tune,_regionToolsV680()),
    ];
    if(reader)return [
      _WorkbenchPanelV668('Ses',Icons.volume_up,_controlGroupV668([
        DropdownButton<String>(value:speechLanguage,isExpanded:true,items:const [
          DropdownMenuItem(value:'tr',child:_UiText('Türkçe ses')),DropdownMenuItem(value:'de',child:Text('Deutsch')),DropdownMenuItem(value:'en',child:Text('English')),
        ],onChanged:busy?null:(v){if(v!=null)setState(()=>speechLanguage=v);}),
        Row(children:[Expanded(child:FilledButton.tonalIcon(onPressed:busy?null:()=>work(()=>read(true)),icon:const Icon(Icons.play_arrow),label:const _UiText('Sesli oku'))),
          IconButton(onPressed:()=>widget.channel.invokeMethod<void>('ttsStopV65'),icon:const Icon(Icons.stop),tooltip:_ui('Durdur'))]),
      ])),
      _WorkbenchPanelV668('Metin',Icons.text_fields,_controlGroupV668([OutlinedButton(onPressed:busy?null:()=>work(()=>read(false)),child:const _UiText('Metni göster')),if(text.isNotEmpty)...[OutlinedButton.icon(onPressed:busy?null:()=>Navigator.push<void>(context,MaterialPageRoute(builder:(_)=>extractedTextPageV685(text,widget.channel))),icon:const Icon(Icons.text_snippet_outlined),label:Text(_v670('Metni düzenle / dışa aktar','Edit / export text','Text bearbeiten / exportieren'))),SelectableText(text)]])),
      _WorkbenchPanelV668('Not',Icons.note_add,_controlGroupV668([
        TextField(controller:note,maxLines:2,decoration:const InputDecoration(label:_UiText('Sayfa notu'))),
        OutlinedButton(onPressed:busy?null:()=>work(()async{if(note.text.trim().isNotEmpty)submit('note',{'page':page,'text':note.text});}),child:const _UiText('Notu TXT olarak arşivle')),
      ])),
      _WorkbenchPanelV668('Görünüm',Icons.visibility,_controlGroupV668([
        OutlinedButton.icon(onPressed:()=>setState(()=>night=!night),icon:const Icon(Icons.dark_mode),label:const _UiText('Gece modu')),
        OutlinedButton.icon(onPressed:busy?null:()=>work(()async{await call('bookmark',{'page':page});status='Sayfa işaretlendi.';}),icon:const Icon(Icons.bookmark),label:const _UiText('Bu sayfayı işaretle')),
      ])),
    ];
    return [if(compare&&comparison!=null)_WorkbenchPanelV668('Farklar',Icons.compare,comparisonView())
      else if(compare)_WorkbenchPanelV668('Dosyalar',Icons.folder_open,_controlGroupV668([
        for(var i=0;i<files.length;i++)ListTile(dense:true,leading:Text(i==0?'A':'B'),title:Text(files[i].name,maxLines:1,overflow:TextOverflow.ellipsis),trailing:IconButton(onPressed:busy?null:()=>setState((){files.removeAt(i);comparison=null;}),icon:const Icon(Icons.close))),
        if(files.length<2)OutlinedButton.icon(onPressed:busy?null:()=>work(select),icon:const Icon(Icons.add),label:const _UiText('PDF ekle')),
      ]))
      else const _WorkbenchPanelV668('Görseller',Icons.image_outlined,_UiText('Gömülü JPEG akışı uygunsa doğrudan çıkarılır; diğer desteklenen resimler PNG olarak kaydedilir.'))];
  }
  @override
  Widget build(BuildContext context)=>PopScope(canPop:!busy,child:Scaffold(
    appBar:AppBar(title:ToolTitleV676(tool:widget.mode,label:AppStrings(widget.lang).tool(widget.mode,widget.mode))),
    body:SafeArea(top:false,child:LayoutBuilder(builder:(_,limits){
      final keyboard=MediaQuery.viewInsetsOf(context).bottom>0;
      final hasPreview=files.isNotEmpty&&count>0&&!compare&&!keyboard&&limits.maxHeight>330;
      return Column(children:[

        if(busy)const LinearProgressIndicator(),
        if(files.isEmpty)Expanded(child:Column(children:[
          Expanded(child:ToolEmptySceneV677(tool:widget.mode)),
          FilledButton.icon(onPressed:busy?null:()=>work(select),icon:const Icon(Icons.folder_open),label:_UiText(compare?'PDF ekle':receipt?_v670('Tara veya dosya seç','Scan or choose file','Scannen oder Datei wählen'):'PDF seç')),
          const SizedBox(height:20),
        ]))else...[
          if(receipt&&!hasPreview&&!keyboard)_receiptHeaderV667() else if(!keyboard)ListTile(dense:true,visualDensity:VisualDensity.compact,
            title:Text(files.first.name,maxLines:1,overflow:TextOverflow.ellipsis),
            subtitle:Text(files.first.size==null?'PDF':'${(files.first.size!/1024).toStringAsFixed(1)} KB • PDF'),
            trailing:IconButton(tooltip:_ui(compare?'Seçimi temizle':'PDF değiştir'),onPressed:busy?null:compare?()=>setState((){files=[];comparison=null;}):()=>work(select),icon:Icon(compare?Icons.close:Icons.swap_horiz))),
          if(hasPreview)Expanded(flex:5,child:ColoredBox(color:Theme.of(context).colorScheme.surfaceContainerHighest,child:_fixedPreview())),
          if(hasPreview)Row(children:[Expanded(child:_pageNavigation()),if(form||redact)_historyBarV680()]),
          if(compare&&comparison!=null&&!keyboard&&limits.maxHeight>330)Expanded(flex:5,child:comparisonPreview()),
          Expanded(flex:4,child:_WorkbenchDeckV668(key:ValueKey('professional/${files.first.path}/${comparison!=null}'),panels:_panels(),busy:busy,hideTabs:keyboard)),
          if(receipt&&receiptWarningsV673.isNotEmpty&&!keyboard)Padding(padding:const EdgeInsets.symmetric(horizontal:10),child:TextButton.icon(icon:const Icon(Icons.warning_amber_rounded),onPressed:()=>showDialog<void>(context:context,builder:(ctx)=>AlertDialog(title:Text(t669('OCR kontrolü','OCR review','OCR-Prüfung')),content:Text(receiptWarningsV673.map((w)=>switch(w){
            'totalMissing'=>t669('Toplam okunamadı.','Total not found.','Gesamtbetrag nicht erkannt.'),
            'totalConflict'=>t669('OCR okumaları farklı toplamlar buldu; fişi kontrol et.','OCR passes disagree on the total; check the receipt.','OCR-Durchläufe liefern unterschiedliche Beträge; Beleg prüfen.'),
            'sellerMissing'=>t669('Satıcı okunamadı.','Merchant not found.','Händler nicht erkannt.'),
            'dateMissing'=>t669('Tarih okunamadı.','Date not found.','Datum nicht erkannt.'),
            'taxMismatch'=>t669('Net + vergi toplamla uyuşmuyor.','Net plus tax does not match total.','Netto plus Steuer stimmt nicht mit Gesamtbetrag überein.'),
            _=>t669('Kalem toplamı farklı; indirim veya eksik satır kontrolü gerekli.','Item sum differs; check discounts and missing rows.','Positionssumme weicht ab; Rabatte und fehlende Zeilen prüfen.')
          }).join('\n')),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const _UiText('Tamam'))])),label:Text(t669('OCR önerilerinde kontrol gerekiyor','OCR suggestions require review','OCR-Vorschläge prüfen')))),
          if(status.isNotEmpty)Padding(padding:const EdgeInsets.symmetric(horizontal:10),child:_UiText(status,maxLines:2,overflow:TextOverflow.ellipsis)),
          if(!reader&&!keyboard)Padding(padding:const EdgeInsets.fromLTRB(14,6,14,10),child:SizedBox(width:double.infinity,child:FilledButton.icon(
            onPressed:busy||(receipt&&count==0)||(form&&fields.isEmpty&&filledPath==null)||(compare&&files.length!=2)?null:(){if(comparison!=null&&compare){submit('compareReport',{'other':files[1].path});}else{unawaited(work(run));}},
            icon:Icon(compare?Icons.compare:Icons.check),label:_UiText(compare?(comparison!=null?'Karşılaştırma raporunu kaydet':'Karşılaştır'):receipt?'CSV olarak kaydet':'İşlemi başlat')))),
        ],
      ]);
    })),
  ));
}
