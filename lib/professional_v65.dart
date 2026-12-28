part of 'main.dart';

class _ProV65Page extends StatefulWidget {
  final String mode,lang;
  final MethodChannel channel;
  final List<_ToolInput> initial;
  final Future<List<_ToolInput>> Function() pick;
  final void Function(_ProJobV66) submit;
  final void Function(String,String) edit;
  const _ProV65Page({required this.mode,required this.lang,required this.channel,required this.initial,required this.pick,required this.submit,required this.edit});
  @override
  State<_ProV65Page> createState()=>_ProV65State();
}
class _ProV65State extends State<_ProV65Page>{
  late List<_ToolInput> files=List.of(widget.initial);
  bool busy=false,night=false,maskZoom=false;
  String status='',text='',unit='KB';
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
  bool get reader=>widget.mode=='Profesyonel Okuyucu';
  bool get redact=>widget.mode=='Kalıcı Bilgi Gizle';
  bool get form=>widget.mode=='Akıllı Form Doldur';
  bool get compare=>widget.mode=='PDF Karşılaştır';
  bool get compress=>widget.mode=='Hedef Boyuta Sıkıştır';
  Future<dynamic> call(String action,[Map<String,dynamic> args=const {}])=>widget.channel.invokeMethod<dynamic>('professionalV65',{'action':action,'path':files.first.path,...args});
  @override
  void initState(){super.initState();if(files.isNotEmpty)WidgetsBinding.instance.addPostFrameCallback((_)=>work(load));}
  @override
  void dispose(){if(reader)unawaited(widget.channel.invokeMethod<void>('ttsStopV65').catchError((Object _){}));target.dispose();note.dispose();receiptSeller.dispose();receiptDate.dispose();receiptTotal.dispose();super.dispose();}
  Future<void> work(Future<void> Function() task)async{
    if(busy||!mounted)return;
    setState((){busy=true;status='';});
    try{await task();}catch(e){if(mounted)status=_errorV664(e);}
    finally{if(mounted)setState(()=>busy=false);}
  }
  Future<void> select()async{
    final picked=await widget.pick();if(!mounted||picked.isEmpty)return;
    files=compare?[...files,...picked].take(2).toList():[picked.first];
    count=0;page=0;image=null;masks.clear();fields=[];values.clear();comparison=null;filledPath=null;text='';draftNotes.clear();note.clear();receiptSeller.clear();receiptDate.clear();receiptTotal.clear();
    await load();
  }
  Future<void> load()async{
    if(form){
      final raw=await call('fields') as List?;
      fields=(raw??[]).map((e)=>Map<String,dynamic>.from(e as Map)).toList();
      for(final f in fields){values[f['name'] as String]=f['value']?.toString()??'';}
    }
    if(reader||redact||receipt||form||compress){count=await widget.channel.invokeMethod<int>('pdfReaderInfo',{'path':files.first.path})??0;if(count<1)throw StateError('PDF sayfası bulunamadı.');if(reader){final saved=await call('bookmark') as int? ?? 0;page=saved.clamp(0,count-1).toInt();}await preview();}
  }
  Future<void> preview()async{
    final bytes=await widget.channel.invokeMethod<Uint8List>('pdfReaderPage',{'path':files.first.path,'page':page,'maxSide':1600});
    if(bytes==null)throw StateError('Sayfa açılamadı.');
    final codec=await ui.instantiateImageCodec(bytes);
    try{final frame=await codec.getNextFrame();aspect=frame.image.width/frame.image.height;frame.image.dispose();}finally{codec.dispose();}
    image=bytes;
  }
  Future<void> go(int p)async{await widget.channel.invokeMethod<void>('ttsStopV65');draftNotes[page]=note.text;page=p;image=null;text='';note.text=draftNotes[p]??'';start=null;end=null;await preview();}
  void submit(String action,Map<String,dynamic> args){
    widget.submit(_ProJobV66(action,{'path':files.first.path,...args}));
  }
  Future<bool> confirm(String title,String message)async{
    if(!mounted)return false;
    return await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:_UiText(title),content:_UiText(message),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const _UiText('İptal')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const _UiText('Devam'))]))==true;
  }
  Future<void> run()async{
    if(receipt){
      submit('receipt',{'values':{'seller':receiptSeller.text,'date':receiptDate.text,'total':receiptTotal.text}});
    }else if(form){
      final changed=<String,String>{for(final f in fields)if(values[f['name']]!=(f['value']?.toString()??''))(f['name'] as String):values[f['name']]??''};
      if(changed.isEmpty){status='Formda değişiklik yok.';return;}
      submit('fill',{'values':changed});
    }else if(compress){
      final n=double.tryParse(target.text.replaceAll(',','.'));
      if(n==null||!n.isFinite||n<=0)throw StateError('Geçerli hedef girin.');
      submit('target',{'bytes':(n*(unit=='MB'?1048576:1024)).round()});
    }else if(redact){
      if(masks.isEmpty)throw StateError('Önce gizlenecek alanları seçin.');
      if(await confirm('Kalıcı gizleme','Yeni PDF sadece gizlenmiş sayfa görüntülerini içerir. Metin arama, form ve bağlantılar kaybolur. Orijinal değişmez. Paylaşmadan önce çıktıyı kontrol edin.'))submit('redact',{'masks':masks});
    }else if(compare){
      comparison=Map<String,dynamic>.from(await call('compare',{'other':files[1].path}) as Map);
    }else{submit('images',{});}
  }
  Future<void> receiptHints()async{
    final r=Map<String,dynamic>.from(await call('receiptHints',{'page':page}) as Map);
    receiptSeller.text=r['seller']?.toString()??'';receiptDate.text=r['date']?.toString()??'';receiptTotal.text=r['total']?.toString()??'';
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
  Widget formFields()=>Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
    if(fields.isEmpty)const _UiText('Doldurulabilir PDF form alanı yok. Düz PDF için metin düzenleyiciyi kullan.'),
    for(final f in fields)Padding(padding:const EdgeInsets.only(bottom:10),child:f['kind']=='text'?
      TextFormField(key:ValueKey(files.first.path+f['name'].toString()),initialValue:values[f['name']],enabled:!busy,
        decoration:InputDecoration(labelText:f['name'].toString(),border:const OutlineInputBorder()),onChanged:(v)=>values[f['name'] as String]=v):
      DropdownButtonFormField<String>(value:(f['options'] as List).contains(values[f['name']])?values[f['name']]:null,isExpanded:true,
        decoration:InputDecoration(labelText:f['name'].toString(),border:const OutlineInputBorder()),
        items:(f['options'] as List).cast<String>().toSet().map((v)=>DropdownMenuItem(value:v,child:Text(v,overflow:TextOverflow.ellipsis))).toList(),
        onChanged:busy?null:(v){if(v!=null)setState(()=>values[f['name'] as String]=v);})),
    OutlinedButton.icon(onPressed:busy?null:()=>widget.edit('Metin Düzenle',files.first.path),icon:const Icon(Icons.edit),label:const _UiText('Düz PDF: metin düzenle')),
    OutlinedButton.icon(onPressed:busy?null:()=>widget.edit('PDF İmzala',filledPath??files.first.path),icon:const Icon(Icons.draw),label:const _UiText('Görsel imza ekle')),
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
  @override
  Widget build(BuildContext context)=>PopScope(canPop:!busy,child:Scaffold(appBar:AppBar(title:Text(AppStrings(widget.lang).tool(widget.mode,widget.mode))),body:ListView(padding:const EdgeInsets.all(16),children:[
    if(busy)const LinearProgressIndicator(),
    SceneV597(asset:toolVisualV597(widget.mode),height:120),
    for(final f in files)Card(child:ListTile(leading:const Icon(Icons.picture_as_pdf),title:Text(f.name),subtitle:_UiText(File(f.path).existsSync()?'Boyut: '+(File(f.path).lengthSync()/1024).toStringAsFixed(1)+' KB':'PDF'))),
    if(!compare||files.length<2)FilledButton.icon(onPressed:busy?null:()=>work(select),icon:const Icon(Icons.folder_open),label:_UiText(compare?'PDF ekle':'PDF seç')),
    if(compare&&files.isNotEmpty)TextButton(onPressed:busy?null:()=>setState((){files=[];comparison=null;}),child:const _UiText('Seçimi temizle')),
    if(files.isEmpty)Card(elevation:0,child:Padding(padding:const EdgeInsets.all(24),child:Column(children:[Icon(Icons.picture_as_pdf_outlined,size:46,color:Theme.of(context).colorScheme.primary),const SizedBox(height:12),const _UiText('Başlamak için PDF seç.',textAlign:TextAlign.center)]))),
    if(files.isNotEmpty)...[
      if(form)formFields(),
      if(compress)Row(children:[Expanded(child:TextField(controller:target,enabled:!busy,keyboardType:const TextInputType.numberWithOptions(decimal:true),decoration:const InputDecoration(label:_UiText('Hedef boyut')))),const SizedBox(width:12),DropdownButton<String>(value:unit,items:const [DropdownMenuItem(value:'KB',child:_UiText('KB')),DropdownMenuItem(value:'MB',child:_UiText('MB'))],onChanged:busy?null:(v){if(v!=null)setState(()=>unit=v);})]),
      if(!form&&!compress&&!reader&&!redact&&!compare&&!receipt)const _UiText('Gömülü JPEG akışı uygunsa doğrudan çıkarılır; diğer desteklenen resimler PNG olarak kaydedilir.'),
      if((reader||redact||receipt||form||compress)&&count>0)...[
        if(redact)_UiText('İki karşı köşeye dokun veya alanı sürükleyerek çiz. Alan sayısı: '+masks.length.toString()),
        if(reader||redact)Row(children:[if(reader)TextButton.icon(onPressed:()=>setState(()=>night=!night),icon:const Icon(Icons.dark_mode),label:const _UiText('Gece modu')),if(redact)TextButton.icon(onPressed:()=>setState(()=>maskZoom=!maskZoom),icon:Icon(maskZoom?Icons.edit:Icons.zoom_in),label:_UiText(maskZoom?'Alan seçimine dön':'Yakınlaştır'))]),
        if(reader||redact&&maskZoom)InteractiveViewer(minScale:1,maxScale:4,child:ColorFiltered(colorFilter:night?const ColorFilter.matrix([-1,0,0,0,255,0,-1,0,0,255,0,0,-1,0,255,0,0,0,1,0]):const ColorFilter.mode(Colors.transparent,BlendMode.dst),child:pageView()))else pageView(),
        Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
          IconButton(onPressed:busy||page==0?null:()=>work(()=>go(page-1)),icon:const Icon(Icons.chevron_left)),
          Text((page+1).toString()+' / '+count.toString()),
          IconButton(onPressed:busy||page+1>=count?null:()=>work(()=>go(page+1)),icon:const Icon(Icons.chevron_right))]),
        if(redact)OutlinedButton(onPressed:busy||(masks.isEmpty&&start==null)?null:()=>setState((){if(start!=null){start=null;end=null;}else{masks.removeLast();}}),child:const _UiText('Son alanı geri al')),
        if(receipt)...[
          OutlinedButton.icon(onPressed:busy?null:()=>work(receiptHints),icon:const Icon(Icons.document_scanner),label:const _UiText('Bu sayfadan OCR önerisi al')),
          TextField(controller:receiptSeller,decoration:const InputDecoration(label:_UiText('Satıcı'))),
          TextField(controller:receiptDate,decoration:const InputDecoration(label:_UiText('Tarih'))),
          TextField(controller:receiptTotal,decoration:const InputDecoration(label:_UiText('Toplam ve para birimi'))),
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
      if(!reader)FilledButton.icon(onPressed:busy||(form&&fields.isEmpty)||(compare&&files.length!=2)?null:()=>work(run),icon:const Icon(Icons.check),label:_UiText(compare?'Karşılaştır':'İşlemi başlat')),
      if(comparison!=null)...[comparisonView(),FilledButton.icon(onPressed:busy?null:()=>submit('compareReport',{'other':files[1].path}),icon:const Icon(Icons.description),label:const _UiText('Karşılaştırma raporunu kaydet'))],
    ],
    if(status.isNotEmpty)Padding(padding:const EdgeInsets.symmetric(vertical:12),child:SelectableText(_ui(status))),
  ])));
}
