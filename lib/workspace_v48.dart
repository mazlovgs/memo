part of 'main.dart';

const fontFamiliesV669=<String>['BarlowCondensed','BodoniModa','Carlito','CormorantGaramond','DMSans','Fraunces','IBMPlexSans','Inter','Jost','LiberationSerif','Lora','Merriweather','Montserrat','Nunito','OpenSans','PlayfairDisplay','Poppins','Raleway','Roboto','WorkSans'];
String _canvasFontV669(dynamic value)=>fontFamiliesV669.contains(value)?value as String:value=='NotoSerif'?'LiberationSerif':'Roboto';


Future<Size> _v48ImageSize(Uint8List bytes) async {
  // Native page previews are PNGs: read IHDR dimensions without decompressing again.
  if(bytes.length>=24&&bytes[0]==137&&bytes[1]==80&&bytes[2]==78&&bytes[3]==71&&
     bytes[12]==73&&bytes[13]==72&&bytes[14]==68&&bytes[15]==82){
    final data=ByteData.sublistView(bytes);
    final w=data.getUint32(16),h=data.getUint32(20);
    if(w>0&&h>0)return Size(w.toDouble(),h.toDouble());
  }
  final codec=await ui.instantiateImageCodec(bytes,targetWidth:256);
  try {
    final frame=await codec.getNextFrame();
    final size=Size(frame.image.width.toDouble(),frame.image.height.toDouble());
    frame.image.dispose();
    return size;
  } finally {codec.dispose();}
}

/// Full-page editor: the source remains unchanged until native PDF export succeeds.
class PdfCanvasV48 extends StatefulWidget {
  final MethodChannel channel;
  final String path,name,operation;
  final Map<String,dynamic> values;
  final Future<String?> Function() pickImage;
  final Future<void> Function() save;
  final Future<void> Function() changeFile;
  final Future<void> Function()? certificateSignV682;
  final ValueChanged<bool> onBusy;
  final bool busy;
  final bool objectModeV599,textOnlyV668,selectTextV671;
  final bool allowChangeFileV665;
  final String error;
  const PdfCanvasV48({super.key,required this.channel,required this.path,required this.name,
    required this.operation,required this.values,required this.pickImage,required this.save,
    required this.changeFile,required this.onBusy,required this.busy,required this.error,this.objectModeV599=false,this.textOnlyV668=false,this.selectTextV671=false,this.allowChangeFileV665=true,this.certificateSignV682});
  @override
  State<PdfCanvasV48> createState()=>_PdfCanvasV48State();
}

