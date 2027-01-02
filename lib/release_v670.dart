part of 'main.dart';

String _v670(String tr,String en,String de)=>_smartTextV669(tr,en,de);

/// Uses Android's permitted metadata only. External locations can still be
/// opened via SAF; selected documents are copied only upon confirmation.
class _DevicePickerV670 extends StatefulWidget {
  const _DevicePickerV670({required this.channel,required this.mime,required this.multiple,required this.location,required this.browse});
  final MethodChannel channel;
  final String mime,location;
  final bool multiple;
  final Future<List<_ToolInput>> Function() browse;
  @override State<_DevicePickerV670> createState()=>_DevicePickerV670State();
}
class _DevicePickerV670State extends State<_DevicePickerV670>{
  final Map<String,Map<String,dynamic>> rows={};
  final Map<String,_ToolInput> imported={};
  final Set<String> selected={};
  String query='',error='';
  bool loading=true,busy=false;
  bool matches(String name){
    final mime=widget.mime;
    final type=_mimeForNameV670(name);
    return mime=='*/*'||mime==type||(mime=='image/*'&&type.startsWith('image/'));
  }
  @override void initState(){super.initState();unawaited(load());}
  Future<void> load()async{
    try{
      final data=await widget.channel.invokeListMethod<dynamic>('listDeviceV54')??[];
      if(!mounted)return;
      setState((){
        rows.removeWhere((k,v)=>!imported.containsKey(k));
        for(final raw in data.whereType<Map>()){
          final row=Map<String,dynamic>.from(raw);
          final uri=row['uri']?.toString()??'',name=row['name']?.toString()??'';
          if(uri.isEmpty||!matches(name))continue;
          if(widget.location=='downloads'&&!uri.toLowerCase().contains('download')&&row['source']!='downloads')continue;
          rows[uri]=row;
        }
        selected.removeWhere((key)=>!rows.containsKey(key));
      });
    }catch(e){if(mounted)setState(()=>error=_errorV664(e));}
    finally{if(mounted)setState(()=>loading=false);}
  }
  Future<void> grantV671()async{
    setState(()=>busy=true);
    try{
      await widget.channel.invokeMethod<dynamic>(widget.location=='gallery'?'grantMediaV54':'connectFolderV54');
      if(mounted){setState(()=>loading=true);await load();}
    }catch(e){if(mounted)setState(()=>error=_errorV664(e));}
    finally{if(mounted)setState(()=>busy=false);}
  }
  void toggle(String key)=>setState((){
    if(selected.remove(key))return;
    if(!widget.multiple)selected.clear();
    selected.add(key);
  });
  Future<void> browse()async{
    setState(()=>busy=true);
    try{
      final files=await widget.browse();
      if(!mounted)return;
      setState((){
        if(files.isNotEmpty&&!widget.multiple)selected.clear();
        for(final file in files){
          final key=file.path;
          imported[key]=file;
          rows[key]={'name':file.name,'size':file.size,'modified':0};
          selected.add(key);
          if(!widget.multiple)break;
        }
      });
    }catch(e){if(mounted)setState(()=>error=_errorV664(e));}
    finally{if(mounted)setState(()=>busy=false);}
  }
  Future<void> done()async{
    setState((){busy=true;error='';});
    final output=<_ToolInput>[];
    try{
      for(final key in selected){
        if(imported.containsKey(key)){output.add(imported[key]!);continue;}
        final meta=await widget.channel.invokeMapMethod<String,dynamic>('getFileMeta',{'uri':key});
        final path=meta?['cachedPath'] as String?;
        if(path==null||!await File(path).exists())throw StateError(_v670('Dosya açılamadı','Cannot access file','Datei nicht verfügbar'));
        final row=rows[key]!;
        output.add(_ToolInput(path,row['name'].toString(),(row['size'] as num?)?.toInt()));
      }
      if(mounted)Navigator.pop(context,output);
    }catch(e){if(mounted)setState(()=>error=_errorV664(e));}
    finally{if(mounted)setState(()=>busy=false);}
  }
  @override Widget build(BuildContext context){
    final c=Theme.of(context).colorScheme;
    final visible=rows.entries.where((e)=>FileFoldersV52.fold(e.value['name'].toString()).contains(FileFoldersV52.fold(query))).toList()
      ..sort((a,b)=>((b.value['modified'] as num?)??0).compareTo((a.value['modified'] as num?)??0));
    return PopScope(canPop:!busy,child:Scaffold(
      appBar:AppBar(title:Text(widget.location=='downloads'?_ui('İndirmeler'):widget.location=='gallery'?_ui('Galeri'):_ui('Cihazdaki dosyalar'))),
      body:SafeArea(child:Column(children:[
        Padding(padding:const EdgeInsets.fromLTRB(16,6,16,6),child:TextField(enabled:!busy,onChanged:(v)=>setState(()=>query=v),decoration:InputDecoration(prefixIcon:const Icon(Icons.search),hintText:_ui('Dosya adı ara'),filled:true,border:OutlineInputBorder(borderRadius:BorderRadius.circular(18),borderSide:BorderSide.none)))),
        Padding(padding:const EdgeInsets.symmetric(horizontal:16),child:Row(children:[
          Expanded(child:Text(_v670('${selected.length} seçili','${selected.length} selected','${selected.length} ausgewählt'),style:const TextStyle(fontWeight:FontWeight.w700))),
          if(widget.multiple)TextButton(onPressed:busy||visible.isEmpty?null:()=>setState(()=>selected.addAll(visible.map((e)=>e.key))),child:const _UiText('Tümünü seç')),
          TextButton(onPressed:busy||selected.isEmpty?null:()=>setState(selected.clear),child:const _UiText('Temizle')),
        ])),
        if(loading||busy)const LinearProgressIndicator(),
        if(error.isNotEmpty)Padding(padding:const EdgeInsets.all(8),child:Text(error,style:TextStyle(color:c.error))),
        Expanded(child:visible.isEmpty?Center(child:Padding(padding:const EdgeInsets.all(24),child:Text(loading?_v670('Dosyalar aranıyor…','Finding files…','Dateien werden gesucht…'):_v670('Bu konumda erişilebilir dosya yok. Diğer konumlara göz atabilirsiniz.','No accessible files here. Browse other locations.','Keine zugänglichen Dateien. Andere Orte durchsuchen.'),textAlign:TextAlign.center))):ListView.builder(itemCount:visible.length,itemBuilder:(_,i){
          final e=visible[i],row=e.value;final chosen=selected.contains(e.key);
          final size=(row['size'] as num?)?.toInt(),modified=(row['modified'] as num?)?.toInt()??0;
          return Card(margin:const EdgeInsets.fromLTRB(12,3,12,3),color:chosen?c.primaryContainer:c.surface,child:ListTile(
            onTap:busy?null:()=>toggle(e.key),selected:chosen,
            leading:SizedBox(width:44,height:52,child:imported.containsKey(e.key)?Icon(Icons.description,color:c.primary):_DeviceThumbV670(key:ValueKey(e.key),channel:widget.channel,uri:e.key,name:row['name'].toString())),
            title:Text(row['name'].toString(),maxLines:2,overflow:TextOverflow.ellipsis),
            subtitle:Text([if(size!=null)'${(size/1024).toStringAsFixed(1)} KB',if(modified>0)DateTime.fromMillisecondsSinceEpoch(modified).toLocal().toString().substring(0,10)].join(' • ')),
            trailing:Icon(chosen?Icons.check_circle:Icons.radio_button_unchecked,color:chosen?c.primary:c.outline),
          ));
        })),
        Padding(padding:const EdgeInsets.fromLTRB(16,6,16,12),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          TextButton.icon(onPressed:busy?null:grantV671,icon:const Icon(Icons.folder_shared_outlined),label:Text(widget.location=='gallery'?_v670('Galeri erişimi ver','Grant gallery access','Galeriezugriff erlauben'):_v670('Klasör bağla','Connect folder','Ordner verbinden'))),
          OutlinedButton.icon(onPressed:busy?null:browse,icon:const Icon(Icons.folder_open),label:Text(_v670('Diğer konumlara göz at','Browse other locations','Andere Orte durchsuchen'))),
          FilledButton.icon(onPressed:busy||selected.isEmpty?null:done,icon:const Icon(Icons.check),label:Text('${_ui('Tamam')} (${selected.length})')),
        ])),
      ])),
    ));
  }
}
String _mimeForNameV670(String name){
  final ext=name.split('.').last.toLowerCase();
  return switch(ext){
    'pdf'=>'application/pdf','docx'=>'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    'doc'=>'application/msword','xlsx'=>'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet','xls'=>'application/vnd.ms-excel',
    'pptx'=>'application/vnd.openxmlformats-officedocument.presentationml.presentation','ppt'=>'application/vnd.ms-powerpoint',
    'jpg'||'jpeg'=>'image/jpeg','png'||'webp'||'bmp'||'gif'||'heic'||'heif'||'tiff'=>'image/$ext',
    'txt'=>'text/plain','csv'=>'text/csv',_=>'application/octet-stream'};
}
class _DeviceThumbV670 extends StatefulWidget{
  const _DeviceThumbV670({super.key,required this.channel,required this.uri,required this.name});
  final MethodChannel channel;final String uri,name;
  @override State<_DeviceThumbV670> createState()=>_DeviceThumbV670State();
}
class _DeviceThumbV670State extends State<_DeviceThumbV670>{
  late final Future<Uint8List?> image=widget.channel.invokeMethod<Uint8List>('deviceThumbnailV55',{'uri':widget.uri,'name':widget.name});
  @override Widget build(BuildContext context)=>FutureBuilder<Uint8List?>(future:image,builder:(_,s)=>s.hasData?Image.memory(s.data!,fit:BoxFit.contain,errorBuilder:(_,__,___)=>const Icon(Icons.description)):Icon(_mimeForNameV670(widget.name)=='application/pdf'?Icons.picture_as_pdf_outlined:Icons.description_outlined,color:Theme.of(context).colorScheme.primary));
}

