part of 'main.dart';

class _ProJobV66 {
  final String action;
  final Map<String,dynamic> args;
  const _ProJobV66(this.action,this.args);
}

class _PremiumCrownV66 extends StatelessWidget{
  final double size;
  const _PremiumCrownV66({this.size=25});
  @override Widget build(BuildContext context)=>_GoldCrownV662(size:size);
}

class _ProImageSelectV66 extends StatefulWidget{
  final List<String> paths;
  const _ProImageSelectV66({required this.paths});
  @override State<_ProImageSelectV66> createState()=>_ProImageSelectV66State();
}
class _ProImageSelectV66State extends State<_ProImageSelectV66>{
  late final chosen=widget.paths.toSet();
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const _UiText('Gömülü görseller')),body:SafeArea(child:Column(children:[
    ListTile(title:_UiText('Gömülü görseller • '+widget.paths.length.toString()),trailing:TextButton(onPressed:()=>setState((){if(chosen.length==widget.paths.length){chosen.clear();}else{chosen.addAll(widget.paths);}}),child:const _UiText('Tümünü seç / kaldır'))),
    Expanded(child:GridView.builder(padding:const EdgeInsets.all(14),gridDelegate:const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:3,crossAxisSpacing:8,mainAxisSpacing:8),itemCount:widget.paths.length,itemBuilder:(_,i){
      final path=widget.paths[i];return InkWell(onTap:()=>setState((){if(!chosen.remove(path))chosen.add(path);}),child:Stack(fit:StackFit.expand,children:[
        Card(clipBehavior:Clip.antiAlias,child:Image.file(File(path),fit:BoxFit.contain,cacheWidth:300,errorBuilder:(_,__,___)=>const Icon(Icons.broken_image))),
        Positioned(right:0,top:0,child:Checkbox(value:chosen.contains(path),onChanged:(v)=>setState((){if(v==true){chosen.add(path);}else{chosen.remove(path);}})))
      ]));
    })),
    Padding(padding:const EdgeInsets.all(16),child:FilledButton.icon(onPressed:chosen.isEmpty?null:()=>Navigator.pop(context,widget.paths.where(chosen.contains).toList()),icon:const Icon(Icons.download),label:_UiText(chosen.length.toString()+' görseli kaydet'))),
  ])));
}