class _PdfCanvasV48State extends State<PdfCanvasV48> {
  int _count=0,_page=0,_sequence=0;
  bool _loading=true,_working=false;
  String? _error;
  Uint8List? _bytes;
  Uint8List? _nativePreviewV598;
  String? _previewRequestV598, _previewKeyV598;
  void _scheduleNativePreviewV598(String key,List<Map<String,dynamic>> edits){
    if(_previewRequestV598==key)return;
    _previewRequestV598=key;
    if(edits.isEmpty)return;
    final page=_page, path=widget.path;
    final snapshot=edits.map((e)=>Map<String,dynamic>.of(e)).toList();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if(!mounted||_previewRequestV598!=key)return;
      try{
        final bytes=await widget.channel.invokeMethod<Uint8List>('editPdfV44Preview',{
          ...widget.values,'canvas':snapshot,'operation':widget.operation,'path':path,
          'name':widget.name,'previewPage':page});
        if(mounted&&_previewRequestV598==key&&widget.path==path&&_page==page&&bytes!=null&&bytes.isNotEmpty){
          setState((){_nativePreviewV598=bytes;_previewKeyV598=key;});
        }
      }catch(_){/* Output preview remains available; keep source page if not rendered. */}
    });
  }
  Size? _size,_pagePointsV667;
  Map<String,dynamic>? _selected;
  Map<String,dynamic>? _styleBrushV684;
  static const _styleKeysV684=['fontFamilyV666','boldV666','italicV666','underlineV666','strikeV667','alignV667','color','scale'];
  void _copyStyleV684(Map<String,dynamic> e){
    final isAdded=e['kind']=='text';
    final style=<String,dynamic>{for(final key in _styleKeysV684)if(e.containsKey(key))key:e[key]};
    if(!isAdded){
      final ratio=(_pagePointsV667?.height??_size?.height??1)/(_pagePointsV667?.width??_size?.width??1);
      style['scale']=_n(e,'scale',_n(e,'height',.03)*ratio*_n(e,'fontFactor',.78)).clamp(.001,1.0).toDouble();
      if(e['inkColor'] is int && !style.containsKey('color'))style['color']=e['inkColor'];
    }
    setState(()=>_styleBrushV684=style);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(_v670('Biçim kopyalandı. Hedef metni seç.','Style copied. Select target text.','Stil kopiert. Zieltext wählen.'))));
  }
  void _applyStyleV684(Map<String,dynamic> e){
    if(_styleBrushV684==null||!['text','ocrReplace'].contains(e['kind']))return;
    final style=Map<String,dynamic>.of(_styleBrushV684!);
    if(e['kind']=='ocrReplace'){
      final ratio=(_pagePointsV667?.height??_size?.height??1)/(_pagePointsV667?.width??_size?.width??1);
      if(style['scale'] is num)style['fontFactor']=(_n(style,'scale',.035)/(_n(e,'height',.03)*ratio)).clamp(.50,1.05).toDouble();
    }
    _checkpoint();setState((){for(final key in _styleKeysV684)e.remove(key);e.addAll(style);});
  }

  final List<List<Map<String,dynamic>>> _undo=[],_redo=[];
  final TransformationController _zoom=TransformationController();
  bool _zoomMode=false,_rotateMode=false,_ocrMode=false;
  List<Map<String,dynamic>> _ocrRegions=[];
  Map<String,dynamic>? _activeRegionV671;
  Offset? _tapPosition;
  String? _drawMode;
  int _drawColor=0x1565c0;
  double _drawStroke=.003;
  List<Offset> _draft=[];
  bool _wordMode=false;
  static const _marks={'ink','highlight','box'};
  void _startDraw(String mode){
    setState((){_erasePointerV58=null;_eraserCursorV58=null;_drawMode=mode;_drawColor=mode=='highlight'?0xffdf35:0x1565c0;_draft=[];_selected=null;_ocrMode=false;
      _zoomMode=false;_zoom.value=Matrix4.identity();});
  }
  Offset _markPoint(Offset p,double w,double h)=>Offset(
    (p.dx/w).clamp(0.0,1.0).toDouble(),(p.dy/h).clamp(0.0,1.0).toDouble());
  Map<String,dynamic> _mark(String mode,List<Offset> points){
    // Shapes are native-compatible vector paths; export uses existing PDF ink renderer.
    final shape=mode=='ellipse'||mode=='line';
    final path=shape&&points.length>=2?outlineV56(mode,points.first,points.last):points;
    return {'kind':shape?'ink':mode,'page':_page,
      'points':path.map((p)=>[p.dx,p.dy]).toList(growable:false),'color':_drawColor,'stroke':_drawStroke};
  }
  bool _eraseCheckpointV56=false;
  Offset? _eraseLastV56;
  int? _erasePointerV58;
  Offset? _eraserCursorV58;
  double _eraserRadiusV56=12;
  void _eraseV55(List<Offset> path,double w,double h){
    if(path.isEmpty)return;
    final a=Offset(path.first.dx*w,path.first.dy*h),b=Offset(path.last.dx*w,path.last.dy*h);
    List<List<double>> normalized(List<Offset> points)=>points.map((p)=>[(p.dx/w).clamp(0.0,1.0).toDouble(),(p.dy/h).clamp(0.0,1.0).toDouble()]).toList();
    final rebuilt=<Map<String,dynamic>>[];
    bool changed=false;
    for(final mark in _entries){
      if(!_marks.contains(mark['kind'])||mark['page']!=_page){rebuilt.add(mark);continue;}
      final points=(mark['points'] as List).map((p)=>Offset((p[0] as num).toDouble()*w,(p[1] as num).toDouble()*h)).toList();
      if(points.length<2){rebuilt.add(mark);continue;}
      if(mark['kind']=='highlight'){
        final original=Rect.fromPoints(points.first,points.last);
        var parts=[original];
        final count=math.max(1,((b-a).distance/_eraserRadiusV56).ceil());
        for(var i=0;i<=count;i++){
          final cut=Rect.fromCircle(center:Offset.lerp(a,b,i/count)!,radius:_eraserRadiusV56);
          parts=parts.expand((r)=>eraseRectV56(r,cut)).toList();
        }
        if(parts.length==1&&parts.first==original){rebuilt.add(mark);continue;}
        changed=true;
        for(final r in parts){rebuilt.add({...mark,'points':normalized([r.topLeft,r.bottomRight])});}
      }else{
        final original=mark['kind']=='box'?outlineV56('box',points.first,points.last):points;
        final radius=_eraserRadiusV56+((mark['stroke'] as num?)?.toDouble()??.003)*w/2;
        final fragments=erasePolylineV56(original,a,b,radius);
        if(fragments.length==1&&identical(fragments.first,original)){rebuilt.add(mark);continue;}
        changed=true;
        for(final fragment in fragments){
          // Native format permits 2..512 points per path. Preserve shared endpoint.
          for(var start=0;start<fragment.length-1;start+=511){
            rebuilt.add({...mark,'kind':'ink','points':normalized(fragment.sublist(start,math.min(start+512,fragment.length)))});
          }
        }
      }
    }
    if(!changed||rebuilt.length>200)return;
    if(!_eraseCheckpointV56){_checkpoint();_eraseCheckpointV56=true;}
    setState((){_entries..clear()..addAll(rebuilt);_selected=null;});
  }
  Future<void> _clearV55({required bool all}) async {
    if(_blocked)return;
    final matches=_entries.where((e)=>all||e['page']==_page&&_marks.contains(e['kind'])).toList();
    if(matches.isEmpty)return;
    final yes=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:_UiText(all?'Tüm değişiklikleri sıfırla':'Sayfadaki çizimleri temizle'),
      content:const _UiText('Orijinal PDF değişmez. Bu işlemi geri alabilirsin.'),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const _UiText('İptal')),
        FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const _UiText('Temizle'))]));
    if(!mounted||yes!=true)return;
    _checkpoint();setState((){_entries.removeWhere((e)=>matches.contains(e));_selected=null;_draft=[];_ocrMode=false;_error=null;});
  }
  void _finishMark(){
    final mode=_drawMode;
    if(mode==null||_draft.length<2){setState(()=>_draft=[]);return;}
    final item=_mark(mode,_draft);
    if(_entries.length>=200){setState((){_draft=[];_error=_ui('En fazla 200 düzenleme eklenebilir.');});return;}
    _checkpoint();
    setState((){_entries.add(item);_draft=[];_error=null;});
  }

  // Capture the original pointer and normalized position before drag slop.
  // A single movement crossing the gesture threshold must not be discarded.
  Offset? _dragPointer,_dragAnchor;
  Map<String,dynamic>? _dragEntry;

  void _clearDrag(Map<String,dynamic> entry){
    if(identical(_dragEntry,entry)){
      _dragPointer=null;_dragAnchor=null;_dragEntry=null;
    }
  }

  void _moveDrag(Map<String,dynamic> entry,Offset pointer,double w,double h,double limitX,double limitY){
    if(!identical(_dragEntry,entry)||_dragPointer==null||_dragAnchor==null)return;
    final delta=(pointer-_dragPointer!)/_zoom.value.getMaxScaleOnAxis();
    entry['x']=(_dragAnchor!.dx+delta.dx/w).clamp(0.0,limitX).toDouble();
    entry['y']=(_dragAnchor!.dy+delta.dy/h).clamp(0.0,limitY).toDouble();
  }
  @override
  void dispose(){_zoom.dispose();super.dispose();}
  List<Map<String,dynamic>> get _entries =>
    (widget.values['canvas'] ??= <Map<String,dynamic>>[]) as List<Map<String,dynamic>>;
  bool get _blocked=>widget.busy||_working||_loading;
  bool get _signOnly=>widget.operation=='sign';

  @override
  void initState(){super.initState();_open();}
  Future<void> _open() async {
    try {
      final count=await widget.channel.invokeMethod<int>('pdfReaderInfo',{'path':widget.path});
      if(!mounted)return;
      if(count==null||count<1)throw StateError(_ui('PDF sayfaları okunamadı.'));
      _count=count;await _load(0);
    } catch(e){if(mounted)setState((){_error=e.toString();_loading=false;});}
  }
  Future<void> _load(int page) async {
    final seq=++_sequence;
    setState((){_page=page;_loading=true;_bytes=null;_size=null;_pagePointsV667=null;_selected=null;_error=null;_ocrMode=false;_ocrRegions=[];_activeRegionV671=null;_draft=[];_drawMode=null;_zoom.value=Matrix4.identity();});
    try {
      final bytes=await widget.channel.invokeMethod<Uint8List>('pdfReaderPage',
        {'path':widget.path,'page':page,'maxSide':1600});
      if(bytes==null||bytes.isEmpty)throw StateError(_ui('PDF sayfaları okunamadı.'));
      final size=await _v48ImageSize(bytes);
      Size? points;
      try{
        final v=await widget.channel.invokeListMethod<num>('pdfReaderSizeV50',{'path':widget.path,'page':page});
        if(v!=null&&v.length==2&&v[0]>0&&v[1]>0)points=Size(v[0].toDouble(),v[1].toDouble());
      }catch(_){}
      if(mounted&&seq==_sequence){
        setState((){_bytes=bytes;_size=size;_pagePointsV667=points;_loading=false;});
        if(widget.objectModeV599)await _recognize();
      }
    }catch(e){if(mounted&&seq==_sequence)setState((){_error=e.toString();_loading=false;});}
  }
  List<Map<String,dynamic>> _snapshot()=>_entries.map((e)=>Map<String,dynamic>.of(e)).toList();
  void _checkpoint(){
    _redo.clear();_undo.add(_snapshot());
    if(_undo.length>25)_undo.removeAt(0);
  }
  void _restore(){
    if(_undo.isEmpty)return;
    setState((){_redo.add(_snapshot());_entries..clear()..addAll(_undo.removeLast());_selected=null;});
  }
  void _restoreRedo(){
    if(_redo.isEmpty)return;
    setState((){_undo.add(_snapshot());_entries..clear()..addAll(_redo.removeLast());_selected=null;});
  }
  double _n(Map<String,dynamic> entry,String k,double d)=>(entry[k] as num?)?.toDouble()??d;
  void _add(Map<String,dynamic> item){
    if(_entries.length>=200){setState(()=>_error=_ui('En fazla 200 düzenleme eklenebilir.'));return;}
    _checkpoint();
    setState((){
      _entries.add(item);
      _selected=item;_error=null;_rotateMode=false;_ocrMode=false;_drawMode=null;_draft=[];
    });
  }
  TextStyle _textStyleV666(Map<String,dynamic> e,double size)=>TextStyle(fontSize:size,height:1.25,
    fontWeight:e['boldV666']==true?FontWeight.bold:FontWeight.normal,
    fontStyle:e['italicV666']==true?FontStyle.italic:FontStyle.normal,
    decoration:TextDecoration.combine([
      if(e['underlineV666']==true)TextDecoration.underline,
      if(e['strikeV667']==true)TextDecoration.lineThrough,
    ]),
    fontFamily:_canvasFontV669(e['fontFamilyV666']),
    color:Color(0xff000000|(e['color'] as int? ?? 0x111111)));
  TextAlign _alignV667(Map<String,dynamic> e)=>switch(e['alignV667']){
    'center'=>TextAlign.center,'right'=>TextAlign.right,'justify'=>TextAlign.justify,_=>TextAlign.left};
  Future<int?> _chooseTextColorV667(int initial) async {
    String value=initial.toRadixString(16).padLeft(6,'0').toUpperCase();
    return showDialog<int>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,update){
      final valid=RegExp(r'^#?[0-9A-Fa-f]{6}$').hasMatch(value.trim());
      return AlertDialog(title:const _UiText('Özel renk'),
        content:TextFormField(initialValue:value,decoration:InputDecoration(labelText:_ui('Renk kodu (HEX)'),prefixText:'#',
          errorText:valid?null:_ui('Geçerli 6 haneli renk kodu girin.')),onChanged:(v)=>update(()=>value=v)),
        actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const _UiText('İptal')),
          FilledButton(onPressed:valid?()=>Navigator.pop(ctx,int.parse(value.trim().replaceFirst('#',''),radix:16)):null,child:const _UiText('Uygula'))]);
    }));
  }
  Future<void> _text({Map<String,dynamic>? existing,Offset? at,bool note=false}) async {
    final draft=<String,dynamic>{'kind':'text','page':_page,'text':'','x':at?.dx??0.1,'y':at?.dy??0.15,'scale':0.035,'color':note?0x12695e:0x111111,'angle':0.0,'wrapV667':.85,'alignV667':'left',...?existing};
    final accepted=await showDialog<bool>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,update)=>AlertDialog(
      scrollable:true,title:_UiText(existing==null?(note?'Not ekle':'Metin ekle'):'Metni düzenle'),
      content:SizedBox(width:360,child:_ControlGroupsV668(groups:[
        _WorkbenchPanelV668('Metin',Icons.text_fields,_controlGroupV668([
        Container(width:double.infinity,padding:const EdgeInsets.all(8),color:Colors.white,child:Text((draft['text'] as String).isEmpty?'Aa':draft['text'] as String,maxLines:2,overflow:TextOverflow.ellipsis,textAlign:_alignV667(draft),style:_textStyleV666(draft,(_n(draft,'scale',.035)*500).clamp(10.0,48.0).toDouble()))),
        const SizedBox(height:12),
        TextFormField(initialValue:draft['text'] as String,minLines:2,maxLines:3,maxLength:1000,decoration:InputDecoration(labelText:_ui('Eklenecek metin'),border:const OutlineInputBorder()),onChanged:(v)=>update(()=>draft['text']=v)),

        ])),
        _WorkbenchPanelV668('Biçim',Icons.format_bold,_controlGroupV668([
        DropdownButtonFormField<String>(value:_canvasFontV669(draft['fontFamilyV666']),isExpanded:true,decoration:InputDecoration(labelText:_ui('Yazı tipi')),items:[for(final f in fontFamiliesV669)DropdownMenuItem(value:f,child:Text(f.replaceAllMapped(RegExp(r'([a-z])([A-Z])'),(m)=>m[1]!+' '+m[2]!),style:TextStyle(fontFamily:f),overflow:TextOverflow.ellipsis))],onChanged:(v)=>update(()=>draft['fontFamilyV666']=v)),
        _horizontalV668([for(final e in const {'boldV666':'Kalın','italicV666':'İtalik','underlineV666':'Altı çizili','strikeV667':'Üstü çizili'}.entries)FilterChip(label:_UiText(e.value),selected:draft[e.key]==true,onSelected:(v)=>update(()=>draft[e.key]=v))]),

        ])),
        _WorkbenchPanelV668('Boyut ve hizalama',Icons.format_align_left,_controlGroupV668([
        Wrap(spacing:4,children:[for(final option in const [('left',Icons.format_align_left,'Sola hizala'),('center',Icons.format_align_center,'Ortala'),('right',Icons.format_align_right,'Sağa hizala'),('justify',Icons.format_align_justify,'İki yana hizala')])
          IconButton.filledTonal(tooltip:_ui(option.$3),isSelected:draft['alignV667']==option.$1,icon:Icon(option.$2),onPressed:()=>update(()=>draft['alignV667']=option.$1))]),
        const _UiText('Metin kutusu genişliği'),Slider(min:.20,max:.95,value:_n(draft,'wrapV667',.85).clamp(.20,.95).toDouble(),onChanged:(v)=>update(()=>draft['wrapV667']=v)),
        if(_pagePointsV667!=null)...[
          Row(children:[const Expanded(child:_UiText('Yazı boyutu')),Text('${(_n(draft,'scale',.035)*_pagePointsV667!.width).clamp(4.0,144.0).round()} pt',style:const TextStyle(fontWeight:FontWeight.w700))]),
          Slider(min:4,max:144,divisions:140,value:(_n(draft,'scale',.035)*_pagePointsV667!.width).clamp(4.0,144.0).toDouble(),onChanged:(v)=>update(()=>draft['scale']=(v/_pagePointsV667!.width).clamp(.001,1.0).toDouble())),
        ]else ...[
          const _UiText('Yazı boyutu'),Slider(min:.012,max:.12,value:_n(draft,'scale',.035).clamp(.012,.12).toDouble(),onChanged:(v)=>update(()=>draft['scale']=v)),
        ],

        ])),
        _WorkbenchPanelV668('Renk',Icons.palette_outlined,_controlGroupV668([
        const _UiText('Renk'),Wrap(spacing:8,runSpacing:8,children:[for(final c in const [0x111111,0x12695e,0x1d4ed8,0xb91c1c,0x8b5e18,0x6d28d9,0xffffff])InkWell(onTap:()=>update(()=>draft['color']=c),child:Container(width:34,height:34,decoration:BoxDecoration(color:Color(0xff000000|c),shape:BoxShape.circle,border:Border.all(color:draft['color']==c?Colors.orange:Colors.grey,width:draft['color']==c?3:1)),child:draft['color']==c?Icon(Icons.check,size:18,color:c==0xffffff?Colors.black:Colors.white):null))]),
        TextButton.icon(icon:const Icon(Icons.colorize),label:const _UiText('Özel renk'),onPressed:()async{
          final c=await _chooseTextColorV667(draft['color'] as int? ?? 0x111111);
          if(c!=null&&ctx.mounted)update(()=>draft['color']=c);
        }),

        ])),
      ])),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const _UiText('İptal')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:_UiText(existing==null?'Ekle':'Uygula'))]))); 
    if(!mounted||accepted!=true||(draft['text'] as String).trim().isEmpty)return;
    draft['text']=(draft['text'] as String).trim();
    if(existing!=null){_checkpoint();setState(()=>existing.addAll(draft));}else{_add(draft);}
  }
  Future<void> _replace() async {
    String before='',after='';
    final pair=await showDialog<List<String>>(context:context,builder:(ctx)=>AlertDialog(
      title:const _UiText('Metni değiştir'),
      content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
        const _UiText('Yalnızca tek, benzersiz ve desteklenen yazı tipiyle yazılmış metin parçaları değiştirilebilir.'),
        const SizedBox(height:12),
        TextFormField(maxLength:300,decoration:InputDecoration(labelText:_ui('Mevcut tam metin (tek parça)'),border:const OutlineInputBorder()),onChanged:(v)=>before=v),
        TextFormField(maxLength:300,decoration:InputDecoration(labelText:_ui('Yeni metin (boşsa sil)'),border:const OutlineInputBorder()),onChanged:(v)=>after=v),
      ])),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const _UiText('İptal')),
        FilledButton(onPressed:()=>Navigator.pop(ctx,[before,after]),child:const _UiText('Ekle'))]));
    if(!mounted||pair==null||pair[0].trim().isEmpty||pair[0]==pair[1])return;
    await _replaceOriginal({'text':pair[0]},pair[1]);
  }
  Future<void> _recognize({bool detail=false,bool? words}) async {
    if(_blocked||_bytes==null)return;
    if(_ocrMode&&!detail&&words==null){setState(()=>_ocrMode=false);return;}
    setState((){_working=true;_error=null;_selected=null;_activeRegionV671=null;_drawMode=null;_draft=[];_wordMode=words??_wordMode;});widget.onBusy(true);
    try{
      List<dynamic>? regions;
      if(!detail&&!_wordMode){
        try{regions=await widget.channel.invokeListMethod<dynamic>('pdfCanvasTextV598',{'path':widget.path,'page':_page});}
        catch(_){regions=null;}
      }
      if(regions==null||regions.isEmpty)regions=await widget.channel.invokeListMethod<dynamic>('pdfCanvasOcrV49',{'path':widget.path,'page':_page,'detail':detail,'words':_wordMode});
      if(!mounted)return;
      final valid=<Map<String,dynamic>>[];
      for(final raw in regions??const <dynamic>[]){
        if(raw is! Map)continue;
        final e=Map<String,dynamic>.from(raw);
        if(e['text'] is! String)continue;
        final x=_n(e,'x',-1),y=_n(e,'y',-1),w=_n(e,'width',0),h=_n(e,'height',0);
        if(x.isFinite&&y.isFinite&&w.isFinite&&h.isFinite&&x>=0&&y>=0&&w>0&&h>0&&x+w<=1.00001&&y+h<=1.00001){
          if(e['native']==true)for(final prior in _entries){
            if(prior['kind']=='replace'&&prior['page']==_page&&prior['find']==e['text']){
              e['moveXV599']=prior['moveXV599']??0.0;e['moveYV599']=prior['moveYV599']??0.0;
              e['x']=(x+_n(e,'moveXV599',0)).clamp(0.0,math.max(0.0,1-w)).toDouble();
              e['y']=(y+_n(e,'moveYV599',0)).clamp(0.0,math.max(0.0,1-h)).toDouble();
            }
          }
          valid.add(e);
        }
      }
      setState((){_activeRegionV671=null;_ocrRegions=valid;_ocrMode=valid.isNotEmpty;_zoomMode=false;
        if(valid.isEmpty)_error=_ui('Bu sayfada OCR metni bulunamadı.');});
    }catch(e){if(mounted)setState(()=>_error=e is PlatformException?e.message??e.code:e.toString());}
    finally{if(mounted){setState(()=>_working=false);widget.onBusy(false);}}
  }
  Future<void> _replaceOriginal(Map<String,dynamic> region,String replacement,{bool fallbackFont=true,bool fitText=true,double textSize=1,int? textColor,double moveX=0,double moveY=0,bool paragraph=false,double paragraphWidth=.65,double paragraphHeight=.16}) async {
    if(_blocked)return;
    final before=region['text'] as String;
    if(!paragraph&&before==replacement&&moveX==0&&moveY==0&&textSize==1&&textColor==null){
      final prior=_entries.where((e)=>e['kind']=='replace'&&e['page']==_page&&e['find']==before).toList();
      if(prior.isNotEmpty){_checkpoint();setState((){_entries.removeWhere((e)=>prior.any((p)=>identical(p,e)));_selected=null;_ocrMode=false;});}
      return;
    }
    final item=<String,dynamic>{'kind':'replace','page':_page,'find':before,'replacement':paragraph?'':replacement,if(paragraph)...{'paragraphV673':replacement,'paragraphWidthV673':paragraphWidth,'paragraphHeightV673':paragraphHeight,'x':region['x'],'y':region['y'],'inkColor':region['inkColor']},'fallbackFontV599':fallbackFont,'fitTextV600':fitText,'textSizeV600':textSize,'textColorV600':textColor,'moveXV599':moveX,'moveYV599':moveY};
    Map<String,dynamic>? prior;
    for(final e in _entries){if(e['kind']=='replace'&&e['page']==_page&&e['find']==before){prior=e;break;}}
    if(prior!=null&&moveX==0&&moveY==0){
      item['moveXV599']=prior['moveXV599']??0.0;item['moveYV599']=prior['moveYV599']??0.0;
    }
    setState((){_working=true;_error=null;});widget.onBusy(true);
    try {
      final result=await widget.channel.invokeMethod<Uint8List>('editPdfV44Preview',{
        ...widget.values,'canvas':[..._entries.where((e)=>!identical(e,prior)),item],'operation':widget.operation,'path':widget.path,
        'name':widget.name,'previewPage':_page});
      if(!mounted)return;
      if(result==null||result.isEmpty)throw StateError(_ui('PDF sayfaları okunamadı.'));
      if(prior!=null){_checkpoint();setState((){prior!.clear();prior!.addAll(item);_ocrMode=false;_selected=null;});}else{_add(item);}
      if(widget.objectModeV599&&_entries.where((e)=>e['page']==_page).every((e)=>e['kind']=='replace'||e['kind']=='moveImageV598')){
        final key=jsonEncode([widget.path,_page,_entries.where((e)=>e['page']==_page&&(e['kind']=='replace'||e['kind']=='moveImageV598')).toList()]);
        setState((){_nativePreviewV598=result;_previewKeyV598=key;_previewRequestV598=key;_selected=null;});
      }
      if(!widget.objectModeV599){final key=jsonEncode([widget.path,_page,_entries.where((e)=>e['page']==_page&&(e['kind']=='replace'||e['kind']=='moveImageV598')).toList()]);setState((){_nativePreviewV598=result;_previewKeyV598=key;_previewRequestV598=key;});}
    }catch(e){if(mounted)setState(()=>_error=e is PlatformException?e.message??e.code:e.toString());}
    finally{if(mounted){setState(()=>_working=false);widget.onBusy(false);}}
    if(mounted&&widget.objectModeV599&&!_ocrMode)await _recognize();
  }

  Future<void> _editOcr(Map<String,dynamic> region,{Map<String,dynamic>? existing}) async{
    String value=(existing?['text']??region['text']) as String;
    final native=region['native']==true&&existing==null;
    bool fallbackFont=true,fitText=true;double textSize=1;int? textColor;
    bool paragraph=existing?['paragraphWidthV673']!=null;
    double paragraphWidth=_n(existing??region,'paragraphWidthV673',.65).clamp(.05,.95).toDouble();
    double paragraphHeight=_n(existing??region,'paragraphHeightV673',.16).clamp(.03,.75).toDouble();

    if(native){for(final e in _entries){if(e['kind']=='replace'&&e['page']==_page&&e['find']==region['text']){value=(e['paragraphV673']??e['replacement']) as String;paragraph=e['paragraphV673']!=null;paragraphWidth=_n(e,'paragraphWidthV673',.65);paragraphHeight=_n(e,'paragraphHeightV673',.16);fallbackFont=e['fallbackFontV599']!=false;fitText=e['fitTextV600']!=false;textSize=_n(e,'textSizeV600',1);textColor=e['textColorV600'] as int?;}}}
    double factor=_n(existing??region,'fontFactor',.78).clamp(.50,1.05).toDouble();
    int color=(existing?['color']??region['inkColor']??0x111111) as int;
    paragraphWidth=paragraphWidth.clamp(.05,.95).toDouble();
    paragraphHeight=paragraphHeight.clamp(.03,.75).toDouble();
    textSize=textSize.clamp(.7,1.3).toDouble();
    final sourceText=region['text'] as String;
    final controller=TextEditingController(text:value);
    final route=DialogRoute<String>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,update)=>Dialog(
      insetPadding:const EdgeInsets.symmetric(horizontal:16,vertical:12),
      child:LayoutBuilder(builder:(ctx,bounds)=>SizedBox(width:math.min(520.0,bounds.maxWidth),child:Column(mainAxisSize:MainAxisSize.min,children:[
      Padding(padding:const EdgeInsets.fromLTRB(16,12,16,6),child:_UiText(native?'PDF metnini düzenle':'Seçili OCR satırını düzenle',style:Theme.of(ctx).textTheme.titleMedium)),
      Flexible(child:SingleChildScrollView(padding:const EdgeInsets.symmetric(horizontal:16),child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        _UiText(native?'Özgün font ve renk önceliklidir. Eksik harflerde uyumlu font kullanılabilir; sonuç PDF önizlemesinde kontrol edilir.':'Bu işlem görsel bir yama oluşturur; özgün tarama içeriği kalabilir.'),
        const SizedBox(height:10),
        TextFormField(controller:controller,autofocus:true,maxLength:1000,minLines:1,maxLines:paragraph?4:2,
          decoration:InputDecoration(labelText:_ui('Yeni metin (boşsa sil)'),border:const OutlineInputBorder()),
          onChanged:(s){value=s;if(!paragraph&&(s.contains('\n')||s.length>math.max(sourceText.length*1.5,sourceText.length+8)||s.length>300))update(()=>paragraph=true);}),
        SwitchListTile(contentPadding:EdgeInsets.zero,value:paragraph,title:Text(_v670('Paragraf kutusu','Paragraph box','Absatzfeld')),onChanged:(v)=>update(()=>paragraph=v)),
        if(paragraph)...[
          Text(_v670('Kutunun genişliğini ve yüksekliğini ayarla. Diğer içerikler otomatik taşınmaz; önizlemeyi kontrol et.','Adjust box width and height. Other content is not reflowed; check preview.','Breite und Höhe einstellen. Andere Inhalte werden nicht verschoben; Vorschau prüfen.')),
          Text(_v670('Genişlik','Width','Breite')+' %${(paragraphWidth*100).round()}'),
          Slider(min:.05,max:.95,value:paragraphWidth,onChanged:(v)=>update(()=>paragraphWidth=v)),
          Text(_v670('Yükseklik','Height','Höhe')+' %${(paragraphHeight*100).round()}'),
          Slider(min:.03,max:.75,value:paragraphHeight,onChanged:(v)=>update(()=>paragraphHeight=v)),
        ],
        _ControlGroupsV668(groups:[
          _WorkbenchPanelV668('Metin',Icons.text_fields,const _UiText('Özgün biçim tercih edilir.')),
          _WorkbenchPanelV668('Biçim',Icons.format_bold,_controlGroupV668([
        if(!native)...[
          _UiText('Yazı boyutu: ${(factor/.78*100).round()}%'),
          Slider(min:.50,max:1.05,value:factor,onChanged:(v)=>update(()=>factor=v)),
          Wrap(children:[for(final c in [region['inkColor'] as int? ?? 0x111111,0x111111,0x12695e,0x1565c0,0xffffff].toSet())
            IconButton(tooltip:_ui('Renk'),onPressed:()=>update(()=>color=c),icon:Icon(color==c?Icons.check_circle:Icons.circle,color:Color(0xff000000|c)))]),
        ],
        if(native)...[
          _UiText('Yazı boyutu: ${(textSize*100).round()}%'),
          Slider(min:.7,max:1.3,value:textSize,onChanged:(v)=>update(()=>textSize=v)),
          Wrap(children:[
            ActionChip(label:const _UiText('Özgün renk'),onPressed:()=>update(()=>textColor=null)),
            for(final c in [0x111111,0xffffff,0x12695e,0x1565c0,0xc62828])
              IconButton(tooltip:_ui('Renk'),onPressed:()=>update(()=>textColor=c),icon:Icon(textColor==c?Icons.check_circle:Icons.circle,color:Color(0xff000000|c))),
          ]),
        ],
        if(native)CheckboxListTile(contentPadding:EdgeInsets.zero,value:fitText,
          title:const _UiText('Uzun metni alana sığdır'),
          subtitle:const _UiText('Gerekirse yazı boyutu küçültülür; okunamayacak kadar küçük metin kabul edilmez.'),
          onChanged:(v)=>update(()=>fitText=v??true)),
        if(native)CheckboxListTile(contentPadding:EdgeInsets.zero,value:fallbackFont,
          title:const _UiText('Gerekirse uyumlu font kullan'),
          subtitle:const _UiText('Özgün font eksik karakter içeriyorsa yazı tipi farklı olabilir.'),
          onChanged:(v)=>update(()=>fallbackFont=v??true)),
          ])),
        ]),
      ]))),
      const Divider(height:1),Padding(padding:const EdgeInsets.all(8),child:Wrap(alignment:WrapAlignment.end,spacing:8,children:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const _UiText('İptal')),
        

        FilledButton(onPressed:()=>Navigator.pop(ctx,native?'native':'visual'),child:_UiText(native?'Kaydet':'Görsel düzeltmeyi uygula'))])),
      ]))))));
    final result=await Navigator.of(context,rootNavigator:true).push(route);
    value=controller.text;
    unawaited(route.completed.then<void>((_)=>controller.dispose()));
    if(!mounted||result==null)return;
    if(value.contains('\n')||value.length>math.max(sourceText.length*1.5,sourceText.length+8)||value.length>300)paragraph=true;
    if(result=='native'){await _replaceOriginal(region,value.trim(),fallbackFont:fallbackFont,fitText:fitText,textSize:textSize,textColor:textColor,paragraph:paragraph&&value.trim().isNotEmpty,paragraphWidth:paragraphWidth,paragraphHeight:paragraphHeight);return;}
    if(result=='visualNative'){
      final accepted=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
        title:const _UiText('Görsel yama'),
        content:const _UiText('Beyaz bir yama yeni metni gösterir. Eski metin PDF içinde kalabilir; bu güvenli silme değildir. Renkli arka planda görünür olabilir.'),
        actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const _UiText('İptal')),
          FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const _UiText('Görsel olarak uygula'))]));
      if(!mounted||accepted!=true)return;
      color=textColor??color;factor=(factor*textSize).clamp(.50,1.05).toDouble();
    }
    final originalLabel=existing?['find'];
    final item=<String,dynamic>{...region,'native':false,'kind':'ocrReplace','page':_page,'find':originalLabel is String ? originalLabel : sourceText,'text':value.trim(),'color':color,'fontFactor':factor,'paragraphWidthV673':paragraph?paragraphWidth:null,'paragraphHeightV673':paragraph?paragraphHeight:null};
    // Validate the actual PDF output before committing, including text width.
    setState((){_working=true;_error=null;});widget.onBusy(true);
    try{
      final trial=await widget.channel.invokeMethod<Uint8List>('editPdfV44Preview',{
        ...widget.values,'canvas':[..._entries.where((e)=>!identical(e,existing)),item],
        'operation':widget.operation,'path':widget.path,'name':widget.name,'previewPage':_page});
      if(!mounted)return;
      if(trial==null||trial.isEmpty)throw StateError(_ui('PDF sayfaları okunamadı.'));
      if(existing!=null){
        _checkpoint();setState((){existing.addAll(item);_selected=existing;_ocrMode=false;});
      }else{_add(item);}
      final key=jsonEncode([widget.path,_page,_entries.where((e)=>e['page']==_page&&(e['kind']=='replace'||e['kind']=='moveImageV598'||e['kind']=='ocrReplace')).toList()]);
      // Trial contains all canvas entries; only reuse it if no other
      // overlays would be painted twice in the Flutter preview.
      if(_entries.where((e)=>e['page']==_page).every((e)=>e['kind']=='replace'||e['kind']=='moveImageV598'||e['kind']=='ocrReplace')){
        setState((){_nativePreviewV598=trial;_previewKeyV598=key;_previewRequestV598=key;});
      }
    }catch(e){if(mounted)setState(()=>_error=e is PlatformException?e.message??e.code:e.toString());}
    finally{if(mounted){setState(()=>_working=false);widget.onBusy(false);}}
  }

  Future<void> _recognizeImagesV598() async{
    if(_blocked||_bytes==null)return;
    setState((){_working=true;_error=null;_selected=null;_drawMode=null;_draft=[];});widget.onBusy(true);
    try{
      final raw=await widget.channel.invokeListMethod<dynamic>('pdfCanvasImagesV598',{'path':widget.path,'page':_page});
      if(!mounted)return;
      final items=<Map<String,dynamic>>[];
      for(final v in raw??const <dynamic>[]){
        if(v is! Map)continue;
        final e=Map<String,dynamic>.from(v);
        if(e['imageOp'] is! int)continue;
        final x=_n(e,'x',-1),y=_n(e,'y',-1),w=_n(e,'width',0),h=_n(e,'height',0);
        if(x>=0&&y>=0&&w>0&&h>0&&x+w<=1.00001&&y+h<=1.00001){
          e['originalWidth']=w;e['originalHeight']=h;
          bool deleted=false;
          for(final move in _entries){if(move['kind']=='moveImageV598'&&move['page']==_page&&move['imageOp']==e['imageOp']){
            for(final k in ['x','y','width','height','turnsV599'])if(move.containsKey(k))e[k]=move[k];
            deleted=move['deleted']==true;
          }}
          if(!deleted)items.add(e);
        }
      }
      setState((){_activeRegionV671=null;_ocrRegions=items;_ocrMode=items.isNotEmpty;_zoomMode=false;
        if(items.isEmpty)_error=_ui('Bu sayfada bağımsız taşınabilir görsel bulunamadı.');});
    }catch(e){if(mounted)setState(()=>_error=e is PlatformException?e.message??e.code:e.toString());}
    finally{if(mounted){setState(()=>_working=false);widget.onBusy(false);}}
  }

  Future<void> _editNativeImageV598(Map<String,dynamic> region) async{
    Map<String,dynamic>? existing;
    for(final e in _entries){if(e['kind']=='moveImageV598'&&e['page']==_page&&e['imageOp']==region['imageOp']){existing=e;break;}}
    double w=_n(existing??region,'width',.1),h=_n(existing??region,'height',.1);
    double x=_n(existing??region,'x',0),y=_n(existing??region,'y',0);
    final maxScale=math.min(1/w,1/h);
    double scale=(_n(existing??region,'width',w)/w).clamp(.5,maxScale).toDouble();
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,update){
      final nw=w*scale,nh=h*scale;
      x=x.clamp(0.0,math.max(0.0,1-nw)).toDouble();y=y.clamp(0.0,math.max(0.0,1-nh)).toDouble();
      return AlertDialog(title:const _UiText('PDF görselini taşı'),
        content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
          const _UiText('Bağımsız PDF görseli; özgün görüntü yeniden kodlanmaz.'),
          const SizedBox(height:12),
          SizedBox(width:170,height:190,child:LayoutBuilder(builder:(_,box)=>GestureDetector(
            onPanUpdate:(d)=>update((){x+=d.delta.dx/box.maxWidth;y+=d.delta.dy/box.maxHeight;}),
            child:Stack(children:[
              Container(decoration:BoxDecoration(color:Colors.white,border:Border.all(color:Colors.grey))),
              Positioned(left:x*box.maxWidth,top:y*box.maxHeight,width:nw*box.maxWidth,height:nh*box.maxHeight,
                child:Container(decoration:BoxDecoration(color:const Color(0x3312695e),border:Border.all(color:const Color(0xff12695e),width:2)),child:const Center(child:Icon(Icons.open_with,color:Color(0xff12695e))))),
            ])))),
          _UiText('Boyut: ${(scale*100).round()}%'),
          Slider(min:.5,max:maxScale,value:scale,onChanged:(v)=>update(()=>scale=v)),
        ])),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const _UiText('İptal')),
          FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const _UiText('Önizle'))]);
    }));
    if(!mounted||ok!=true)return;
    final item=<String,dynamic>{...region,'kind':'moveImageV598','page':_page,'find':_ui('Görsel taşındı'),
      'x':x,'y':y,'width':w*scale,'height':h*scale};
    await _commitImageV599(item,existing:existing,confirm:true);
  }
  Future<void> _commitImageV599(Map<String,dynamic> item,{Map<String,dynamic>? existing,bool confirm=false})async{
    if(_blocked)return;
    if(existing==null){for(final e in _entries){if(e['kind']=='moveImageV598'&&e['page']==_page&&e['imageOp']==item['imageOp']){existing=e;break;}}}
    if(existing==null&&_entries.length>=200)return;
    setState((){_working=true;_error=null;});widget.onBusy(true);
    try{
      final result=await widget.channel.invokeMethod<Uint8List>('editPdfV44Preview',{
        ...widget.values,'canvas':[..._entries.where((e)=>!identical(e,existing)),item],
        'operation':widget.operation,'path':widget.path,'name':widget.name,'previewPage':_page});
      if(!mounted)return;
      if(result==null||result.isEmpty)throw StateError(_ui('PDF sayfaları okunamadı.'));
      if(confirm){
        final accepted=await showDialog<bool>(context:context,builder:(ctx)=>Dialog.fullscreen(child:Scaffold(
          appBar:AppBar(title:const _UiText('PDF çıktı önizlemesi'),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,true),child:const _UiText('Uygula'))]),
          body:Center(child:InteractiveViewer(minScale:1,maxScale:5,child:Image.memory(result,fit:BoxFit.contain))))));
        if(!mounted||accepted!=true)return;
      }
      _checkpoint();
      setState((){
        _entries.removeWhere((e)=>identical(e,existing));_entries.add(item);
        _selected=null;_ocrMode=false;
        _previewRequestV598=null;
      });
    }catch(e){if(mounted)setState(()=>_error=e is PlatformException?e.message??e.code:e.toString());}
    finally{if(mounted){setState(()=>_working=false);widget.onBusy(false);}}
  }
  Offset? _objectDragV599;
  Map<String,dynamic> _imageItemV599(Map<String,dynamic> region)=>{...region,'kind':'moveImageV598','page':_page,'find':_ui('Görsel taşındı')};
  Future<void> _imageActionsV599(Map<String,dynamic> region)async{
    final action=await showModalBottomSheet<String>(context:context,builder:(ctx)=>SafeArea(child:Column(mainAxisSize:MainAxisSize.min,children:[
      ListTile(leading:const Icon(Icons.open_with),title:const _UiText('Taşı / boyutlandır'),onTap:()=>Navigator.pop(ctx,'move')),
      ListTile(leading:const Icon(Icons.rotate_right),title:const _UiText('Sağa döndür'),onTap:()=>Navigator.pop(ctx,'rotate')),
      ListTile(leading:const Icon(Icons.delete_outline),title:const _UiText('PDF görselini sil'),onTap:()=>Navigator.pop(ctx,'delete')),
    ])));
    if(!mounted)return;
    if(action=='move')await _editNativeImageV598(region);
    if(action=='rotate'&&_size!=null){
      final ratio=_size!.width/_size!.height;
      final w=_n(region,'width',.1),h=_n(region,'height',.1);
      final nw=h/ratio,nh=w*ratio;
      final shrink=math.min(1.0,math.min(1/nw,1/nh));
      final sw=nw*shrink,sh=nh*shrink;
      await _commitImageV599({..._imageItemV599(region),'turnsV599':((_n(region,'turnsV599',0).toInt()+1)%4),
        'x':(_n(region,'x',0)+(w-sw)/2).clamp(0.0,math.max(0.0,1-sw)).toDouble(),
        'y':(_n(region,'y',0)+(h-sh)/2).clamp(0.0,math.max(0.0,1-sh)).toDouble(),'width':sw,'height':sh},confirm:true);
    }
    if(action=='delete')await _commitImageV599({..._imageItemV599(region),'deleted':true},confirm:true);
  }
  Widget _ocrBox(Map<String,dynamic> e,double w,double h,{bool patch=false}){
    final x=_n(e,'x',0)*w,y=_n(e,'y',0)*h;
    final ew=patch&&e['paragraphWidthV673']!=null?math.min(w-x,_n(e,'paragraphWidthV673',.65)*w):_n(e,'width',0)*w;
    final eh=patch&&e['paragraphHeightV673']!=null?math.min(h-y,_n(e,'paragraphHeightV673',.16)*h):_n(e,'height',0)*h;
    // Selection-only geometry: PDF glyph boxes can be much shorter than
    // their font em. Do not modify the source coordinates used for saving.
    final isTextRegion=!patch&&!e.containsKey('imageOp');
    final fontHeight=e['native']==true?_n(e,'scale',0)*w:eh;
    final visualHeight=isTextRegion?math.min(h,math.max(eh+2,math.max(fontHeight*1.12,8.0))):eh;
    final visualWidth=isTextRegion?math.min(w,math.max(ew+4,12.0)):ew;
    final visualX=x-(visualWidth-ew)/2,visualY=y-(visualHeight-eh)/2;
    final active=identical(_selected,e)||identical(_activeRegionV671,e);
    final image=!patch&&e.containsKey('imageOp');
    final movable=!widget.textOnlyV668&&(image||(!patch&&!_signOnly&&e['native']==true&&!_entries.any((p)=>p['page']==_page&&p['find']==e['text']&&p['paragraphV673']!=null)));
    final delta=active&&movable?(_objectDragV599??Offset.zero):Offset.zero;
    return Positioned(left:(visualX+delta.dx).clamp(0.0,math.max(0.0,w-visualWidth)).toDouble(),top:(visualY+delta.dy).clamp(0.0,math.max(0.0,h-visualHeight)).toDouble(),width:visualWidth,height:visualHeight,child:GestureDetector(
      key:patch?ObjectKey(e):ValueKey('ocr-region-V677-${e['x']}-${e['y']}'),behavior:HitTestBehavior.opaque,
      onPanStart:!movable||_blocked||_zoomMode?null:(_)=>setState((){_selected=e;_objectDragV599=Offset.zero;}),
      onPanUpdate:!movable||_blocked||_zoomMode?null:(d)=>setState(()=>_objectDragV599=(_objectDragV599??Offset.zero)+d.delta),
      onPanCancel:!movable?null:()=>setState((){_selected=null;_objectDragV599=null;}),
      onPanEnd:!movable||_blocked||_zoomMode?null:(_)async{
        final d=_objectDragV599??Offset.zero;
        setState((){_selected=null;_objectDragV599=null;});
        if(d.distance<2)return;
        final nx=((x+d.dx)/w).clamp(0.0,math.max(0.0,1-ew/w)).toDouble();
        final ny=((y+d.dy)/h).clamp(0.0,math.max(0.0,1-eh/h)).toDouble();
        if(image){await _commitImageV599({..._imageItemV599(e),'x':nx,'y':ny});}
        else {
          String value=e['text'] as String;bool fallback=true,fit=true;double textSize=1;int? textColor;
          for(final prior in _entries){if(prior['kind']=='replace'&&prior['page']==_page&&prior['find']==e['text']){value=prior['replacement'] as String;fallback=prior['fallbackFontV599']!=false;fit=prior['fitTextV600']!=false;textSize=_n(prior,'textSizeV600',1);textColor=prior['textColorV600'] as int?;}}
          await _replaceOriginal(e,value,fallbackFont:fallback,fitText:fit,textSize:textSize,textColor:textColor,moveX:_n(e,'moveXV599',0)+nx-x/w,moveY:_n(e,'moveYV599',0)+ny-y/h);
        }
      },
      onLongPress:_blocked||_zoomMode||image||_signOnly?null:(){setState(()=>_activeRegionV671=e);_copyStyleV684(e);},
      onTap:_blocked||_zoomMode?null:patch?()=>setState(()=>_selected=e):image?()=>_imageActionsV599(e):(){setState(()=>_activeRegionV671=e);_editOcr(e);},
      child:patch&&(e['paragraphWidthV673']!=null||(_previewKeyV598==jsonEncode([widget.path,_page,_entries.where((e)=>e['page']==_page&&(e['kind']=='replace'||e['kind']=='moveImageV598'||e['kind']=='ocrReplace')).toList()])&&_nativePreviewV598!=null))?DecoratedBox(decoration:BoxDecoration(border:Border.all(color:active?Colors.teal:Colors.transparent,width:active?2:1))):patch?DecoratedBox(decoration:BoxDecoration(
        color:Color(0xff000000|(e['background'] as int? ?? 0xffffff)),border:active?Border.all(color:const Color(0xff12695e),width:2):null),
        child:ClipRect(child:Align(alignment:Alignment.centerLeft,
          child:Text(e['text'] as String,maxLines:1,softWrap:false,overflow:TextOverflow.clip,
            style:TextStyle(fontSize:eh*_n(e,'fontFactor',.78),height:1,color:Color(0xff000000|(e['color'] as int? ?? 0x111111)),fontFamily:'Roboto'))))):
        DecoratedBox(decoration:BoxDecoration(color:active?const Color(0x2212695e):const Color(0x171565c0),border:Border.all(color:active?const Color(0xff12695e):const Color(0xff1976d2),width:active?1.8:0.65))),
    ));
  }
  Future<void> _signatureLibraryV671()async{
    if(_blocked)return;
    try{
      final rows=await widget.channel.invokeListMethod<dynamic>('signatureV671',{'action':'list'})??[];
      if(!mounted)return;
      final id=await showDialog<String>(context:context,builder:(ctx)=>SimpleDialog(title:Text(_v670('İmzalarım','My signatures','Meine Unterschriften')),children:[
        if(rows.isEmpty)Padding(padding:const EdgeInsets.all(16),child:Text(_v670('Henüz kayıtlı imza yok. İmzayı seçip kaydedin.','Select a signature and save it first.','Zuerst eine Unterschrift auswählen und speichern.'))),
        for(final row in rows.whereType<Map>())ListTile(title:Text(DateTime.fromMillisecondsSinceEpoch((row['created'] as num).toInt()).toLocal().toString().substring(0,16)),leading:const Icon(Icons.draw),onTap:()=>Navigator.pop(ctx,row['id'].toString()),trailing:IconButton(icon:const Icon(Icons.delete_outline),onPressed:()async{
          final yes=await showDialog<bool>(context:ctx,builder:(c)=>AlertDialog(title:Text(_v670('Kayıtlı imza silinsin mi?','Delete saved signature?','Unterschrift löschen?')),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const _UiText('İptal')),FilledButton(onPressed:()=>Navigator.pop(c,true),child:const _UiText('Tamam'))]));
          if(yes==true){await widget.channel.invokeMethod('signatureV671',{'action':'delete','id':row['id']});if(ctx.mounted)Navigator.pop(ctx);}
        })),
      ]));
      if(id==null||!mounted)return;
      final path=await widget.channel.invokeMethod<String>('signatureV671',{'action':'use','id':id});
      if(path==null||!mounted)return;
      final size=await _v48ImageSize(await File(path).readAsBytes());
      if(mounted)_add({'kind':'signature','page':_page,'image':path,'ratio':size.width/size.height,'x':.15,'y':.7,'scale':.3,'angle':0.0});
    }catch(e){if(mounted)setState(()=>_error=_errorV664(e));}
  }
  Future<void> _signatureActionV671(Map<String,dynamic> item,String action)async{
    if(_blocked)return;
    try{
      if(action=='duplicate'){
        _checkpoint();setState((){for(var p=0;p<_count;p++){if(p!=_page)_entries.add({...item,'page':p});}});return;
      }
      final value=await widget.channel.invokeMethod<String>('signatureV671',{'action':action,'path':item['image']});
      if(!mounted||value==null)return;
      if(action=='transparent'){_checkpoint();setState(()=>item['image']=value);}
      else ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(_v670('İmza cihazda şifreli kaydedildi.','Signature saved encrypted on device.','Unterschrift verschlüsselt gespeichert.'))));
    }catch(e){if(mounted)setState(()=>_error=_errorV664(e));}
  }
  Future<void> _image(bool signature,{bool typed=false,bool importedSignature=false}) async {
    if(_blocked)return;
    setState(()=>_working=true);widget.onBusy(true);
    try {
      String? path;
      if(signature&&!importedSignature){
        final png=await showDialog<Uint8List>(context:context,builder:(_)=>typed?const _TypedSignatureV670():const _SignaturePadDialog());
        if(png==null||!mounted)return;
        path=await widget.channel.invokeMethod<String>('saveSignaturePng',{'bytes':png});
      }else{
        path=await widget.pickImage();
      }
      if(path==null||!mounted)return;
      final size=await _v48ImageSize(await File(path).readAsBytes());
      if(!mounted)return;
      _add({'kind':signature?'signature':'image','page':_page,'image':path,
        'ratio':size.width/size.height,'x':0.15,'y':signature?0.7:0.2,'scale':0.3,'angle':0.0});
    }catch(e){if(mounted)setState(()=>_error=e.toString());}
    finally{if(mounted){setState(()=>_working=false);widget.onBusy(false);}}
  }
  Future<void> _preview() async {
    if(_blocked||_entries.isEmpty)return;
    setState((){_working=true;_error=null;});widget.onBusy(true);
    try {
      final args=Map<String,dynamic>.from(jsonDecode(jsonEncode({...widget.values,'operation':widget.operation,'path':widget.path,'name':widget.name})) as Map);
      final editedPages=_entries.map((e)=>e['page']).whereType<int>().toSet();
      final source=widget.path;
      await showDialog<void>(context:context,builder:(_)=>PdfOutputPreviewV718(
        count:_count, initialPage:_page,
        load:(page)=>editedPages.contains(page)
          ?widget.channel.invokeMethod<Uint8List>('editPdfV44Preview',{...args,'previewPage':page})
          :widget.channel.invokeMethod<Uint8List>('pdfReaderPage',{'path':source,'page':page,'maxSide':1000})));
    }catch(e){if(mounted)setState(()=>_error=e is PlatformException?e.message??e.code:e.toString());}
    finally{if(mounted){setState(()=>_working=false);widget.onBusy(false);}}
  }
  double _displayTextSizeV667(Map<String,dynamic> e,double width){
    final scale=_n(e,'scale',.035);
    final ptWidth=_pagePointsV667?.width;
    return ptWidth==null?scale*width:(scale*ptWidth).clamp(4.0,144.0).toDouble()*width/ptWidth;
  }
  Size _elementSize(Map<String,dynamic> e,double w,double h){
    if(e['kind']=='text'){
      final painter=TextPainter(text:TextSpan(text:e['text'] as String,
        style:_textStyleV666(e,_displayTextSizeV667(e,w))),
        textDirection:TextDirection.ltr,textAlign:_alignV667(e))..layout(maxWidth:e.containsKey('wrapV667')?math.max(1.0,w*_n(e,'wrapV667',.85)):double.infinity);
      final size=Size(math.max(1.0,painter.width+2),math.max(1.0,painter.height));
      painter.dispose();
      return size;
    }
    final ratio=_n(e,'ratio',1.0).clamp(0.01,100.0).toDouble();
    final width=math.min(w*_n(e,'scale',0.3),h*ratio);
    return Size(width,width/ratio);
  }
  Widget _element(Map<String,dynamic> e,double w,double h){
    if(e['kind']=='ocrReplace')return _ocrBox(e,w,h,patch:true);
    final raw=_elementSize(e,w,h);
    final angle=_n(e,'angle',0)*math.pi/180;
    final bw=raw.width*math.cos(angle).abs()+raw.height*math.sin(angle).abs();
    final bh=raw.width*math.sin(angle).abs()+raw.height*math.cos(angle).abs();
    final fit=math.min(1.0,math.min(w/math.max(.1,bw),h/math.max(.1,bh)));
    final size=Size(raw.width*fit,raw.height*fit),bounds=Size(bw*fit,bh*fit);
    final limitX=math.max(0.0,1-bounds.width/w),limitY=math.max(0.0,1-bounds.height/h);
    final x=_n(e,'x',.1).clamp(0.0,limitX).toDouble();
    final y=_n(e,'y',.1).clamp(0.0,limitY).toDouble();
    final active=identical(_selected,e),disabled=_blocked||_zoomMode;
    return Positioned(left:x*w,top:y*h,width:bounds.width,height:bounds.height,
      child:GestureDetector(
        key:ObjectKey(e),behavior:HitTestBehavior.opaque,
        onTap:disabled?null:()=>setState(()=>_selected=e),
        onDoubleTap:disabled||e['kind']!='text'?null:()=>_text(existing:e),
        onPanDown:disabled?null:(d){
          _dragEntry=e;_dragPointer=d.globalPosition;_dragAnchor=Offset(x,y);
        },
        onPanStart:disabled?null:(d){
          if(!identical(_dragEntry,e)){
            _dragEntry=e;_dragPointer=d.globalPosition;_dragAnchor=Offset(x,y);
          }
          _checkpoint();
          setState((){_selected=e;_moveDrag(e,d.globalPosition,w,h,limitX,limitY);});
        },
        onPanUpdate:disabled?null:(d)=>setState((){
          _moveDrag(e,d.globalPosition,w,h,limitX,limitY);
        }),
        onPanEnd:disabled?null:(_)=>_clearDrag(e),
        onPanCancel:disabled?null:()=>_clearDrag(e),
        child:OverflowBox(minWidth:size.width,maxWidth:size.width,minHeight:size.height,maxHeight:size.height,
          child:Transform.rotate(angle:angle,child:DecoratedBox(decoration:BoxDecoration(
            border:active?Border.all(color:Colors.blueAccent,width:1.5):null),
            child:e['kind']=='text'?Align(alignment:Alignment.topLeft,child:Text(e['text'] as String,
              softWrap:e.containsKey('wrapV667'),textAlign:_alignV667(e),overflow:TextOverflow.clip,style:_textStyleV666(e,_displayTextSizeV667(e,w)*fit))):
              Opacity(opacity:_n(e,'opacityV671',1).clamp(.1,1.0).toDouble(),child:Image.file(File(e['image'] as String),fit:BoxFit.contain,cacheWidth:900,
                errorBuilder:(_,__,___)=>const Icon(Icons.broken_image_outlined))))))));
  }
  // Handles are separate page-level hit targets; they never obscure the object body.
  final GlobalKey _pageKey=GlobalKey();
  Offset? _handleCenter,_handleStart;
  double _handleScale=1,_handleAngle=0;
  bool _handleStarted=false;
  int? _handlePointerV6662;
  List<Widget> _handles(Map<String,dynamic> e,double w,double h){
    if(_blocked||_zoomMode||_ocrMode||e['kind']=='ocrReplace'||(e['kind']=='replace'||e['kind']=='moveImageV598'))return [];
    final raw=_elementSize(e,w,h);
    final a=_n(e,'angle',0)*math.pi/180;
    final bw=raw.width*math.cos(a).abs()+raw.height*math.sin(a).abs();
    final bh=raw.width*math.sin(a).abs()+raw.height*math.cos(a).abs();
    final fit=math.min(1.0,math.min(w/math.max(.1,bw),h/math.max(.1,bh)));
    final ew=bw*fit,eh=bh*fit;
    final x=_n(e,'x',.1).clamp(0.0,math.max(0.0,1-ew/w)).toDouble()*w;
    final y=_n(e,'y',.1).clamp(0.0,math.max(0.0,1-eh/h)).toDouble()*h;
    final center=Offset(x+ew/2,y+eh/2);
    // Clamping an off-page control to the page edge can cover the object.
    // Allocate complete, non-intersecting hit rectangles instead.
    final body=Rect.fromLTWH(x,y,ew,eh);
    final occupied=<Rect>[body.inflate(1)];
    Rect? placeHandle(List<Offset> candidates, List<double> diameters){
      for(final diameter in diameters){
        if(w<diameter||h<diameter)continue;
        final half=diameter/2;
        for(final candidate in candidates){
          final hx=candidate.dx.clamp(half,w-half).toDouble();
          final hy=candidate.dy.clamp(half,h-half).toDouble();
          final rect=Rect.fromCenter(center:Offset(hx,hy),width:diameter,height:diameter);
          if(occupied.any((other)=>other.overlaps(rect)))continue;
          occupied.add(rect.inflate(1));
          return rect;
        }
      }
      return null;
    }
    Widget? handle(bool rotate){
      final rect=placeHandle(rotate?[
        Offset(center.dx,y-20),Offset(x+ew+20,y-20),
        Offset(x-20,y-20),Offset(center.dx,y+eh+20),
        Offset(x-20,y+eh+20),Offset(x+ew+20,center.dy),
        Offset(x-20,center.dy),Offset(x+ew+20,y+eh+20),
      ]:[
        Offset(x+ew+20,y+eh+20),Offset(x+ew+20,center.dy),
        Offset(center.dx,y+eh+20),Offset(x+ew+20,y-20),
        Offset(x-20,y+eh+20),Offset(x-20,center.dy),
        Offset(center.dx,y-20),Offset(x-20,y-20),
      ],const [36.0,28.0,24.0]);
      // On very small pages the existing toolbar remains available.
      if(rect==null)return null;
      void update(Offset global){
        final c=_handleCenter,start=_handleStart;
        if(c==null||start==null||!_handleStarted)return;
        final initial=start-c,current=global-c;
        setState((){
          if(rotate){
            final d=(math.atan2(current.dy,current.dx)-math.atan2(initial.dy,initial.dx))*180/math.pi;
            e['angle']=((_handleAngle+d+180)%360)-180;
          }else{
            final scale=(_handleScale*current.distance/math.max(5.0,initial.distance));
            e['scale']=scale.clamp(e['kind']=='text' ? .012 : .06,e['kind']=='text' ? .12 : .95).toDouble();
          }
          final next=_elementSize(e,w,h);
          final r=_n(e,'angle',0)*math.pi/180;
          final nw=next.width*math.cos(r).abs()+next.height*math.sin(r).abs();
          final nh=next.width*math.sin(r).abs()+next.height*math.cos(r).abs();
          final f=math.min(1.0,math.min(w/math.max(.1,nw),h/math.max(.1,nh)));
          final renderBox=_pageKey.currentContext?.findRenderObject();
          if(renderBox is RenderBox){
            final mid=renderBox.globalToLocal(c);
            e['x']=((mid.dx-nw*f/2)/w).clamp(0.0,math.max(0.0,1-nw*f/w)).toDouble();
            e['y']=((mid.dy-nh*f/2)/h).clamp(0.0,math.max(0.0,1-nh*f/h)).toDouble();
          }
        });
      }
      return Positioned(left:rect.left,top:rect.top,width:rect.width,height:rect.height,child:Listener(
        key:ValueKey(rotate?'v50-rotate-handle':'v50-resize-handle'),
        behavior:HitTestBehavior.opaque,
        onPointerDown:(d){
          if(_handlePointerV6662!=null)return;
          final box=_pageKey.currentContext?.findRenderObject();
          if(box is! RenderBox)return;
          _handlePointerV6662=d.pointer;
          _handleCenter=box.localToGlobal(center);_handleStart=d.position;
          _handleScale=_n(e,'scale',.035);_handleAngle=_n(e,'angle',0);_handleStarted=false;
        },
        onPointerMove:(d){
          if(_handlePointerV6662!=d.pointer||_handleStart==null)return;
          if(!_handleStarted){
            if((d.position-_handleStart!).distance<2)return;
            _checkpoint();_handleStarted=true;
          }
          update(d.position);
        },
        onPointerUp:(d){if(_handlePointerV6662==d.pointer){_handlePointerV6662=null;_handleStarted=false;_handleStart=null;}},
        onPointerCancel:(d){if(_handlePointerV6662==d.pointer){_handlePointerV6662=null;_handleStarted=false;_handleStart=null;}},
        child:Center(child:Tooltip(message:_ui(rotate?'Sürükleyerek döndür':'Sürükleyerek boyutlandır'),
          child:Container(width:math.min(26.0,rect.width),height:math.min(26.0,rect.height),decoration:BoxDecoration(color:Colors.blueAccent,shape:BoxShape.circle,
            border:Border.all(color:Colors.white,width:1.5)),child:Icon(rotate?Icons.rotate_right:Icons.open_in_full,color:Colors.white,size:16))))));
    }
    final rotation=handle(true),resize=handle(false);
    final edit=e['kind']=='text'?placeHandle([
      Offset(x-20,y+eh+20),Offset(x-20,center.dy),
      Offset(center.dx,y+eh+20),Offset(x+ew+20,center.dy),
      Offset(center.dx,y-20),Offset(x+ew+20,y-20),
    ],const [32.0,28.0,24.0]):null;
    return [
      if(rotation!=null)rotation,
      if(resize!=null)resize,
      if(edit!=null)Positioned(left:edit.left,top:edit.top,width:edit.width,height:edit.height,
        child:Material(color:Theme.of(context).colorScheme.primary,borderRadius:BorderRadius.circular(8),child:IconButton(padding:EdgeInsets.zero,tooltip:_ui('Seçili metni düzenle'),onPressed:()=>_text(existing:e),icon:const Icon(Icons.edit,color:Colors.white,size:16)))),
    ];

  }

  final _miniV57=<int,Future<Uint8List?>>{};
  Future<Uint8List?> _thumbnailV57(int index){
    if(_miniV57.containsKey(index))return _miniV57[index]!;
    if(_miniV57.length>=24)_miniV57.remove(_miniV57.keys.first);
    return _miniV57[index]=widget.channel.invokeMethod<Uint8List>('pdfReaderPage',{'path':widget.path,'page':index,'maxSide':140}).catchError((Object _)=>null);
  }
  Widget _pageRailV57()=>SizedBox(height:68,child:ListView.builder(
    key:const ValueKey('v57-page-rail'),scrollDirection:Axis.horizontal,padding:const EdgeInsets.symmetric(horizontal:8),
    itemCount:_count,itemBuilder:(_,index)=>InkWell(onTap:_blocked?null:()=>_load(index),child:Container(
      width:54,margin:const EdgeInsets.symmetric(horizontal:3,vertical:3),padding:const EdgeInsets.all(3),
      decoration:BoxDecoration(border:Border.all(color:index==_page?Theme.of(context).colorScheme.primary:Theme.of(context).colorScheme.outlineVariant,width:index==_page?2:1),borderRadius:BorderRadius.circular(5)),
      child:Column(children:[Expanded(child:FutureBuilder<Uint8List?>(future:_thumbnailV57(index),builder:(_,snap)=>snap.data==null?const Icon(Icons.picture_as_pdf_outlined,size:16):Image.memory(snap.data!,fit:BoxFit.contain,errorBuilder:(_,__,___)=>const Icon(Icons.picture_as_pdf_outlined,size:16)))),
        Text((index+1).toString(),style:const TextStyle(fontSize:10))])))));
  Future<void> _searchV57()async{
    String query='';
    final confirmed=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
      title:const _UiText('PDF içinde ara'),content:TextField(autofocus:true,onChanged:(v)=>query=v,onSubmitted:(_)=>Navigator.pop(ctx,true)),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const _UiText('İptal')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const _UiText('Ara'))]));
    if(!mounted||confirmed!=true||query.trim().isEmpty)return;
    setState(()=>_working=true);widget.onBusy(true);
    List<int> matches=[];
    try{matches=await widget.channel.invokeListMethod<int>('pdfReaderSearch',{'path':widget.path,'query':query.trim()})??[];}
    catch(e){if(mounted)setState(()=>_error=e.toString());}
    finally{if(mounted){setState(()=>_working=false);widget.onBusy(false);}}
    if(!mounted)return;
    if(matches.isEmpty){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:_UiText('Sonuç bulunamadı. Görsel sayfalarda önce OCR gerekir.')));return;}
    final chosen=await showModalBottomSheet<int>(context:context,builder:(ctx)=>SafeArea(child:ListView(shrinkWrap:true,children:[
      for(final index in matches)ListTile(leading:const Icon(Icons.search),title:_UiText('Sayfa '+(index+1).toString()),onTap:()=>Navigator.pop(ctx,index)),
    ])));
    if(mounted&&chosen!=null&&chosen>=0&&chosen<_count)await _load(chosen);
  }

  Widget _action(IconData icon,String label,VoidCallback? onTap)=>IconButton(
    tooltip:_ui(label),onPressed:onTap,visualDensity:VisualDensity.compact,icon:Icon(icon));
  Widget _tool(IconData icon,String name,VoidCallback? action)=>Expanded(child:TextButton(
    onPressed:action,style:TextButton.styleFrom(padding:const EdgeInsets.symmetric(horizontal:2,vertical:3)),
    child:Column(mainAxisSize:MainAxisSize.min,children:[Container(width:38,height:34,decoration:BoxDecoration(gradient:LinearGradient(colors:[Theme.of(context).colorScheme.primaryContainer,Theme.of(context).colorScheme.surface]),borderRadius:BorderRadius.circular(12),border:Border.all(color:Theme.of(context).colorScheme.outlineVariant)),child:Icon(icon,size:22)),const SizedBox(height:2),
      _UiText(name,maxLines:2,overflow:TextOverflow.ellipsis,textAlign:TextAlign.center,style:const TextStyle(fontSize:11))])));
  @override
  Widget build(BuildContext context){
    final theme=Theme.of(context), selected=_selected;
    final pageEntries=_entries.where((e)=>e['page']==_page).toList();
    final replacement=pageEntries.where((e)=>e['kind']=='replace'||e['kind']=='moveImageV598'||e['kind']=='ocrReplace').toList();
    final previewKey=jsonEncode([widget.path,_page,replacement]);
    _scheduleNativePreviewV598(previewKey,replacement);
    final displayedBytes=replacement.isNotEmpty&&_previewKeyV598==previewKey?_nativePreviewV598??_bytes:_bytes;
    return Column(children:[
      ListTile(dense:true,visualDensity:VisualDensity.compact,
        title:Tooltip(message:widget.name,child:Text(compactFileNameV57(widget.name,limit:30),maxLines:1,overflow:TextOverflow.ellipsis)),
        trailing:Row(mainAxisSize:MainAxisSize.min,children:[_action(Icons.search,'PDF içinde ara',_blocked?null:_searchV57),if(widget.allowChangeFileV665)_action(Icons.swap_horiz,'Dosyayı değiştir',_blocked?null:()async{
          if(_entries.isNotEmpty){
            final yes=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
              title:const _UiText('Düzenlemeler silinsin mi?'),actions:[
                TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const _UiText('İptal')),
                FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const _UiText('Dosyayı değiştir'))]));
            if(!mounted||yes!=true)return;
          }
          await widget.changeFile();
        })])),
      Expanded(child:ColoredBox(color:theme.colorScheme.surfaceContainerHighest,child:LayoutBuilder(
        builder:(context,box){
          if(_loading)return const Center(child:CircularProgressIndicator());
          if(_bytes==null||_size==null)return Center(child:Padding(padding:const EdgeInsets.all(16),child:_UiText(_error??'PDF sayfaları okunamadı.')));
          final ratio=_size!.width/_size!.height;
          final w=math.min(math.max(1.0,box.maxWidth-24),math.max(1.0,box.maxHeight-24)*ratio);
          final h=w/ratio;
          // Pinch zoom stays available in edit mode; one-finger panning is optional.
          // Background double-tap placement is a separate hit target, not an
          // ancestor of the selectable/draggable PDF objects.
          final page=Center(child:Container(key:_pageKey,width:w,height:h,color:Colors.white,
            child:Stack(clipBehavior:Clip.hardEdge,children:[
              Positioned.fill(child:GestureDetector(
                behavior:HitTestBehavior.opaque,
                onTap:_blocked||_zoomMode?null:()=>setState(()=>_selected=null),
                onDoubleTapDown:_blocked||_signOnly||_zoomMode||_ocrMode?null:(d)=>_tapPosition=Offset(
                  (d.localPosition.dx/w).clamp(0.0,1.0).toDouble(),(d.localPosition.dy/h).clamp(0.0,1.0).toDouble()),
                onDoubleTap:_blocked||_signOnly||_zoomMode||_ocrMode?null:()=>_text(at:_tapPosition),
                child:Image.memory(displayedBytes!,fit:BoxFit.fill,gaplessPlayback:true))),
              for(final entry in pageEntries)
                if(_marks.contains(entry['kind']))
                  Positioned.fill(child:IgnorePointer(child:CustomPaint(painter:_PdfMarkV53([entry]))))
                else if(entry['kind']!='replace'&&entry['kind']!='moveImageV598')_element(entry,w,h),
              if(_ocrMode)for(final region in _ocrRegions)_ocrBox(region,w,h),
              if(selected!=null&&selected['page']==_page)..._handles(selected,w,h),
              if(_drawMode=='eraser'&&!_blocked)Positioned.fill(child:Listener(
                key:const ValueKey('v53-draw-surface'),behavior:HitTestBehavior.opaque,
                onPointerDown:(e){
                  if(_erasePointerV58!=null)return;
                  _erasePointerV58=e.pointer;_eraseCheckpointV56=false;
                  final next=_markPoint(e.localPosition,w,h);_eraseLastV56=next;
                  _eraseV55([next],w,h);
                  setState(()=>_eraserCursorV58=Offset(next.dx*w,next.dy*h));
                },
                onPointerMove:(e){
                  if(_erasePointerV58!=e.pointer)return;
                  final next=_markPoint(e.localPosition,w,h);
                  _eraseV55([_eraseLastV56??next,next],w,h);_eraseLastV56=next;
                  setState(()=>_eraserCursorV58=Offset(next.dx*w,next.dy*h));
                },
                onPointerUp:(e){if(_erasePointerV58==e.pointer){_erasePointerV58=null;_eraseLastV56=null;setState(()=>_eraserCursorV58=null);}},
                onPointerCancel:(e){if(_erasePointerV58==e.pointer){_erasePointerV58=null;_eraseLastV56=null;setState(()=>_eraserCursorV58=null);}},
                child:CustomPaint(painter:_EraserCursorV58(_eraserCursorV58,_eraserRadiusV56)))),
              if(_drawMode!=null&&_drawMode!='eraser'&&!_blocked)Positioned.fill(child:GestureDetector(
                key:const ValueKey('v53-draw-surface'),behavior:HitTestBehavior.opaque,
                onPanDown:(d)=>setState(()=>_draft=[_markPoint(d.localPosition,w,h)]),
                onPanUpdate:(d){
                  final next=_markPoint(d.localPosition,w,h);
                  setState((){
                    if(_drawMode=='ink'&&_draft.length<512){_draft=[..._draft,next];}
                    else if(_draft.isNotEmpty){_draft=[..._draft.take(_drawMode=='ink'?511:1),next];}
                  });
                },
                onPanEnd:(_)=>_finishMark(),
                onPanCancel:()=>setState(()=>_draft=[]),
                child:CustomPaint(painter:_PdfMarkV53(_draft.length<2?[]:[_mark(_drawMode!,_draft)])))),

            ])));
          return _drawMode!=null?page:InteractiveViewer(transformationController:_zoom,minScale:1,maxScale:5,panEnabled:_zoomMode,child:page);
        }))),
      SingleChildScrollView(scrollDirection:Axis.horizontal,child:Row(children:[
        _action(Icons.chevron_left,'Önceki sayfa',_blocked||_page==0?null:()=>_load(_page-1)),
        _UiText('Sayfa ${_count==0?0:_page+1} / $_count'),
        _action(Icons.chevron_right,'Sonraki sayfa',_blocked||_page+1>=_count?null:()=>_load(_page+1)),
        _action(Icons.undo,'Geri al',_blocked||_undo.isEmpty?null:_restore),
        _action(Icons.redo,'Yinele',_blocked||_redo.isEmpty?null:_restoreRedo),
        _action(_zoomMode?Icons.pan_tool:Icons.zoom_in,'Yakınlaştırma modu',_blocked?null:()=>setState((){_drawMode=null;_draft=[];_zoomMode=!_zoomMode;})),
        TextButton.icon(onPressed:_blocked||_entries.isEmpty?null:_preview,icon:const Icon(Icons.visibility_outlined),label:const _UiText('PDF çıktı önizlemesi')),


      ])),
        Row(mainAxisAlignment:MainAxisAlignment.spaceEvenly,children:[
          if(!_signOnly)_tool(Icons.text_fields,'Metin ekle',_blocked||_bytes==null?null:()=>_text()),
          if(!_signOnly&&!widget.textOnlyV668)_tool(Icons.image_outlined,'Resim ekle',_blocked||_bytes==null?null:()=>_image(false)),
          if(!widget.textOnlyV668)_tool(Icons.draw_outlined,'İmza çiz',_blocked||_bytes==null?null:()=>_image(true)),
          if(_signOnly)_tool(Icons.image_outlined,'İmza resmi',_blocked||_bytes==null?null:()=>_image(true,importedSignature:true)),
          if(_signOnly)_tool(Icons.folder_special_outlined,_v670('İmzalarım','My signatures','Meine Signaturen'),_blocked||_bytes==null?null:_signatureLibraryV671),
          if(_signOnly)_tool(Icons.gesture,_v670('Yazılı imza','Typed signature','Getippte Unterschrift'),_blocked||_bytes==null?null:()=>_image(true,typed:true)),
          if(!_signOnly)_tool(Icons.find_replace,widget.selectTextV671?_ui('Metin seç'):'Metni değiştir',_blocked||_bytes==null?null:()async{if(_ocrMode&&_ocrRegions.any((e)=>e.containsKey('imageOp')))setState(()=>_ocrMode=false);await _recognize();}),
          if(!_signOnly)PopupMenuButton<String>(enabled:!_blocked&&_bytes!=null,tooltip:_ui('Daha fazla'),
            onSelected:(v){if(v=='images'&&!widget.textOnlyV668)_recognizeImagesV598();else if(v=='exact')_replace();else if(v=='detail')_recognize(detail:true);
              else if(v=='words')_recognize(detail:true,words:!_wordMode);
              else if(v=='note')_text(note:true);else if(v=='clearAll')_clearV55(all:true);else if(_marks.contains(v))_startDraw(v);},itemBuilder:(_)=>[
              PopupMenuItem(value:'note',child:const _UiText('Not ekle')),
              PopupMenuItem(value:'clearAll',enabled:_entries.isNotEmpty,child:const _UiText('Tüm değişiklikleri sıfırla')),
              PopupMenuItem(value:'words',child:_UiText(_wordMode?'Satır bazında tara':'Kelime bazında tara')),
              PopupMenuItem(value:'detail',child:_UiText('Ayrıntılı tara')),
              PopupMenuItem(value:'exact',child:_UiText('PDF metnini doğrudan değiştir')),
              if(!widget.textOnlyV668)PopupMenuItem(value:'images',child:_UiText('PDF görsellerini taşı')),
            ]),
        ]),
        if(_signOnly&&widget.certificateSignV682!=null)Align(alignment:Alignment.centerRight,child:TextButton.icon(
          onPressed:_blocked||_bytes==null?null:widget.certificateSignV682,
          icon:const Icon(Icons.verified_user_outlined),label:Text(_v670('Sertifikalı imza','Certificate signature','Zertifikatssignatur')))),
        if(widget.objectModeV599&&!widget.selectTextV671)Padding(padding:const EdgeInsets.symmetric(horizontal:8),child:Row(children:[
          Expanded(child:TextButton.icon(onPressed:_blocked?null:()async{setState(()=>_ocrMode=false);await _recognize();},icon:const Icon(Icons.text_fields),label:const _UiText('Metin seç'))),
          if(!widget.textOnlyV668)Expanded(child:TextButton.icon(onPressed:_blocked?null:_recognizeImagesV598,icon:const Icon(Icons.image_search),label:const _UiText('Görsel / logo seç'))),
        ])),
        if(!_signOnly&&!widget.objectModeV599)SizedBox(height:56,child:Row(children:[
          for(final mode in const [('ink','Kalem',Icons.edit_outlined),('highlight','Vurgula',Icons.highlight),('eraser','Silgi',Icons.auto_fix_normal)])
            Expanded(child:Padding(padding:const EdgeInsets.symmetric(horizontal:2),child:TextButton(
              key:ValueKey('v54-mark-${mode.$1}'),
              style:TextButton.styleFrom(backgroundColor:_drawMode==mode.$1?theme.colorScheme.primaryContainer:null,padding:const EdgeInsets.symmetric(horizontal:1,vertical:3)),
              onPressed:_blocked||_bytes==null?null:()=>_startDraw(mode.$1),
              child:Column(mainAxisSize:MainAxisSize.min,children:[mode.$1=='eraser'?const SizedBox(width:24,height:22,child:CustomPaint(painter:_EraserCursorV58(Offset(12,11),8,toolbar:true))):Icon(mode.$3,size:20),const SizedBox(height:2),
                _UiText(mode.$2,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:11))])))),
          Expanded(child:PopupMenuButton<String>(key:const ValueKey('v54-mark-box'),tooltip:_ui('Şekiller'),
            enabled:!_blocked&&_bytes!=null,onSelected:_startDraw,
            itemBuilder:(_)=>[for(final mode in const [('box','Dikdörtgen',Icons.crop_square),('ellipse','Daire',Icons.circle_outlined),('line','Çizgi',Icons.horizontal_rule)])
              PopupMenuItem(value:mode.$1,child:ListTile(dense:true,contentPadding:EdgeInsets.zero,leading:Icon(mode.$3),title:_UiText(mode.$2)))],
            child:Container(decoration:BoxDecoration(color:const {'box','ellipse','line'}.contains(_drawMode)?theme.colorScheme.primaryContainer:null,borderRadius:BorderRadius.circular(20)),
              padding:const EdgeInsets.symmetric(vertical:6),child:Column(mainAxisSize:MainAxisSize.min,children:[
                const Icon(Icons.category_outlined,size:20),const SizedBox(height:2),
                const _UiText('Şekiller',maxLines:1,overflow:TextOverflow.ellipsis,style:TextStyle(fontSize:11))])))),
        ])),
      if(_count>1&&_drawMode==null&&selected==null&&(!_ocrMode||widget.objectModeV599)&&!_zoomMode)_pageRailV57(),
      if(_drawMode!=null) SizedBox(height:44,child:Row(children:[
        if(_drawMode=='eraser')Expanded(child:Row(children:[
          const Padding(padding:EdgeInsets.only(left:8),child:Icon(Icons.auto_fix_normal,size:18)),
          Expanded(child:Slider(value:_eraserRadiusV56,min:5,max:30,onChanged:_blocked?null:(v)=>setState(()=>_eraserRadiusV56=v))),
          Text(_eraserRadiusV56.round().toString()),
        ]))
        else Expanded(child:ListView(scrollDirection:Axis.horizontal,children:[
          for(final color in [0x111111,0x1565c0,0xc62828,0xffdf35,0x2e7d32])
            IconButton(tooltip:_ui('Renk'),onPressed:_blocked?null:()=>setState(()=>_drawColor=color),
              icon:Icon(_drawColor==color?Icons.check_circle:Icons.circle,color:Color(0xff000000|color))),
          if(_drawMode!='highlight')PopupMenuButton<double>(tooltip:_ui('Kalem kalınlığı'),
            icon:const Icon(Icons.line_weight),onSelected:(v)=>setState(()=>_drawStroke=v),
            itemBuilder:(_)=>[for(final width in [.003,.005,.009,.015])
              CheckedPopupMenuItem(value:width,checked:_drawStroke==width,child:Container(width:50,height:width*850,color:Theme.of(context).colorScheme.onSurface))]),
        ])),
        TextButton(onPressed:()=>setState((){_drawMode=null;_draft=[];}),child:const _UiText('Kapat')),
      ])),
      if(_ocrMode) Padding(padding:const EdgeInsets.fromLTRB(12,0,12,4),child:Row(children:[
        Expanded(child:_UiText(_ocrRegions.any((e)=>e.containsKey('imageOp'))?'Görseli sürükle veya işlem için dokun.':(widget.textOnlyV668?'Düzenlemek için metne dokun.':widget.objectModeV599?'Metne dokun veya sürükle.':'Düzenlemek için metne dokun.'),style:const TextStyle(fontSize:12))),
        TextButton(onPressed:_blocked?null:()=>_recognize(detail:true),child:const _UiText('Ayrıntılı tara')),
        TextButton(onPressed:_blocked?null:()=>setState(()=>_ocrMode=false),child:const _UiText('Kapat')),
      ])),
      if(_zoomMode) const _UiText('Tek parmakla kaydır. Düzenlemeye dönünce yakınlaştırma korunur.',style:TextStyle(fontSize:11)),
      if(replacement.isNotEmpty) SizedBox(height:42,child:ListView(scrollDirection:Axis.horizontal,children:[
        for(final e in replacement) Padding(padding:const EdgeInsets.symmetric(horizontal:4),child:InputChip(
          label:ConstrainedBox(constraints:const BoxConstraints(maxWidth:200),child:Text(e['find'] is String ? e['find'] as String : e['text'] is String ? e['text'] as String : _ui('Seçili OCR satırını düzenle'),maxLines:1,overflow:TextOverflow.ellipsis)),
          onDeleted:_blocked?null:(){_checkpoint();setState((){_entries.removeWhere((v)=>identical(v,e));_selected=null;});})),
      ])),
      if(!_signOnly&&_drawMode==null&&(selected==null||!['text','ocrReplace'].contains(selected['kind'])))SizedBox(height:36,child:Center(child:TextButton.icon(key:const ValueKey('style-brush-v685'),onPressed:_blocked?null:(){
          final source=selected?['kind']=='ocrReplace'?selected:_activeRegionV671;
          if(source!=null&&source['text'] is String&&!source.containsKey('imageOp')){_copyStyleV684(source);return;}
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(_v670('Metin seç veya ekle. Metin üzerinde uzun basarak biçimi kopyalayabilirsin.','Select or add text. Long press a text region to copy its style.','Text wählen oder hinzufügen. Lang drücken, um den Stil zu kopieren.'))));
        },icon:const Icon(Icons.format_paint_outlined),label:Text(_v670('Stil fırçası','Style brush','Stilpinsel'))))),
      if(selected!=null&&['text','ocrReplace'].contains(selected['kind']))SizedBox(height:42,child:SingleChildScrollView(scrollDirection:Axis.horizontal,child:Row(mainAxisAlignment:MainAxisAlignment.center,children:[
        TextButton.icon(key:const ValueKey('style-copy-v684'),onPressed:_blocked?null:()=>_copyStyleV684(selected),icon:const Icon(Icons.format_paint_outlined),label:Text(_v670('Stili kopyala','Copy style','Stil kopieren'))),
        TextButton.icon(key:const ValueKey('style-apply-v684'),onPressed:_blocked||_styleBrushV684==null?null:()=>_applyStyleV684(selected),icon:const Icon(Icons.check),label:Text(_v670('Stili uygula','Apply style','Stil anwenden'))),
      ]))),
      if(selected!=null&&selected['kind']!='replace'&&selected['kind']!='moveImageV598') Column(mainAxisSize:MainAxisSize.min,children:[
        if(selected['kind']=='signature') SizedBox(height:44,child:Row(children:[
          PopupMenuButton<String>(tooltip:_v670('İmza seçenekleri','Signature options','Unterschriftsoptionen'),onSelected:(v)=>_signatureActionV671(selected,v),itemBuilder:(_)=>[
            PopupMenuItem(value:'store',child:Text(_v670('İmzalarım’a kaydet','Save to my signatures','In Sammlung speichern'))),
            PopupMenuItem(value:'transparent',child:Text(_v670('Beyaz zemini kaldır','Remove white background','Weißen Hintergrund entfernen'))),
            if(_count>1)PopupMenuItem(value:'duplicate',child:Text(_v670('Diğer sayfalara uygula','Apply to other pages','Auf andere Seiten anwenden'))),
          ]),
          const Icon(Icons.opacity,size:20),
          Expanded(child:Slider(min:.1,max:1,value:_n(selected,'opacityV671',1).clamp(.1,1.0).toDouble(),onChangeStart:(_)=>_checkpoint(),onChanged:_blocked?null:(v)=>setState(()=>selected['opacityV671']=v))),
        ])),
        if(selected['kind']!='ocrReplace') Row(children:[
          _action(Icons.rotate_right,'360° döndür',_blocked?null:()=>setState(()=>_rotateMode=!_rotateMode)),
          Expanded(child:_rotateMode?Slider(
            key:const ValueKey('v49-angle-slider'),min:-180,max:180,
            value:((_n(selected,'angle',0)+180)%360)-180,
            divisions:360,label:'${_n(selected,'angle',0).round()}°',
            onChangeStart:_blocked?null:(_)=>_checkpoint(),
            onChanged:_blocked?null:(v)=>setState(()=>selected['angle']=v)):
            Slider(min:selected['kind']=='text'?0.012:0.06,max:selected['kind']=='text'?0.12:0.95,
              value:_n(selected,'scale',.035).clamp(selected['kind']=='text'?0.012:0.06,selected['kind']=='text'?0.12:0.95).toDouble(),
              onChangeStart:_blocked?null:(_)=>_checkpoint(),
              onChanged:_blocked?null:(v)=>setState(()=>selected['scale']=v))),
          if(_rotateMode)...[
            _UiText('${(_n(selected,'angle',0)%360).round()}°'),
            _action(Icons.restart_alt,'Sıfırla',_blocked?null:(){_checkpoint();setState(()=>selected['angle']=0.0);}),
          ],
          if(selected['kind']=='text')_action(Icons.edit,'Metni değiştir',_blocked?null:()=>_text(existing:selected)),
          if(selected['kind']=='text')PopupMenuButton<int>(tooltip:_ui('Renk'),enabled:!_blocked,icon:const Icon(Icons.palette_outlined),
            onSelected:(c){_checkpoint();setState(()=>selected['color']=c);},
            itemBuilder:(_)=>[for(final c in [0x111111,0xC62828,0x1565C0,0x2E7D32])
              PopupMenuItem(value:c,child:Icon(Icons.circle,color:Color(0xff000000|c)))]),
          _action(Icons.delete_outline,'Kaldır',_blocked?null:(){_checkpoint();setState((){_entries.removeWhere((v)=>identical(v,selected));_selected=null;});}),
        ])else Row(children:[
          Expanded(child:TextButton.icon(onPressed:_blocked?null:()=>_editOcr(selected,existing:selected),
            icon:const Icon(Icons.edit),label:const _UiText('Seçili OCR satırını düzenle'))),
          _action(Icons.delete_outline,'Kaldır',_blocked?null:(){_checkpoint();setState((){_entries.removeWhere((v)=>identical(v,selected));_selected=null;});}),
        ]),
      ]),
      if(_working)const LinearProgressIndicator(),
      if(_error!=null||widget.error.isNotEmpty) Padding(padding:const EdgeInsets.symmetric(horizontal:12),child:
        _UiText(_error??widget.error,maxLines:3,overflow:TextOverflow.ellipsis,style:TextStyle(color:theme.colorScheme.error))),
      SafeArea(top:false,child:Padding(padding:const EdgeInsets.fromLTRB(12,2,12,10),child:Column(mainAxisSize:MainAxisSize.min,children:[
        if(_signOnly) const _UiText('El yazısı imza görselidir; sertifikalı dijital imza değildir.',style:TextStyle(fontSize:11)),
        SizedBox(width:double.infinity,child:FilledButton.icon(
          key:const ValueKey('v48-canvas-save'),onPressed:_blocked||_entries.isEmpty?null:widget.save,
          icon:const Icon(Icons.save_outlined),label:const _UiText('PDF olarak kaydet'))),
      ]))),
    ]);
  }
}