/// Full-screen book split with a normalized, user-controlled gutter.
class _BookSplitV670 extends StatefulWidget{
  const _BookSplitV670({required this.path,required this.channel});
  final String path;final MethodChannel channel;
  @override State<_BookSplitV670> createState()=>_BookSplitV670State();
}
class _BookSplitV670State extends State<_BookSplitV670>{
  double split=.5,lower=.5;bool busy=true,dewarp=true,rtl=false;String error='';
  late String orientedPath=widget.path;
  late Future<Size> size=File(orientedPath).readAsBytes().then(_v48ImageSize);
  bool sideways=false;
  Future<void> rotate(int direction)async{
    if(busy)return;
    setState(()=>busy=true);
    try{
      final p=await widget.channel.invokeMethod<String>('rotateBookV696',{'path':orientedPath,'quarter':direction});
      if(p==null||p.isEmpty)throw StateError('Rotation failed');
      if(!mounted)return;
      setState((){orientedPath=p;size=File(p).readAsBytes().then(_v48ImageSize);split=.5;lower=.5;error='';});
      await init();
    }catch(e){if(mounted)setState(()=>error=_errorV664(e));}finally{if(mounted)setState(()=>busy=false);}
  }
  @override void initState(){super.initState();unawaited(init());}
  Future<void> init()async{
    try{final side=await widget.channel.invokeMethod<bool>('bookSidewaysV696',{'path':orientedPath})??false;if(mounted)setState(()=>sideways=side);final r=await widget.channel.invokeListMethod<num>('bookGutterLineV671',{'path':orientedPath});if(mounted&&r?.length==2)setState((){split=r![0].clamp(.15,.85).toDouble();lower=r[1].clamp(.15,.85).toDouble();});}catch(_){}finally{if(mounted)setState(()=>busy=false);}
  }
  Future<void> accept()async{
    if(sideways){
      final proceed=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:Text(_v670('Sayfa yönünü kontrol edin','Check page orientation','Seitenausrichtung prüfen')),content:Text(_v670('Birleşim çizgisi yatay olabilir. Yine de dikey çizgiden ayırmak istiyor musunuz?','The gutter may be horizontal. Split along the vertical line anyway?','Der Buchfalz könnte waagerecht sein. Trotzdem senkrecht teilen?')),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const _UiText('İptal')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const _UiText('Devam et'))]));
      if(!mounted||proceed!=true)return;
    }
    setState(()=>busy=true);
    try{final paths=await widget.channel.invokeListMethod<String>('splitBookV65',{'path':orientedPath,'ratio':split,'bottomRatio':lower,'dewarpV675':dewarp})??[];if(paths.length!=2)throw StateError('Kitap sayfası ayrılamadı.');if(mounted)Navigator.pop(context,rtl?paths.reversed.toList():paths);}
    catch(e){if(mounted)setState(()=>error=_errorV664(e));}finally{if(mounted)setState(()=>busy=false);}
  }
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const _UiText('Kitap Tara')),body:SafeArea(child:Column(children:[
    Expanded(child:FutureBuilder<Size>(future:size,builder:(_,s)=>!s.hasData?Center(child:s.hasError?const Icon(Icons.broken_image):const CircularProgressIndicator()):Center(child:Padding(padding:const EdgeInsets.all(12),child:AspectRatio(aspectRatio:s.data!.aspectRatio,child:LayoutBuilder(builder:(_,box)=>GestureDetector(
      onHorizontalDragUpdate:busy?null:(d)=>setState((){
        if(d.localPosition.dy<box.maxHeight/2){split=(split+d.delta.dx/box.maxWidth).clamp(.15,.85).toDouble();}
        else{lower=(lower+d.delta.dx/box.maxWidth).clamp(.15,.85).toDouble();}
      }),
      child:Stack(fit:StackFit.expand,children:[Image.file(File(orientedPath),fit:BoxFit.fill),CustomPaint(painter:_BookLineV671(split,lower))]),
    ))))))),
    if(sideways)Padding(padding:const EdgeInsets.symmetric(horizontal:12),child:Text(_v670('Yatay kitap birleşimi bulundu. Önce sayfaları düz yönde döndürün.','Horizontal gutter detected. Rotate the pages upright first.','Waagerechter Buchfalz erkannt. Seiten zuerst aufrecht drehen.'),textAlign:TextAlign.center)),
    Row(mainAxisAlignment:MainAxisAlignment.center,children:[
      TextButton.icon(onPressed:busy?null:()=>rotate(-1),icon:const Icon(Icons.rotate_left),label:Text(_v670('Sola döndür','Rotate left','Links drehen'))),
      TextButton.icon(onPressed:busy?null:()=>rotate(1),icon:const Icon(Icons.rotate_right),label:Text(_v670('Sağa döndür','Rotate right','Rechts drehen'))),
    ]),
    Text(_v670('Üst ve alt tutamaçları ayrı ayarla','Adjust both ends of the gutter','Beide Endpunkte einstellen')),
    SizedBox(height:44,child:Row(children:[Expanded(child:Slider(value:split,min:.15,max:.85,onChanged:busy?null:(v)=>setState(()=>split=v))),Expanded(child:Slider(value:lower,min:.15,max:.85,onChanged:busy?null:(v)=>setState(()=>lower=v)))])),
    SwitchListTile(dense:true,title:Text(_v670('Otomatik eğrilik düzeltme','Automatic curve correction','Automatische Wölbungskorrektur')),value:dewarp,onChanged:busy?null:(v)=>setState(()=>dewarp=v)),
    SwitchListTile(dense:true,title:Text(_v670('Sağdan sola sayfa sırası','Right-to-left page order','Seitenfolge rechts nach links')),value:rtl,onChanged:busy?null:(v)=>setState(()=>rtl=v)),
    if(error.isNotEmpty)Text(error),
    Padding(padding:const EdgeInsets.all(12),child:Row(children:[Expanded(child:OutlinedButton(onPressed:busy?null:()=>Navigator.pop(context,[orientedPath]),child:const _UiText('Tek sayfalar'))),const SizedBox(width:8),Expanded(child:FilledButton(onPressed:busy?null:accept,child:const _UiText('Ortadan ayır')))])),
  ])));
}