class _ConversionsPageV66 extends StatefulWidget{
  final Future<List<_ToolInput>> Function(String,bool) pick;
  final List<_ToolInput> initial;
  const _ConversionsPageV66({required this.pick,this.initial=const []});
  @override State<_ConversionsPageV66> createState()=>_ConversionsPageV66State();
}
class _ConversionsPageV66State extends State<_ConversionsPageV66>{
  String kind='image',paper='auto',inputFormat='jpg';bool busy=false,reverse=false;String? error;
  int maxSide=2200,quality=90;
  final files=<_ToolInput>[];
  @override void initState(){
    super.initState();files.addAll(widget.initial);
    if(files.isEmpty)return;
    final n=files.first.name.toLowerCase();
    if(n.endsWith('.pdf')){reverse=true;kind='out_jpg';}
    else {
      final ext=n.split('.').last;
      inputFormat=const {'heif':'heic','htm':'html','markdown':'md','tif':'tiff'}[ext]??ext;
      if(!options.containsKey(inputFormat))inputFormat='jpg';
      kind=inputKinds[inputFormat]!;
    }
    final before=files.length;
    files.removeWhere((f)=>!allowed.contains(f.name.toLowerCase().split('.').last));
    if(files.length!=before)error=_ui('Seçilen dosya dönüşüm biçimiyle uyumlu değil.');
  }
  static const inputKinds=<String,String>{
    'jpg':'image','jpeg':'image','png':'image','webp':'image','bmp':'image','gif':'image','heic':'image','tiff':'image',
    'svg':'svg','txt':'text','md':'text','csv':'csv','html':'html','rtf':'rtf','epub':'epub',
  };
  static const options=<String,String>{
    'jpg':'JPG → PDF','jpeg':'JPEG → PDF','png':'PNG → PDF','webp':'WEBP → PDF','bmp':'BMP → PDF',
    'gif':'GIF → PDF','heic':'HEIC → PDF','tiff':'TIFF → PDF','svg':'SVG → PDF','txt':'TXT → PDF','md':'Markdown → PDF',
    'csv':'CSV → PDF','html':'HTML → PDF (metin)','rtf':'RTF → PDF (metin)','epub':'EPUB → PDF (metin)',
  };
  List<String> get allowed=>reverse?['pdf']:const {'heic':['heic','heif'],'html':['html','htm'],'md':['md','markdown'],'tiff':['tif','tiff']}[inputFormat]??[inputFormat];
  String get selection=>reverse?kind:inputFormat;
  static const reverseOptions=<String,String>{
    'out_jpg':'PDF → JPG',
    'out_jpeg':'PDF → JPEG',
    'out_png':'PDF → PNG',
    'out_webp':'PDF → WEBP',
    'out_bmp':'PDF → BMP',
    'out_gif':'PDF → GIF (tek kare)',
    'out_heic':'PDF → HEIC',
    'out_tiff':'PDF → TIFF',
    'out_svg':'PDF → SVG (sayfa görseli)',
    'out_txt':'PDF → TXT',
    'out_csv':'PDF → CSV (sayfa / satır / metin)',
    'out_md':'PDF → Markdown',
    'out_html':'PDF → HTML',
    'out_rtf':'PDF → RTF',
    'out_epub':'PDF → EPUB',
  };
  bool get raster=>['out_jpg','out_jpeg','out_png','out_webp','out_bmp','out_gif','out_heic','out_svg','out_tiff'].contains(kind);
  bool get lossy=>['out_jpg','out_jpeg','out_webp','out_heic'].contains(kind);
  String get mime=>reverse?'application/pdf':kind=='image'?'image/*':'*/*';
  void direction(bool value){
    if(busy||reverse==value)return;
    setState((){reverse=value;kind=value?'out_jpg':'image';inputFormat='jpg';files.clear();error=null;});
  }
  Future<void> pick()async{
    if(busy)return;setState((){busy=true;error=null;});
    try{
      final added=await widget.pick(mime,true);
      if(!mounted)return;
      setState((){for(final f in added){
        final extension=f.name.toLowerCase().split('.').last;

        if(!allowed.contains(extension)){error=_ui('Seçilen dosya dönüşüm biçimiyle uyumlu değil.');continue;}
        if(!files.any((x)=>x.path==f.path))files.add(f);
      }});
    }catch(e){if(mounted)setState(()=>error=_errorV664(e));}
    finally{if(mounted)setState(()=>busy=false);}
  }
  @override Widget build(BuildContext context){
    final formats=reverse?reverseOptions:options;
    return Scaffold(appBar:AppBar(title:const ToolTitleV676(tool:'Diğer Çeviriler',label:'Dosya Dönüştürücü')),body:SafeArea(top:false,child:Column(children:[

      Padding(padding:const EdgeInsets.symmetric(horizontal:12),child:Row(children:[
        Expanded(child:ChoiceChip(label:const Center(child:_UiText('PDF’ye dönüştür')),selected:!reverse,onSelected:busy?null:(_)=>direction(false))),
        const SizedBox(width:8),
        Expanded(child:ChoiceChip(label:const Center(child:_UiText('PDF’den dönüştür')),selected:reverse,onSelected:busy?null:(_)=>direction(true))),
      ])),
      if(files.isNotEmpty&&MediaQuery.viewInsetsOf(context).bottom==0)Expanded(flex:4,child:
        reverse||kind=='image'?_WorkspacePreviewV48(key:ValueKey(files.first.path),channel:const MethodChannel('tospik/saf_picker'),path:files.first.path,pdf:reverse,image:kind=='image',expand:true):
        Center(child:Column(mainAxisSize:MainAxisSize.min,children:[_FormatPairV666(format:inputFormat.toUpperCase(),reverse:reverse),Text(files.first.name,maxLines:1,overflow:TextOverflow.ellipsis)]))),
      if(files.isEmpty&&MediaQuery.viewInsetsOf(context).bottom==0)Expanded(flex:3,child:const ToolEmptySceneV677(tool:'Diğer Çeviriler')),
      Expanded(flex:5,child:_WorkbenchDeckV668(busy:busy,panels:[
        _WorkbenchPanelV668('Dönüşüm biçimi',Icons.swap_horiz,_controlGroupV668([
          _horizontalV668([for(final e in formats.entries)ChoiceChip(
            label:Row(mainAxisSize:MainAxisSize.min,children:[_FormatPairV666(format:e.key.replaceFirst('out_','').toUpperCase(),reverse:reverse),const SizedBox(width:5),_UiText(e.value)]),selected:e.key==selection,onSelected:busy?null:(_){
              if(e.key==selection)return;
              setState((){if(reverse){kind=e.key;}else{inputFormat=e.key;kind=inputKinds[e.key]!;files.clear();}error=null;});
            })]),
          _UiText(formats[selection]??selection),
          FilledButton.tonalIcon(onPressed:busy?null:pick,icon:const Icon(Icons.add),label:const _UiText('Dosya ekle')),
        ])),
        _WorkbenchPanelV668('Dosyalar',Icons.folder_open,_controlGroupV668([
      FilledButton.icon(onPressed:busy?null:pick,icon:const Icon(Icons.add_photo_alternate),label:const _UiText('Dosya ekle')),

      if(busy)const LinearProgressIndicator(),
      if(error!=null)Text(error!,style:TextStyle(color:Theme.of(context).colorScheme.error)),
      ReorderableListView.builder(shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),itemCount:files.length,onReorder:(a,b)=>setState((){if(b>a)b--;files.insert(b,files.removeAt(a));}),itemBuilder:(_,i){
        final f=files[i];return Card(key:ValueKey(f.path),child:ListTile(leading:kind=='image'?Image.file(File(f.path),width:42,height:48,fit:BoxFit.contain,cacheWidth:100,errorBuilder:(_,__,___)=>const Icon(Icons.image)):const Icon(Icons.description),title:Text(f.name,maxLines:2,overflow:TextOverflow.ellipsis),trailing:IconButton(icon:const Icon(Icons.close),onPressed:busy?null:()=>setState(()=>files.removeAt(i)))));
      }),

        ])),
        _WorkbenchPanelV668('İşlem ayarları',Icons.tune,_controlGroupV668([
      if(kind=='image'||kind=='svg')...[
        const SizedBox(height:12),
        DropdownButtonFormField<String>(value:paper,decoration:const InputDecoration(label:_UiText('Sayfa boyutu')),items:const [DropdownMenuItem(value:'auto',child:_UiText('Görsel oranı')),DropdownMenuItem(value:'a4',child:_UiText('A4'))],onChanged:busy?null:(v){if(v!=null)setState(()=>paper=v);}),
      ],
      if(['html','rtf','epub','text','csv'].contains(kind))const Padding(padding:EdgeInsets.symmetric(vertical:10),child:_UiText('Yerel, metin odaklı dönüşüm; karmaşık biçimlendirme ve gömülü görseller aktarılmaz.')),
      if(kind=='image')const Padding(padding:EdgeInsets.symmetric(vertical:10),child:_UiText('HEIC cihaz desteğine bağlıdır. Animasyonlu GIF ilk kare olarak alınır.')),
      if(reverse&&raster)...[
        if(kind=='out_tiff')Padding(padding:const EdgeInsets.symmetric(vertical:10),child:Text(_v670('Her PDF, kayıpsız ve çok sayfalı tek TIFF olarak kaydedilir. En fazla 300 sayfa.','Each PDF becomes one lossless multipage TIFF. Up to 300 pages.','Jede PDF wird als verlustfreie mehrseitige TIFF-Datei gespeichert. Bis zu 300 Seiten.')))
        else const Padding(padding:EdgeInsets.symmetric(vertical:10),child:_UiText('Her PDF sayfası ayrı görsel olarak arşivlenir. En fazla 300 sayfa.')),
        DropdownButtonFormField<int>(value:maxSide,decoration:const InputDecoration(label:_UiText('Görsel çözünürlüğü (uzun kenar)')),items:const [
          DropdownMenuItem(value:1000,child:_UiText('1000 px • küçük')),
          DropdownMenuItem(value:1600,child:_UiText('1600 px • standart')),
          DropdownMenuItem(value:2200,child:_UiText('2200 px • yüksek')),
          DropdownMenuItem(value:2400,child:_UiText('2400 px • en yüksek')),
        ],onChanged:busy?null:(v){if(v!=null)setState(()=>maxSide=v);}),
        if(lossy)...[
          _UiText('Görsel kalitesi: %$quality'),
          Slider(value:quality.toDouble(),min:50,max:100,divisions:10,label:'%$quality',onChanged:busy?null:(v)=>setState(()=>quality=v.round())),
        ],
        if(kind=='out_heic')const _UiText('Android 9+ ve HEIC kodlama desteği gerekir. Destek yoksa açık hata gösterilir.'),
        if(kind=='out_gif')const _UiText('Her sayfa 256 renkli, tek kare GIF olarak kaydedilir.'),
        if(kind=='out_svg')const _UiText('SVG içine sayfanın görseli yerleştirilir; düzenlenebilir vektör elde edilmez.'),
      ]else if(reverse)const Padding(padding:EdgeInsets.symmetric(vertical:10),child:_UiText('PDF’nin metin katmanı aktarılır. Düzen ve görseller korunmaz; taranmış PDF için önce OCR gerekir. CSV, sayfa/satır/metin sütunları içerir.')),

        ])),
      ])),
      if(error!=null)Padding(padding:const EdgeInsets.symmetric(horizontal:12),child:Text(error!,maxLines:2,overflow:TextOverflow.ellipsis,style:TextStyle(color:Theme.of(context).colorScheme.error))),
      Padding(padding:const EdgeInsets.fromLTRB(12,6,12,10),child:SizedBox(width:double.infinity,child:FilledButton.icon(onPressed:busy||files.isEmpty?null:()=>Navigator.pop(context,_ProJobV66('convert',{'kind':kind,'paper':paper,'maxSide':maxSide,'quality':quality,'paths':files.map((f)=>f.path).toList()})),icon:const Icon(Icons.swap_horiz),label:const _UiText('Dönüştür')))),
    ])));
  }
}

class _FormatPairV666 extends StatelessWidget {
  final String format; final bool reverse;
  const _FormatPairV666({required this.format,required this.reverse});
  Widget page(String label,Color shade)=>Container(width:29,height:38,alignment:Alignment.center,
    decoration:BoxDecoration(borderRadius:BorderRadius.circular(5),gradient:LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:[Color.lerp(shade,Colors.white,.6)!,shade]),boxShadow:const [BoxShadow(color:Colors.black26,offset:Offset(1,3),blurRadius:3)]),
    child:Text(label,style:const TextStyle(color:Colors.white,fontSize:8,fontWeight:FontWeight.w900)));
  @override Widget build(BuildContext context)=>SizedBox(width:76,height:44,child:Row(mainAxisAlignment:MainAxisAlignment.center,children:[
    page(reverse?'PDF':format,reverse?const Color(0xffbd3d45):const Color(0xff247b88)),
    const Icon(Icons.arrow_forward_rounded,size:15,color:Color(0xffaa8132)),
    page(reverse?format:'PDF',reverse?const Color(0xff247b88):const Color(0xffbd3d45)),
  ]));
}