class _PdfMarkV53 extends CustomPainter {
  final List<Map<String,dynamic>> marks;
  _PdfMarkV53(this.marks);
  @override
  void paint(Canvas canvas,Size size){
    for(final mark in marks){
      final points=(mark['points'] as List).map((p)=>Offset(
        (p[0] as num).toDouble()*size.width,(p[1] as num).toDouble()*size.height)).toList();
      if(points.length<2)continue;
      final paint=Paint()..color=Color(0xff000000|(mark['color'] as int))
        ..strokeWidth=size.width*((mark['stroke'] as num?)?.toDouble()??.003).clamp(.001,.02).toDouble()..style=PaintingStyle.stroke
        ..strokeCap=StrokeCap.round..strokeJoin=StrokeJoin.round;
      if(mark['kind']=='ink'){
        final path=Path()..moveTo(points.first.dx,points.first.dy);
        for(final point in points.skip(1))path.lineTo(point.dx,point.dy);
        canvas.drawPath(path,paint);
      }else{
        if(mark['kind']=='highlight'){paint.style=PaintingStyle.fill;paint.color=paint.color.withValues(alpha:.28);}
        canvas.drawRect(Rect.fromPoints(points.first,points.last),paint);
      }
    }
  }
  @override
  bool shouldRepaint(covariant _PdfMarkV53 oldDelegate)=>true;
}