class _BookLineV671 extends CustomPainter{
  final double top,bottom;
  _BookLineV671(this.top,this.bottom);
  @override void paint(Canvas canvas,Size size){
    final a=Offset(top*size.width,0),b=Offset(bottom*size.width,size.height);
    final ink=Paint()..color=Colors.tealAccent..strokeWidth=3;
    canvas.drawLine(a,b,ink);
    for(final f in [.08,.92]){final c=Offset.lerp(a,b,f)!;canvas.drawCircle(c,12,Paint()..color=Colors.teal);canvas.drawCircle(c,5,Paint()..color=Colors.white);}
  }
  @override bool shouldRepaint(covariant _BookLineV671 old)=>top!=old.top||bottom!=old.bottom;
}
class _IdGlareHintV671 extends StatefulWidget{
  const _IdGlareHintV671({super.key,required this.path});
  final String path;
  @override State<_IdGlareHintV671> createState()=>_IdGlareHintV671State();
}
class _IdGlareHintV671State extends State<_IdGlareHintV671>{
  late final Future<bool?> pending=const MethodChannel('tospik/saf_picker').invokeMethod<bool>('idGlareV671',{'path':widget.path});
  @override Widget build(BuildContext context)=>FutureBuilder<bool?>(future:pending,builder:(_,snapshot)=>snapshot.data==true?Padding(padding:const EdgeInsets.symmetric(horizontal:12),child:Text(_v670('Işık yansıması olabilir. Yazıları kontrol edin veya yeniden çekin.','Possible glare. Check the text or retake.','Mögliche Spiegelung. Text prüfen oder erneut aufnehmen.'),style:TextStyle(color:Theme.of(context).colorScheme.error))):const SizedBox.shrink());
}
class _TypedSignatureV670 extends StatefulWidget{
  const _TypedSignatureV670();
  @override State<_TypedSignatureV670> createState()=>_TypedSignatureV670State();
}
class _TypedSignatureV670State extends State<_TypedSignatureV670>{
  final name=TextEditingController();Color ink=const Color(0xff102a43);bool busy=false;
  bool serif=true;
  TextStyle get style=>TextStyle(fontSize:42,fontFamily:serif?'serif':'sans-serif',fontStyle:FontStyle.italic,color:ink);
  @override void dispose(){name.dispose();super.dispose();}
  Future<void> save()async{
    setState(()=>busy=true);
    final painter=TextPainter(text:TextSpan(text:name.text.trim(),style:style),textDirection:TextDirection.ltr,maxLines:1)..layout(maxWidth:620);
    final recorder=ui.PictureRecorder();final canvas=Canvas(recorder);
    painter.paint(canvas,const Offset(12,12));
    final picture=recorder.endRecording();
    try{
      final image=await picture.toImage((painter.width+24).ceil(),(painter.height+24).ceil());
      try{final data=await image.toByteData(format:ui.ImageByteFormat.png);if(mounted)Navigator.pop(context,data?.buffer.asUint8List());}finally{image.dispose();}
    }finally{picture.dispose();painter.dispose();if(mounted)setState(()=>busy=false);}
  }
  @override Widget build(BuildContext context)=>AlertDialog(title:Text(_v670('Yazılı imza','Typed signature','Getippte Unterschrift')),content:Column(mainAxisSize:MainAxisSize.min,children:[
    TextField(controller:name,maxLength:55,onChanged:(_)=>setState((){}),decoration:InputDecoration(labelText:_v670('Adınız','Your name','Ihr Name'))),
    Container(color:Colors.white,width:double.infinity,height:90,alignment:Alignment.center,child:FittedBox(fit:BoxFit.scaleDown,child:Text(name.text,style:style))),
    Wrap(spacing:8,children:[for(final color in [const Color(0xff102a43),Colors.black,Colors.blue.shade800])InkWell(onTap:()=>setState(()=>ink=color),child:CircleAvatar(radius:15,backgroundColor:color,child:ink==color?const Icon(Icons.check,color:Colors.white):null)),TextButton(onPressed:()=>setState(()=>serif=!serif),child:const _UiText('Yazı tipi'))]),
  ]),actions:[TextButton(onPressed:busy?null:()=>Navigator.pop(context),child:const _UiText('İptal')),FilledButton(onPressed:busy||name.text.trim().isEmpty?null:save,child:const _UiText('Ekle'))]);
}

