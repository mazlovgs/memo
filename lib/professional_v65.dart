part of 'main.dart';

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
  bool busy=false,night=false,maskZoom=false;
  String status='',text='',unit='KB',compressionPreset='recommended';
  late String speechLanguage=const ['tr','de','en'].contains(widget.lang)?widget.lang:'tr';
  String? filledPath;
  int count=0,page=0;
  Uint8List? image;
  double aspect=1;
  Offset? start,end;
  final masks=<Map<String,dynamic>>[];
  final draftNotes=<int,String>{};
  List<Map<String,dynamic>> fields=[];
  final values=<String,String>{};
  final target=TextEditingController(text:'500'),note=TextEditingController();
  Map<String,dynamic>? comparison;
  bool get receipt=>widget.mode=='Fiş ve Fatura Bilgileri';
  final receiptSeller=TextEditingController(),receiptDate=TextEditingController(),receiptTotal=TextEditingController();
  final receiptExtra={for(final key in ['time','tax','currency','number','category','payment'])key:TextEditingController()};
  bool get reader=>widget.mode=='Profesyonel Okuyucu';
  bool get redact=>widget.mode=='Kalıcı Bilgi Gizle';
  bool get form=>widget.mode=='Akıllı Form Doldur';
  bool get compare=>widget.mode=='PDF Karşılaştır';
  bool get compress=>widget.mode=='Hedef Boyuta Sıkıştır';
  Future<dynamic> call(String action,[Map<String,dynamic> args=const {}])=>widget.channel.invokeMethod<dynamic>('professionalV65',{'action':action,'path':files.first.path,...args});
  @override
  void initState(){super.initState();if(files.isNotEmpty)WidgetsBinding.instance.addPostFrameCallback((_)=>work(load));}
  @override
  void dispose(){if(reader)unawaited(widget.channel.invokeMethod<void>('ttsStopV65').catchError((Object _){}));target.dispose();note.dispose();receiptSeller.dispose();receiptDate.dispose();receiptTotal.dispose();for(final c in receiptExtra.values)c.dispose();super.dispose();}
  Future<void> work(Future<void> Function() task)async{
    if(busy||!mounted)return;
    setState((){busy=true;status='';});
    try{await task();}catch(e){if(mounted)status=_errorV664(e);}
    finally{if(mounted)setState(()=>busy=false);}
  }
  Future<void> select()async{
    final picked=await widget.pick();if(!mounted||picked.isEmpty)return;
    files=compare?[...files,...picked].take(2).toList():[picked.first];
    count=0;page=0;image=null;masks.clear();fields=[];values.clear();comparison=null;filledPath=null;text='';draftNotes.clear();note.clear();receiptSeller.clear();receiptDate.clear();receiptTotal.clear();for(final c in receiptExtra.values)c.clear();
    await load();
  }
  Future<void> load()async{
    if(form){
      final raw=await call('fields') as List?;
      fields=(raw??[]).map((e)=>Map<String,dynamic>.from(e as Map)).toList();
      for(final f in fields){values[f['name'] as String]=f['value']?.toString()??'';}
    }
    if(reader||redact||receipt||form||compress){count=await widget.channel.invokeMethod<int>('pdfReaderInfo',{'path':files.first.path})??0;if(count<1)throw StateError('PDF sayfası bulunamadı.');if(reader){final saved=await call('bookmark') as int? ?? 0;page=saved.clamp(0,count-1).toInt();}await preview();}
    if(receipt&&mounted){try{await receiptHints();}catch(e){if(mounted)status=_errorV664(e);}}
  }
  Future<void> preview()async{
    final bytes=await widget.channel.invokeMethod<Uint8List>('pdfReaderPage',{'path':files.first.path,'page':page,'maxSide':1600});
    if(bytes==null)throw StateError('Sayfa açılamadı.');
    final codec=await ui.instantiateImageCodec(bytes);
    try{final frame=await codec.getNextFrame();aspect=frame.image.width/frame.image.height;frame.image.dispose();}finally{codec.dispose();}
    image=bytes;
  }
  Future<void> go(int p)async{if(reader)await widget.channel.invokeMethod<void>('ttsStopV65');draftNotes[page]=note.text;page=p;image=null;text='';note.text=draftNotes[p]??'';start=null;end=null;await preview();}
  void submit(String action,Map<String,dynamic> args){
    widget.submit(_ProJobV66(action,{'path':files.first.path,...args}));
  }
  Future<bool> confirm(String title,String message)async{
    if(!mounted)return false;
    return await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:_UiText(title),content:_UiText(message),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const _UiText('İptal')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const _UiText('Devam'))]))==true;
  }
  Future<void> run()async{
    if(receipt){
      submit('receipt',{'values':{'seller':receiptSeller.text,'date':receiptDate.text,'total':receiptTotal.text,for(final e in receiptExtra.entries)e.key:e.value.text,'language':UiStringsV472.language}});
    }else if(form){
      final changed=<String,String>{for(final f in fields)if(values[f['name']]!=(f['value']?.toString()??''))(f['name'] as String):values[f['name']]??''};
      if(changed.isEmpty){if(filledPath!=null){submit('ready',{'paths':[filledPath!]});return;}status='Formda değişiklik yok.';return;}
      submit('fill',{'values':changed});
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
  Future<void> receiptHints()async{
    final r=Map<String,dynamic>.from(await call('receiptHints',{'page':page}) as Map);
    if(!mounted)return;
    final controllers={'seller':receiptSeller,'date':receiptDate,'total':receiptTotal,...receiptExtra};
    for(final e in controllers.entries){
      final raw=r[e.key]?.toString()??'';
      final hint=e.key=='payment'?(raw=='card'?_ui('Kart'):raw=='cash'?_ui('Nakit'):raw):raw;
      if(e.value.text.trim().isEmpty&&hint.isNotEmpty)e.value.text=hint;
    }
    status='OCR önerilerini kontrol edip düzeltin; otomatik değerler doğrulanmış değildir.';
  }
  Future<void> read(bool speak)async{
    text=await call('text',{'page':page}) as String? ?? '';
    if(text.trim().isEmpty){status='Okunabilir metin yok.';return;}
    if(speak)await widget.channel.invokeMethod<void>('ttsSpeakV65',{'text':text,'lang':speechLanguage});
  }
  Offset norm(Offset p,BoxConstraints c)=>Offset((p.dx/c.maxWidth).clamp(0,1).toDouble(),(p.dy/c.maxHeight).clamp(0,1).toDouble());
  Widget pageView(){
    if(image==null)return const SizedBox(height:180,child:Center(child:CircularProgressIndicator()));
    return AspectRatio(aspectRatio:aspect,child:LayoutBuilder(builder:(_,c){
      final current=masks.where((m)=>m['page']==page);
      Rect region(Map<String,dynamic> m)=>Rect.fromLTWH((m['x'] as num).toDouble()*c.maxWidth,(m['y'] as num).toDouble()*c.maxHeight,(m['w'] as num).toDouble()*c.maxWidth,(m['h'] as num).toDouble()*c.maxHeight);
      return GestureDetector(
        onTapUp:redact&&!busy&&!maskZoom?(d){
          final pos=norm(d.localPosition,c);
          setState((){
            if(start==null){start=pos;end=pos;}
            else{final r=Rect.fromPoints(start!,pos);if(r.width>.006&&r.height>.006)masks.add({'page':page,'x':r.left,'y':r.top,'w':r.width,'h':r.height});start=null;end=null;}
          });
        }:null,
        onPanStart:redact&&!busy&&!maskZoom?(d)=>setState((){start=norm(d.localPosition,c);end=start;}):null,
        onPanUpdate:redact&&!busy&&!maskZoom?(d)=>setState(()=>end=norm(d.localPosition,c)):null,
        onPanEnd:redact&&!busy&&!maskZoom?(_){if(start==null||end==null)return;final r=Rect.fromPoints(start!,end!);setState((){if(r.width>.006&&r.height>.006)masks.add({'page':page,'x':r.left,'y':r.top,'w':r.width,'h':r.height});start=null;end=null;});}:null,
        onPanCancel:()=>setState((){start=null;end=null;}),
        child:Stack(fit:StackFit.expand,children:[
          Image.memory(image!,fit:BoxFit.fill),
          for(final m in current)Positioned.fromRect(rect:region(m),child:const ColoredBox(color:Colors.black)),
          if(start!=null&&end!=null)Positioned.fromRect(rect:Rect.fromPoints(Offset(start!.dx*c.maxWidth,start!.dy*c.maxHeight),Offset(end!.dx*c.maxWidth,end!.dy*c.maxHeight)),child:const ColoredBox(color:Colors.black54))
        ]));
    }));
  }
  // Prepare a temporary copy with current AcroForm values, then edit/sign it
  // in the same canvas. Cancel leaves the original fields and values intact.
  Future<void> editFormV665()async{
    final changed=<String,String>{for(final f in fields)if(values[f['name']]!=(f['value']?.toString()??''))(f['name'] as String):values[f['name']]??''};
    final source=changed.isEmpty?files.first.path:await call('fill',{'values':changed}) as String;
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
  Widget formFields()=>Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    if(fields.isEmpty)const _UiText('Doldurulabilir PDF form alanı yok. Düz PDF için metin düzenleyiciyi kullan.'),
    for(final f in fields)Padding(padding:const EdgeInsets.only(bottom:10),child:f['kind']=='text'?
      TextFormField(key:ValueKey(files.first.path+f['name'].toString()),initialValue:values[f['name']],enabled:!busy,
        decoration:InputDecoration(labelText:f['name'].toString(),border:const OutlineInputBorder()),onChanged:(v)=>values[f['name'] as String]=v):
      DropdownButtonFormField<String>(value:(f['options'] as List).contains(values[f['name']])?values[f['name']]:null,isExpanded:true,
        decoration:InputDecoration(labelText:f['name'].toString(),border:const OutlineInputBorder()),
        items:(f['options'] as List).cast<String>().toSet().map((v)=>DropdownMenuItem(value:v,child:Text(v,overflow:TextOverflow.ellipsis))).toList(),
        onChanged:busy?null:(v){if(v!=null)setState(()=>values[f['name'] as String]=v);})),
    FilledButton.tonalIcon(onPressed:busy?null:()=>work(editFormV665),icon:const Icon(Icons.draw_outlined),label:const _UiText('Metin ve imza')),
    if(filledPath!=null)const _UiText('Düzenlenen taslak hazır. Form alanlarını değiştirmeye devam edebilirsin.'),
  ]);
  Widget comparisonView(){
    final c=comparison!,changed=(c['changed'] as List).cast<int>();
    return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      _UiText('A: '+c['a'].toString()+' sayfa • B: '+c['b'].toString()+' sayfa'),
      _UiText(changed.isEmpty?'Görsel fark bulunmadı (1000 px).':'Farklı / eksik sayfalar: '+changed.join(', ')),
      const _UiText('Sayfa sırasına göre görsel karşılaştırma; iç PDF yapısının aynı olduğunu kanıtlamaz.'),
      for(final p in changed.take(20))ExpansionTile(title:_UiText('Sayfa $p'),children:[Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
        for(int i=0;i<2;i++)Expanded(child:Column(children:[Text(i==0?'A':'B'),
          if(p<=(c[i==0?'a':'b'] as num))FutureBuilder<Uint8List?>(future:widget.channel.invokeMethod<Uint8List>('pdfReaderPage',{'path':files[i].path,'page':p-1,'maxSide':600}),builder:(_,s)=>s.hasData?Image.memory(s.data!):const SizedBox(height:70,child:Center(child:_UiText('Önizleme'))))else const _UiText('Sayfa yok')]))
      ])])
    ]);
  }
  Widget compressionOptionsV665()=>Card(child:Padding(padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    const _UiText('Sıkıştırma düzeyi',style:TextStyle(fontWeight:FontWeight.w700,fontSize:17)),
    for(final preset in const [('minimum','Minimum sıkıştırma','Hedef: özgün boyutun %80’i'),('recommended','Önerilen','Hedef: özgün boyutun %50’si'),('maximum','Maksimum sıkıştırma','Hedef: özgün boyutun %20’si'),('manual','Özel hedef','KB veya MB olarak gir')])
      RadioListTile<String>(contentPadding:EdgeInsets.zero,value:preset.$1,groupValue:compressionPreset,onChanged:busy?null:(v)=>setState(()=>compressionPreset=v!),title:_UiText(preset.$2),subtitle:_UiText(preset.$3)),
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

  @override
  Widget build(BuildContext context)=>PopScope(canPop:!busy,child:Scaffold(appBar:AppBar(title:Text(AppStrings(widget.lang).tool(widget.mode,widget.mode))),body:SafeArea(top:false,child:Column(children:[
    if(receipt&&files.isNotEmpty&&MediaQuery.viewInsetsOf(context).bottom==0)_receiptHeaderV667(),
    Expanded(child:ListView(padding:const EdgeInsets.all(16),children:[
    if(busy)const LinearProgressIndicator(),
    if(files.isEmpty) SceneV597(asset:toolVisualV597(widget.mode),height:120),
    if(!receipt)for(var i=0;i<files.length;i++)Card(child:ListTile(leading:SizedBox(width:42,height:54,child:_InputPdfThumb(key:ValueKey(files[i].path),path:files[i].path,channel:widget.channel)),title:Text(files[i].name,maxLines:2,overflow:TextOverflow.ellipsis),subtitle:_UiText((compare?(i==0?'A • ':'B • '):'')+(File(files[i].path).existsSync()?(File(files[i].path).lengthSync()/1024).toStringAsFixed(1)+' KB':'PDF')),trailing:compare?IconButton(tooltip:_ui('Kaldır'),onPressed:busy?null:()=>setState((){files.removeAt(i);comparison=null;}),icon:const Icon(Icons.close)):null)),
    if((!receipt&&(!compare||files.length<2))||files.isEmpty)FilledButton.icon(onPressed:busy?null:()=>work(select),icon:const Icon(Icons.folder_open),label:_UiText(compare?'PDF ekle':'PDF seç')),
    if(compare&&files.isNotEmpty)TextButton(onPressed:busy?null:()=>setState((){files=[];comparison=null;}),child:const _UiText('Seçimi temizle')),
    if(files.isEmpty)const Padding(padding:EdgeInsets.symmetric(vertical:12),child:_UiText('Başlamak için PDF seç.',textAlign:TextAlign.center)),
    if(files.isNotEmpty)...[
      if(form)formFields(),
      if(compress)compressionOptionsV665(),
      if(!form&&!compress&&!reader&&!redact&&!compare&&!receipt)const _UiText('Gömülü JPEG akışı uygunsa doğrudan çıkarılır; diğer desteklenen resimler PNG olarak kaydedilir.'),
      if((reader||redact||receipt||form||compress)&&count>0)...[
        if(!receipt)...[
        if(redact)_UiText('İki karşı köşeye dokun veya alanı sürükleyerek çiz. Alan sayısı: '+masks.length.toString()),
        if(reader||redact)Row(children:[if(reader)TextButton.icon(onPressed:()=>setState(()=>night=!night),icon:const Icon(Icons.dark_mode),label:const _UiText('Gece modu')),if(redact)TextButton.icon(onPressed:()=>setState(()=>maskZoom=!maskZoom),icon:Icon(maskZoom?Icons.edit:Icons.zoom_in),label:_UiText(maskZoom?'Alan seçimine dön':'Yakınlaştır'))]),
        if(reader||redact&&maskZoom)InteractiveViewer(minScale:1,maxScale:4,child:ColorFiltered(colorFilter:night?const ColorFilter.matrix([-1,0,0,0,255,0,-1,0,0,255,0,0,-1,0,255,0,0,0,1,0]):const ColorFilter.mode(Colors.transparent,BlendMode.dst),child:pageView()))else Center(child:ConstrainedBox(constraints:BoxConstraints(maxWidth:math.min(MediaQuery.sizeOf(context).width-32,math.max(100.0,MediaQuery.sizeOf(context).height*.43*aspect))),child:pageView())),
        Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
          IconButton(onPressed:busy||page==0?null:()=>work(()=>go(page-1)),icon:const Icon(Icons.chevron_left)),
          Text((page+1).toString()+' / '+count.toString()),
          IconButton(onPressed:busy||page+1>=count?null:()=>work(()=>go(page+1)),icon:const Icon(Icons.chevron_right))]),
        if(redact)OutlinedButton(onPressed:busy||(masks.isEmpty&&start==null)?null:()=>setState((){if(start!=null){start=null;end=null;}else{masks.removeLast();}}),child:const _UiText('Son alanı geri al')),
        ],
        if(receipt)...[
          const _UiText('Fiş ve fatura bilgileri',style:TextStyle(fontSize:18,fontWeight:FontWeight.w700)),
          const SizedBox(height:8),
          OutlinedButton.icon(onPressed:busy?null:()=>work(receiptHints),icon:const Icon(Icons.document_scanner),label:const _UiText('Bu sayfadan OCR önerisi al')),
          TextField(controller:receiptSeller,enabled:!busy,decoration:const InputDecoration(label:_UiText('Satıcı'))),
          TextField(controller:receiptDate,enabled:!busy,decoration:const InputDecoration(label:_UiText('Tarih'))),
          TextField(controller:receiptTotal,enabled:!busy,decoration:const InputDecoration(label:_UiText('Toplam'))),
          for(final e in const {'time':'Saat','tax':'Vergi','currency':'Para birimi','number':'Fatura numarası','category':'Kategori','payment':'Ödeme yöntemi'}.entries)Padding(padding:const EdgeInsets.only(top:8),child:TextField(controller:receiptExtra[e.key],enabled:!busy,decoration:InputDecoration(labelText:_ui(e.value),border:const OutlineInputBorder()))),
          const _UiText('Alanları doğrulayarak CSV olarak arşivle.'),
        ],
        if(reader)...[
          DropdownButton<String>(value:speechLanguage,isExpanded:true,items:const [
            DropdownMenuItem(value:'tr',child:_UiText('Türkçe ses')),
            DropdownMenuItem(value:'de',child:_UiText('Deutsch')),
            DropdownMenuItem(value:'en',child:_UiText('English')),
          ],onChanged:busy?null:(v){if(v!=null)setState(()=>speechLanguage=v);}),
          OutlinedButton.icon(onPressed:busy?null:()=>work(()async{await call('bookmark',{'page':page});status='Sayfa işaretlendi.';}),icon:const Icon(Icons.bookmark),label:const _UiText('Bu sayfayı işaretle')),
          Wrap(spacing:8,children:[
            FilledButton.icon(onPressed:busy?null:()=>work(()=>read(true)),icon:const Icon(Icons.volume_up),label:const _UiText('Sayfayı sesli oku')),
            OutlinedButton(onPressed:()=>widget.channel.invokeMethod<void>('ttsStopV65'),child:const _UiText('Durdur')),
            OutlinedButton(onPressed:busy?null:()=>work(()=>read(false)),child:const _UiText('Metni göster'))]),
          if(text.isNotEmpty)SelectableText(text),
          TextField(controller:note,maxLines:4,decoration:const InputDecoration(label:_UiText('Sayfa notu'),border:OutlineInputBorder())),
          OutlinedButton.icon(onPressed:busy?null:()=>work(()async{if(note.text.trim().isEmpty)return;submit('note',{'page':page,'text':note.text});}),icon:const Icon(Icons.note_add),label:const _UiText('Notu TXT olarak arşivle')),
        ],
      ],

      if(comparison!=null)comparisonView(),
    ],
    if(status.isNotEmpty)Padding(padding:const EdgeInsets.symmetric(vertical:12),child:SelectableText(_ui(status))),
  ])),
    if(files.isNotEmpty&&!reader)SafeArea(top:false,child:Padding(padding:const EdgeInsets.fromLTRB(16,8,16,12),child:SizedBox(width:double.infinity,child:FilledButton.icon(onPressed:busy||(receipt&&count==0)||(form&&fields.isEmpty&&filledPath==null)||(compare&&files.length!=2)?null:(){if(comparison!=null&&compare){submit('compareReport',{'other':files[1].path});}else{unawaited(work(run));}},icon:Icon(compare?Icons.compare:Icons.check),label:_UiText(compare?(comparison!=null?'Karşılaştırma raporunu kaydet':'Karşılaştır'):receipt?'CSV olarak kaydet':'İşlemi başlat'))))),
  ]))));
}