/// Encoded page cache owned by one preview snapshot. No disk writes.
class PdfPreviewCacheV719 {
  PdfPreviewCacheV719(this.load,{this.maxPages=3,this.maxBytes=8*1024*1024});
  final Future<Uint8List?> Function(int) load;
  final int maxPages,maxBytes;
  final _pages=<int,Uint8List>{};
  final _pending=<int,Future<Uint8List?>>{};
  bool _closed=false,_warming=false;
  int _bytes=0,_target=-1,_count=0,_generation=0;
  Uint8List? peek(int page){
    final value=_pages.remove(page);
    if(value!=null)_pages[page]=value;
    return value;
  }
  Future<Uint8List?> get(int page){
    if(_closed)return Future.value(null);
    final hit=peek(page);if(hit!=null)return Future.value(hit);
    final pending=_pending[page];if(pending!=null)return pending;
    if(_pending.length>=4)return Future.value(null);
    final future=Future<Uint8List?>.sync(()=>load(page)).then<Uint8List?>((data){
      if(_closed||data==null||data.isEmpty)return null;
      if(data.lengthInBytes<=maxBytes){
        final old=_pages.remove(page);_bytes-=old?.lengthInBytes??0;
        _pages[page]=data;_bytes+=data.lengthInBytes;
        while(_pages.length>maxPages||_bytes>maxBytes){_bytes-=_pages.remove(_pages.keys.first)!.lengthInBytes;}
      }
      return data;
    },onError:(Object error,StackTrace stack)=>null).whenComplete((){_pending.remove(page);});
    _pending[page]=future;return future;
  }
  void warm(int page,int count){
    if(_closed)return;
    _target=page;_count=count;_generation++;
    if(_warming)return;
    _warming=true;
    unawaited(_warmLoop());
  }
  Future<void> _warmLoop()async{
    try{
      while(!_closed){
        final generation=_generation,target=_target,count=_count;
        for(final index in [target+1,target-1]){
          if(_closed||generation!=_generation)break;
          if(index>=0&&index<count)await get(index);
        }
        if(generation==_generation)break;
      }
    }finally{_warming=false;}
  }
  void close(){_closed=true;_generation++;_pages.clear();_pending.clear();_bytes=0;}
}