/// Extracted text stays on device. No translation or model download.
Widget extractedTextPageV685(String text,MethodChannel channel)=>_ExtractedTextPageV685(text:text,channel:channel);
class _ExtractedTextPageV685 extends StatefulWidget {
  const _ExtractedTextPageV685({required this.text,required this.channel});
  final String text;
  final MethodChannel channel;
  @override State<_ExtractedTextPageV685> createState()=>_ExtractedTextPageV685State();
}
class _ExtractedTextPageV685State extends State<_ExtractedTextPageV685>{
  late final _input=TextEditingController(text:widget.text);
  bool _busy=false;
  String _error='';
  @override void dispose(){_input.dispose();super.dispose();}
  Future<void> _export(String format)async{
    if(_busy||_input.text.trim().isEmpty)return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState((){_busy=true;_error='';});
    try{
      final path=await widget.channel.invokeMethod<String>('exportExtractedTextV685',{'text':_input.text,'format':format});
      if(!mounted||path==null)return;
      final mime=switch(format){'pdf'=>'application/pdf','docx'=>'application/vnd.openxmlformats-officedocument.wordprocessingml.document',_=>'text/plain'};
      final saved=await widget.channel.invokeMethod<bool>('saveFile',{'sourcePath':path,'fileName':'Tospik-OCR.$format','mimeType':mime});
      if(mounted&&saved==true)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(_v670('Metin kaydedildi','Text saved','Text gespeichert'))));
    }catch(e){if(mounted)setState(()=>_error=_errorV664(e));}
    finally{if(mounted)setState(()=>_busy=false);}
  }
  Future<void> _share()async{
    if(_input.text.trim().isEmpty)return;
    try{await widget.channel.invokeMethod<void>('shareText',{'text':_input.text});}
    catch(e){if(mounted)setState(()=>_error=_errorV664(e));}
  }
  @override Widget build(BuildContext context)=>Scaffold(
    appBar:AppBar(title:Text(_v670('Algılanan metin','Extracted text','Erkannter Text')),actions:[
      IconButton(tooltip:_v670('Özgün metne dön','Restore original text','Originaltext wiederherstellen'),onPressed:_busy?null:()=>setState(()=>_input.text=widget.text),icon:const Icon(Icons.restart_alt)),
    ]),
    body:SafeArea(child:Padding(padding:const EdgeInsets.all(12),child:Column(children:[
      Row(children:[const Icon(Icons.document_scanner_outlined),const SizedBox(width:8),Expanded(child:Text(_v670('OCR sonucunu kontrol edip düzelt.','Review and correct the OCR result.','OCR-Ergebnis überprüfen und korrigieren.')))]),
      const SizedBox(height:8),
      Expanded(child:Card(clipBehavior:Clip.antiAlias,child:Padding(padding:const EdgeInsets.all(12),child:TextField(
        key:const ValueKey('ocr-result-v685'),controller:_input,enabled:!_busy,expands:true,minLines:null,maxLines:null,
        textAlignVertical:TextAlignVertical.top,onChanged:(_)=>setState((){}),decoration:const InputDecoration(border:InputBorder.none))))),
      if(_error.isNotEmpty)Text(_error,style:TextStyle(color:Theme.of(context).colorScheme.error)),
      if(_busy)const LinearProgressIndicator(),
      Text(_v670('${_input.text.length} karakter','${_input.text.length} characters','${_input.text.length} Zeichen'),style:Theme.of(context).textTheme.bodySmall),
      Row(children:[
        Expanded(child:FilledButton.icon(onPressed:_busy||_input.text.isEmpty?null:()async{
          await Clipboard.setData(ClipboardData(text:_input.text));
          if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(_v670('Metin kopyalandı','Text copied','Text kopiert'))));
        },icon:const Icon(Icons.copy),label:Text(_ui('Kopyala')))),
        IconButton(tooltip:_ui('Paylaş'),onPressed:_busy||_input.text.isEmpty?null:_share,icon:const Icon(Icons.share)),
        PopupMenuButton<String>(key:const ValueKey('ocr-export-v685'),tooltip:_v670('Dışa aktar','Export','Exportieren'),enabled:!_busy&&_input.text.isNotEmpty,icon:const Icon(Icons.download),onSelected:_export,itemBuilder:(_)=>[for(final format in ['txt','docx','pdf'])PopupMenuItem(value:format,child:Text(format.toUpperCase()))]),
      ]),
    ]))));
}

