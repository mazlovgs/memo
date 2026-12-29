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
        for(final raw in data.whereType<Map>()){
          final row=Map<String,dynamic>.from(raw);
          final uri=row['uri']?.toString()??'',name=row['name']?.toString()??'';
          if(uri.isEmpty||!matches(name))continue;
          if(widget.location=='downloads'&&!uri.toLowerCase().contains('/download')&&row['source']!='downloads')continue;
          rows[uri]=row;
        }
      });
    }catch(e){if(mounted)setState(()=>error=_errorV664(e));}
    finally{if(mounted)setState(()=>loading=false);}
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
  double split=.5;bool busy=true;String error='';
  late final Future<Size> size=File(widget.path).readAsBytes().then(_v48ImageSize);
  @override void initState(){super.initState();unawaited(init());}
  Future<void> init()async{
    try{final r=await widget.channel.invokeMethod<double>('bookGutterV670',{'path':widget.path});if(mounted&&r!=null)setState(()=>split=r.clamp(.15,.85).toDouble());}catch(_){}finally{if(mounted)setState(()=>busy=false);}
  }
  Future<void> accept()async{
    setState(()=>busy=true);
    try{final paths=await widget.channel.invokeListMethod<String>('splitBookV65',{'path':widget.path,'ratio':split})??[];if(paths.length!=2)throw StateError('Kitap sayfası ayrılamadı.');if(mounted)Navigator.pop(context,paths);}
    catch(e){if(mounted)setState(()=>error=_errorV664(e));}finally{if(mounted)setState(()=>busy=false);}
  }
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const _UiText('Kitap Tara')),body:SafeArea(child:Column(children:[
    Expanded(child:FutureBuilder<Size>(future:size,builder:(_,s)=>!s.hasData?Center(child:s.hasError?const Icon(Icons.broken_image):const CircularProgressIndicator()):Center(child:Padding(padding:const EdgeInsets.all(12),child:AspectRatio(aspectRatio:s.data!.aspectRatio,child:LayoutBuilder(builder:(_,box)=>GestureDetector(
      onHorizontalDragUpdate:busy?null:(d)=>setState(()=>split=(split+d.delta.dx/box.maxWidth).clamp(.15,.85).toDouble()),
      child:Stack(fit:StackFit.expand,children:[Image.file(File(widget.path),fit:BoxFit.fill),Positioned(left:box.maxWidth*split-2,top:0,bottom:0,width:4,child:ColoredBox(color:Colors.tealAccent)),Positioned(left:(box.maxWidth*split-16).clamp(0.0,box.maxWidth-32).toDouble(),top:box.maxHeight/2-16,child:const CircleAvatar(radius:16,backgroundColor:Colors.teal,child:Icon(Icons.drag_indicator,color:Colors.white)))]),
    ))))))),
    Text(_v670('Ayırma çizgisini sürükleyin','Drag the dividing line','Trennlinie verschieben')),
    Slider(value:split,min:.15,max:.85,onChanged:busy?null:(v)=>setState(()=>split=v)),
    if(error.isNotEmpty)Text(error),
    Padding(padding:const EdgeInsets.all(12),child:Row(children:[Expanded(child:OutlinedButton(onPressed:busy?null:()=>Navigator.pop(context,[widget.path]),child:const _UiText('Tek sayfalar'))),const SizedBox(width:8),Expanded(child:FilledButton(onPressed:busy?null:accept,child:const _UiText('Ortadan ayır')))])),
  ])));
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