/// File preview: prepare only the current page and bounded adjacent pages.
class _WorkspacePreviewV48 extends StatefulWidget {
  final MethodChannel channel;
  final String path;
  final bool pdf,image;
  final double previewHeight;
  final bool expand,comparisonTopV697;
  const _WorkspacePreviewV48({super.key,required this.channel,required this.path,required this.pdf,required this.image,this.previewHeight=250,this.expand=false,this.comparisonTopV697=false});
  @override
  State<_WorkspacePreviewV48> createState()=>_WorkspacePreviewV48State();
}
class _WorkspacePreviewV48State extends State<_WorkspacePreviewV48>{
  int _count=0,_page=0;
  Future<Uint8List?>? _pageFuture;
  final TransformationController _previewZoomV718=TransformationController();
  PdfPreviewCacheV719? _cache;
  int _generation=0;
  @override void dispose(){_cache?.close();_previewZoomV718.dispose();super.dispose();}
  @override void didUpdateWidget(covariant _WorkspacePreviewV48 oldWidget){
    super.didUpdateWidget(oldWidget);
    if(oldWidget.path!=widget.path||oldWidget.pdf!=widget.pdf||oldWidget.channel!=widget.channel){
      _generation++;_cache?.close();_cache=null;_count=0;_page=0;_pageFuture=null;
      if(widget.pdf)_init();
    }
  }
  @override
  void initState(){super.initState();if(widget.pdf)_init();}
  Future<void> _init()async{
    final generation=++_generation,path=widget.path,channel=widget.channel;
    _cache=PdfPreviewCacheV719((page)=>channel.invokeMethod<Uint8List>('pdfReaderPage',{'path':path,'page':page,'maxSide':1000}));
    try{
      final count=await widget.channel.invokeMethod<int>('pdfReaderInfo',{'path':widget.path});
      if(!mounted||generation!=_generation)return;
      setState(()=>_count=(count??0)>0?count!:-1);
      if(_count>0&&mounted)_load(0);
    }catch(_){if(mounted&&generation==_generation)setState(()=>_count=-1);}
  }
  void _load(int page){
    final cache=_cache;if(cache==null)return;
    _previewZoomV718.value=Matrix4.identity();
    final generation=_generation;
    final future=cache.get(page);
    setState((){_page=page;_pageFuture=future;});
    unawaited(future.then((data){if(mounted&&generation==_generation&&_page==page&&data!=null)cache.warm(page,_count);}));
  }
  @override
  Widget build(BuildContext context){
    final preview=ColoredBox(color:Theme.of(context).colorScheme.surfaceContainerHighest,child:Align(alignment:widget.comparisonTopV697?Alignment.topCenter:Alignment.center,
      child:PdfSwipePageV718(key:ValueKey('preview-page/$_page'),controller:_previewZoomV718,
        onStep:(delta){final next=_page+delta;if(widget.pdf&&next>=0&&next<_count)_load(next);},
        child:widget.image?Image.file(File(widget.path),fit:BoxFit.contain,alignment:widget.comparisonTopV697?Alignment.topCenter:Alignment.center,cacheWidth:1600,
          errorBuilder:(_,__,___)=>const Icon(Icons.broken_image_outlined,size:40)):
          !widget.pdf?const Icon(Icons.description_outlined,size:60):
          _count<0?const _UiText('Önizleme kullanılamıyor.'):
          FutureBuilder<Uint8List?>(future:_pageFuture,builder:(ctx,snap){
            final cached=_cache?.peek(_page);
            final bytes=cached??(snap.connectionState==ConnectionState.done?snap.data:null);
            if(bytes!=null&&bytes.isNotEmpty)return Image.memory(bytes,fit:BoxFit.contain,alignment:widget.comparisonTopV697?Alignment.topCenter:Alignment.center);
            if(snap.hasError||snap.connectionState==ConnectionState.done)return Center(child:TextButton(onPressed:()=>_load(_page),child:const _UiText('Tekrar dene')));
            return const Center(child:CircularProgressIndicator());
          }))));
    return Card(margin:widget.comparisonTopV697?EdgeInsets.zero:null,clipBehavior:Clip.antiAlias,child:Column(children:[
      if(widget.expand)Expanded(child:preview)else SizedBox(height:widget.previewHeight,child:preview),
      if(widget.pdf&&_count>0)Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
        IconButton(tooltip:_ui('Önceki sayfa'),onPressed:_page>0?()=>_load(_page-1):null,icon:const Icon(Icons.chevron_left)),
        Flexible(child:_UiText('Sayfa ${_page+1} / $_count',maxLines:1,overflow:TextOverflow.ellipsis)),
        IconButton(tooltip:_ui('Sonraki sayfa'),onPressed:_page+1<_count?()=>_load(_page+1):null,icon:const Icon(Icons.chevron_right)),
      ])
    ]));
  }
}