/// Reuses the same signature pad, typed signature, and encrypted collection
/// as the document signature editor.
Future<String?> _pickScanSignatureV675(BuildContext context,MethodChannel channel)async{
  final choice=await showDialog<String>(context:context,builder:(ctx)=>SimpleDialog(title:Text(_v670('İmza','Signature','Unterschrift')),children:[
    SimpleDialogOption(onPressed:()=>Navigator.pop(ctx,'draw'),child:const _UiText('İmza çiz')),
    SimpleDialogOption(onPressed:()=>Navigator.pop(ctx,'type'),child:Text(_v670('Yazılı imza','Typed signature','Getippte Unterschrift'))),
    SimpleDialogOption(onPressed:()=>Navigator.pop(ctx,'saved'),child:Text(_v670('İmzalarım','My signatures','Meine Unterschriften'))),
  ]));
  if(choice==null||!context.mounted)return null;
  if(choice=='saved'){
    final rows=await channel.invokeListMethod<dynamic>('signatureV671',{'action':'list'})??[];
    if(!context.mounted)return null;
    final id=await showDialog<String>(context:context,builder:(ctx)=>SimpleDialog(title:Text(_v670('İmzalarım','My signatures','Meine Unterschriften')),children:[
      if(rows.isEmpty)Padding(padding:const EdgeInsets.all(16),child:Text(_v670('Kayıtlı imza yok.','No saved signatures.','Keine gespeicherten Unterschriften.'))),
      for(final row in rows.whereType<Map>())ListTile(leading:const Icon(Icons.draw),title:Text(DateTime.fromMillisecondsSinceEpoch((row['created'] as num).toInt()).toLocal().toString().substring(0,16)),onTap:()=>Navigator.pop(ctx,row['id'].toString())),
    ]));
    if(id==null)return null;
    return channel.invokeMethod<String>('signatureV671',{'action':'use','id':id});
  }
  final bytes=await showDialog<Uint8List>(context:context,builder:(_)=>choice=='draw'?const _SignaturePadDialog():const _TypedSignatureV670());
  if(bytes==null||bytes.isEmpty)return null;
  return channel.invokeMethod<String>('saveSignaturePng',{'bytes':bytes});
}