/// Live crop handles modify the same four percentages used by the PDF writer.
class _CropPreviewV48 extends StatelessWidget {
  final Uint8List bytes;
  final Map<String,dynamic> values;
  final bool disabled;
  final void Function(Map<String,int>) onChange;
  final double height;
  const _CropPreviewV48({required this.bytes,required this.values,required this.disabled,required this.onChange,this.height=280});
  int _value(String key)=>(values[key] as int? ?? 0).clamp(0,45).toInt();
  @override
  Widget build(BuildContext context){
    final data=ByteData.sublistView(bytes);
    if(bytes.length<24)return Image.memory(bytes,fit:BoxFit.contain);
    final rawW=data.getUint32(16),rawH=data.getUint32(20);
    if(rawW==0||rawH==0)return Image.memory(bytes,fit:BoxFit.contain);
    final ratio=rawW/rawH;
    return SizedBox(height:height,child:LayoutBuilder(builder:(ctx,box){
      final w=math.min(math.max(1.0,box.maxWidth-30),math.max(1.0,box.maxHeight-30)*ratio),h=w/ratio;
      final left=w*_value('left')/100,top=h*_value('top')/100;
      final right=w*(100-_value('right'))/100,bottom=h*(100-_value('bottom'))/100;
      Widget shade(double x,double y,double width,double height)=>Positioned(
        left:x,top:y,width:width,height:height,child:const ColoredBox(color:Color(0x70000000)));
      Widget handle(bool isLeft,bool isTop){
        final keyX=isLeft?'left':'right',keyY=isTop?'top':'bottom';
        return Positioned(left:(isLeft?left:right)-14,top:(isTop?top:bottom)-14,width:28,height:28,
          child:GestureDetector(
            key:ValueKey('crop-$keyX-$keyY'),behavior:HitTestBehavior.opaque,
            onPanUpdate:disabled?null:(d){
              final local=(ctx.findRenderObject() as RenderBox).globalToLocal(d.globalPosition);
              final px=local.dx-(box.maxWidth-w)/2;
              final py=local.dy-(box.maxHeight-h)/2;
              final nx=(isLeft?px/w*100:(1-px/w)*100).clamp(0.0,45.0);
              final ny=(isTop?py/h*100:(1-py/h)*100).clamp(0.0,45.0);
              onChange({keyX:nx.round(),keyY:ny.round()});
            },
            child:Center(child:Container(width:17,height:17,decoration:BoxDecoration(
              color:Colors.white,shape:BoxShape.circle,border:Border.all(color:Colors.blueAccent,width:3))))));
      }
      return Center(child:SizedBox(width:w,height:h,child:Stack(clipBehavior:Clip.none,children:[
        Positioned.fill(child:Image.memory(bytes,fit:BoxFit.fill)),
        shade(0,0,w,top),shade(0,bottom,w,h-bottom),shade(0,top,left,bottom-top),shade(right,top,w-right,bottom-top),
        Positioned(left:left,top:top,width:right-left,height:bottom-top,
          child:IgnorePointer(child:DecoratedBox(decoration:BoxDecoration(border:Border.all(color:Colors.blueAccent,width:2))))),
        handle(true,true),handle(false,true),handle(false,false),handle(true,false),
      ])));
    }));
  }
}