class _IdQualityV675 extends StatefulWidget {
  const _IdQualityV675({super.key,required this.path});
  final String path;
  @override State<_IdQualityV675> createState()=>_IdQualityV675State();
}
class _IdQualityV675State extends State<_IdQualityV675>{
  late final Future<Map<dynamic,dynamic>?> _quality=const MethodChannel('tospik/saf_picker').invokeMapMethod<dynamic,dynamic>('idQualityV675',{'path':widget.path});
  @override Widget build(BuildContext context)=>FutureBuilder<Map<dynamic,dynamic>?>(future:_quality,builder:(_,snapshot){
    if(snapshot.hasError)return const SizedBox.shrink();
    final data=snapshot.data;
    if(data==null)return const SizedBox.shrink();
    final hints=<String>[
      if(data['glare']==true)_v670('Yansıma ihtimali','Possible glare','Mögliche Spiegelung'),
      if(data['lowDetail']==true)_v670('Düşük detay / netlik','Low detail / sharpness','Geringe Details / Schärfe'),
      if(data['small']==true)_v670('Dar görüntü','Narrow image','Schmales Bild'),
    ];
    if(hints.isEmpty)return const SizedBox.shrink();
    return Padding(padding:const EdgeInsets.symmetric(horizontal:14),child:Text(hints.join(' • ')+' — '+_v670('Yazıları kontrol edin.','Check the text.','Text prüfen.'),style:TextStyle(color:Theme.of(context).colorScheme.error)));
  });
}