/// Raised two-tone eraser and circular contact area; never written into the PDF.
class _EraserCursorV58 extends CustomPainter {
  const _EraserCursorV58(this.center,this.radius,{this.toolbar=false});
  final Offset? center; final double radius; final bool toolbar;
  @override void paint(Canvas canvas,Size size){
    final p=center;if(p==null)return;
    if(!toolbar){
      canvas.drawCircle(p,radius,Paint()..color=const Color(0x224e968c));
      canvas.drawCircle(p,radius,Paint()..color=const Color(0xff12695e)..style=PaintingStyle.stroke..strokeWidth=1.5);
    }
    canvas.save();canvas.translate(p.dx,p.dy-(toolbar?0:radius+14));canvas.rotate(-.53);
    final r=Rect.fromCenter(center:Offset.zero,width:toolbar?19:31,height:toolbar?12:19);
    canvas.drawRRect(RRect.fromRectAndRadius(r.shift(const Offset(2,3)),const Radius.circular(3)),Paint()..color=const Color(0x66343138));
    canvas.drawRRect(RRect.fromRectAndRadius(r,const Radius.circular(3)),Paint()..shader=const LinearGradient(colors:[Color(0xffffb1a7),Color(0xffd75a68)],begin:Alignment.topLeft,end:Alignment.bottomRight).createShader(r));
    final tip=Rect.fromLTRB(r.left,r.top,r.left+r.width*.38,r.bottom);
    canvas.drawRRect(RRect.fromRectAndRadius(tip,const Radius.circular(3)),Paint()..color=const Color(0xffe6f4f0));
    canvas.restore();
  }
  @override bool shouldRepaint(covariant _EraserCursorV58 old)=>old.center!=center||old.radius!=radius||old.toolbar!=toolbar;
}