/// File-level before/after. Office is a content preview, not simulated pixel
/// rendering; unsupported formats display metadata and can be opened externally.
Widget fileComparisonV685(MethodChannel channel,String original,String output)=>_FileComparisonV685(channel:channel,original:original,output:output,formatSize:(n)=>n==null?'—':'$n B');
class _FileComparisonV685 extends StatefulWidget {
  const _FileComparisonV685({required this.channel,required this.original,required this.output,required this.formatSize,this.onOpenInternal});
  final MethodChannel channel;
  final String original,output;
  final String Function(int?) formatSize;
  final void Function(String)? onOpenInternal;
  @override State<_FileComparisonV685> createState()=>_FileComparisonV685State();
}
class _FileComparisonV685State extends State<_FileComparisonV685>{
  int _display=1;
  Widget panel(String path,String title)=>_ComparisonPanelV685(key:ValueKey(path),channel:widget.channel,path:path,title:title,formatSize:widget.formatSize,onOpenInternal:widget.onOpenInternal);
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(_v670('Önce / sonra','Before / after','Vorher / nachher'))),body:SafeArea(child:Column(children:[
    Padding(padding:const EdgeInsets.all(6),child:SegmentedButton<int>(segments:[
      ButtonSegment(value:0,label:Text(_v670('Önce','Before','Vorher'))),
      ButtonSegment(value:1,label:Text(_v670('Yan yana','Side by side','Nebeneinander'))),
      ButtonSegment(value:2,label:Text(_v670('Sonra','After','Nachher'))),
    ],selected:{_display},onSelectionChanged:(v)=>setState(()=>_display=v.first))),
    Expanded(child:_display==0?panel(widget.original,_v670('Önce','Before','Vorher')):_display==2?panel(widget.output,_v670('Sonra','After','Nachher')):Row(children:[Expanded(child:panel(widget.original,_v670('Önce','Before','Vorher'))),Expanded(child:panel(widget.output,_v670('Sonra','After','Nachher')))])),
  ])));
}
class _ComparisonPanelV685 extends StatefulWidget{
  const _ComparisonPanelV685({super.key,required this.channel,required this.path,required this.title,required this.formatSize,this.onOpenInternal});
  final MethodChannel channel;final String path,title;final String Function(int?) formatSize;
  final void Function(String)? onOpenInternal;
  @override State<_ComparisonPanelV685> createState()=>_ComparisonPanelV685State();
}
class _ComparisonPanelV685State extends State<_ComparisonPanelV685>{
  String get ext=>widget.path.split('.').last.toLowerCase();
  bool get pdf=>ext=='pdf';
  bool get image=>const ['jpg','jpeg','png','webp','gif','bmp'].contains(ext);
  bool get content=>const ['xlsx','docx','pptx','txt','csv','md'].contains(ext);
  Future<List<Map>>? _data;
  int _part=0;
  @override void initState(){super.initState();if(content&&ext!='xlsx'&&ext!='docx'&&ext!='pptx')_data=widget.channel.invokeListMethod<Map>('comparisonContentV685',{'path':widget.path}).then((v)=>v??[]);}
  Widget preview(){
    if(pdf||image)return Column(children:[SizedBox(height:34,child:Center(child:Text(_v670('Kaynak belge önizlemesi','Source document preview','Quelldokumentvorschau'),style:Theme.of(context).textTheme.bodySmall,textAlign:TextAlign.center,maxLines:2,overflow:TextOverflow.ellipsis))),Expanded(child:_WorkspacePreviewV48(channel:widget.channel,path:widget.path,pdf:pdf,image:image,expand:true,comparisonTopV697:true))]);
    if(ext=='xlsx'||ext=='docx'||ext=='pptx')return _OfficeEditorV679(key:ValueKey('comparison-${widget.path}'),item:ProcessedItem(path:widget.path,name:File(widget.path).uri.pathSegments.last,tool:'comparison',mimeType:ext=='xlsx'?'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet':ext=='pptx'?'application/vnd.openxmlformats-officedocument.presentationml.presentation':'application/vnd.openxmlformats-officedocument.wordprocessingml.document',createdAt:DateTime.now()),onExternal:(){},readOnlyPreview:true);
    if(!content)return Center(child:Text(_v670('Bu biçim için dosya bilgileri gösteriliyor.','Showing file details for this format.','Dateiinformationen für dieses Format.')));
    return FutureBuilder<List<Map>>(future:_data,builder:(ctx,snap){
      if(snap.hasError)return Center(child:Text(_v670('İçerik önizlenemedi. Dosyayı aç.','Content preview unavailable. Open the file.','Inhaltsvorschau nicht verfügbar. Datei öffnen.')));
      if(!snap.hasData)return const Center(child:CircularProgressIndicator());
      final items=snap.data!;
      if(items.isEmpty)return Center(child:Text(_v670('İçerik önizlemesi yok.','No content preview.','Keine Inhaltsvorschau.')));
      final p=items[_part],rows=p['rows'] as List?;
      return Column(children:[
        Padding(padding:const EdgeInsets.all(6),child:Text(_v670('İçerik önizlemesi — özgün sayfa görünümü değil','Content preview — not original page rendering','Inhaltsvorschau — keine originale Seitendarstellung'),style:Theme.of(context).textTheme.bodySmall)),
        if(items.length>1)Row(children:[IconButton(onPressed:_part>0?()=>setState(()=>_part--):null,icon:const Icon(Icons.chevron_left)),Expanded(child:Text('${_part+1} / ${items.length}',textAlign:TextAlign.center)),IconButton(onPressed:_part+1<items.length?()=>setState(()=>_part++):null,icon:const Icon(Icons.chevron_right))]),
        Expanded(child:rows==null?SingleChildScrollView(padding:const EdgeInsets.all(8),child:SelectableText((p['text'] as String? ?? '').isEmpty?_v670('Düzenlenebilir metin yok. Görüntüyü dosyayı açarak incele.','No editable text. Open the file to view its image.','Kein bearbeitbarer Text. Datei zur Bildansicht öffnen.'):(p['text'] as String))):
          SingleChildScrollView(scrollDirection:Axis.horizontal,child:SizedBox(width:math.max(1,rows.fold<int>(0,(n,r)=>math.max(n,(r as List).length)))*105.0,child:ListView.builder(itemCount:rows.length,itemBuilder:(_,i)=>Row(children:[for(final cell in rows[i] as List)Container(width:105,height:32,padding:const EdgeInsets.all(4),decoration:BoxDecoration(border:Border.all(color:Theme.of(context).dividerColor)),child:Text('$cell',maxLines:1,overflow:TextOverflow.ellipsis))]))))),
        if(p['truncated']==true)Text(_v670('Sınırlı önizleme','Limited preview','Begrenzte Vorschau')),
      ]);
    });
  }
  @override Widget build(BuildContext context)=>Column(children:[
    Padding(padding:const EdgeInsets.all(6),child:Column(children:[
      Text(widget.title,style:const TextStyle(fontWeight:FontWeight.bold)),
      Text('${ext.toUpperCase()} • ${widget.formatSize(File(widget.path).existsSync()?File(widget.path).lengthSync():null)}',maxLines:1,overflow:TextOverflow.ellipsis),
    ])),
    Expanded(child:preview()),
    TextButton.icon(onPressed:()async{if(widget.onOpenInternal!=null&&(pdf||image||content)){widget.onOpenInternal!(widget.path);return;}try{await widget.channel.invokeMethod<void>('openFile',{'sourcePath':widget.path,'mimeType':pdf?'application/pdf':image?'image/*':ext=='xlsx'?'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet':ext=='docx'?'application/vnd.openxmlformats-officedocument.wordprocessingml.document':ext=='pptx'?'application/vnd.openxmlformats-officedocument.presentationml.presentation':const ['txt','csv','md'].contains(ext)?'text/plain':'application/octet-stream'});}catch(e){if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(_errorV664(e))));}},icon:Icon(widget.onOpenInternal!=null&&(pdf||image||content)?Icons.description_outlined:Icons.open_in_new),label:const _UiText('Dosyayı aç')),
  ]);
}