/// Observe pointer motion without competing with InteractiveViewer's scale gesture.
/// A multi-touch sequence or an already magnified page never changes pages.
class PdfSwipePageV718 extends StatefulWidget {
  final TransformationController controller;
  final ValueChanged<int> onStep;
  final Widget child;
  const PdfSwipePageV718({super.key,required this.controller,required this.onStep,required this.child});
  @override State<PdfSwipePageV718> createState()=>_PdfSwipePageV718State();
}
class _PdfSwipePageV718State extends State<PdfSwipePageV718>{
  final Set<int> _pointers={};
  Offset? _start;
  bool _eligible=false;
  bool get _fit=>widget.controller.value.getMaxScaleOnAxis()<=1.01;
  @override Widget build(BuildContext context)=>Listener(
    behavior:HitTestBehavior.opaque,
    onPointerDown:(e){
      if(_pointers.isEmpty){_start=e.position;_eligible=_fit;}else{_eligible=false;}
      _pointers.add(e.pointer);
    },
    onPointerMove:(_){if(!_fit)_eligible=false;},
    onPointerCancel:(e){_pointers.remove(e.pointer);_eligible=false;if(_pointers.isEmpty)_start=null;},
    onPointerUp:(e){
      final start=_start;
      final eligible=_eligible&&_pointers.length==1&&_pointers.contains(e.pointer)&&_fit;
      _pointers.remove(e.pointer);
      if(_pointers.isNotEmpty)return;
      _start=null;_eligible=false;
      if(!eligible||start==null)return;
      final delta=e.position-start;
      if(delta.dx.abs()>=65&&delta.dx.abs()>delta.dy.abs()*1.5){
        widget.onStep(delta.dx<0?1:-1);
      }
    },
    child:InteractiveViewer(transformationController:widget.controller,minScale:1,maxScale:5,child:widget.child));
}

/// Render output pages on demand with a bounded, dialog-local cache.
class PdfOutputPreviewV718 extends StatefulWidget {
  final int count,initialPage;
  final Future<Uint8List?> Function(int) load;
  const PdfOutputPreviewV718({super.key,required this.count,required this.initialPage,required this.load});
  @override State<PdfOutputPreviewV718> createState()=>_PdfOutputPreviewV718State();
}
class _PdfOutputPreviewV718State extends State<PdfOutputPreviewV718>{
  final TransformationController _zoom=TransformationController();
  late int _page;
  Uint8List? _bytes;
  bool _loading=true;
  late final PdfPreviewCacheV719 _cache=PdfPreviewCacheV719(widget.load);
  @override void initState(){super.initState();_page=widget.initialPage.clamp(0,math.max(0,widget.count-1)).toInt();_load();}
  Future<void> _load()async{
    Uint8List? bytes;
    final page=_page;
    if(widget.count>0)bytes=await _cache.get(page);
    if(mounted&&page==_page){
      setState((){_bytes=bytes;_loading=false;});
      if(bytes!=null)_cache.warm(page,widget.count);
    }
  }
  void _go(int index){
    if(_loading||index<0||index>=widget.count)return;
    _zoom.value=Matrix4.identity();
    final cached=_cache.peek(index);
    setState((){_page=index;_bytes=cached;_loading=cached==null;});
    if(cached==null){_load();}else{_cache.warm(index,widget.count);}
  }
  @override void dispose(){_cache.close();_zoom.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>Dialog.fullscreen(child:Scaffold(
    appBar:AppBar(title:const _UiText('PDF çıktı önizlemesi'),leading:IconButton(icon:const Icon(Icons.close),onPressed:()=>Navigator.pop(context))),
    body:Column(children:[
      Expanded(child:ColoredBox(color:Theme.of(context).colorScheme.surfaceContainerHighest,child:
        _loading?const Center(child:CircularProgressIndicator()):_bytes==null||_bytes!.isEmpty?
        Center(child:Column(mainAxisSize:MainAxisSize.min,children:[const _UiText('Önizleme kullanılamıyor.'),TextButton(onPressed:()=>_go(_page),child:const _UiText('Tekrar dene'))])):
        PdfSwipePageV718(controller:_zoom,onStep:(delta)=>_go(_page+delta),child:SizedBox.expand(child:Image.memory(_bytes!,fit:BoxFit.contain))))),
      SafeArea(top:false,child:Row(mainAxisAlignment:MainAxisAlignment.spaceEvenly,children:[
        IconButton(tooltip:_ui('Önceki sayfa'),onPressed:!_loading&&_page>0?()=>_go(_page-1):null,icon:const Icon(Icons.chevron_left)),
        Text('${widget.count==0?0:_page+1} / ${widget.count}'),
        IconButton(tooltip:_ui('Sonraki sayfa'),onPressed:!_loading&&_page+1<widget.count?()=>_go(_page+1):null,icon:const Icon(Icons.chevron_right)),
        IconButton(tooltip:_ui('Yakınlaştırmayı sıfırla'),onPressed:()=>_zoom.value=Matrix4.identity(),icon:const Icon(Icons.fit_screen)),
      ])),
    ])));
}
