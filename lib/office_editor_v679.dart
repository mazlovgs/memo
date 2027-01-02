part of 'main.dart';

Widget officeEditorV692(ProcessedItem item,VoidCallback onExternal,{ValueChanged<Map<String,String>>? onCheckpointSavedV700})=>_OfficeEditorV679(item:item,onExternal:onExternal,onCheckpointSavedV700:onCheckpointSavedV700);

class _OfficeEditorV679 extends StatefulWidget {
  const _OfficeEditorV679({super.key,required this.item,required this.onExternal,this.draftModeV688=false,this.readOnlyPreview=false,this.onCheckpointSavedV700});
  final ProcessedItem item;
  final VoidCallback onExternal;
  final bool draftModeV688,readOnlyPreview;
  final ValueChanged<Map<String,String>>? onCheckpointSavedV700;
  @override State<_OfficeEditorV679> createState()=>_OfficeEditorV679State();
}
class _OfficeEditorV679State extends State<_OfficeEditorV679>{
  static const _channel=MethodChannel('tospik/saf_picker');
  final parts=<Map<String,dynamic>>[];
  final changes=<String,Map<String,String>>{};
  final undo=<Map<String,Map<String,String>>>[],redo=<Map<String,Map<String,String>>>[];
  final field=TextEditingController();
  final _cellEditFocus=FocusNode();
  final pendingStyle=<String,String>{};
  int page=0,visualPage=0;
  bool fitSheet=true,showFormHeadersV698=false;
  double? _sheetFitRatio;
  int _fitPage=-1;
  double? _richFitScale;
  int _richFitPage=-1;
  final _richTransform=TransformationController();
  final _sheetTransformV701=TransformationController();
  String? _revealCellV701;
  Offset? _swipeStart;
  Offset? _swipeEnd;
  bool _singlePointerSwipe=false;
  final Map<String,Uint8List> pageMedia=<String,Uint8List>{};
  int mediaRequest=0;
  bool mediaLoading=false;
  final Set<String> selectedCells=<String>{};
  String? selected,error;
  bool loading=true,saving=false,asking=false;
  String? _draftTokenV700;
  Future<void> _draftTailV700=Future<void>.value();
  bool _draftFailedV700=false,_draftWritingV700=false;
  String? _pendingDraftPayloadV700,_lastWrittenDraftPayloadV700;
  int _draftRevisionV700=0,_pendingDraftRevisionV700=0;
  // Only edits committed with Apply, including drawing edits and undo/redo.
  // Camera conversion drafts are transient; their source lifetime is not guaranteed.
  bool get _journalEnabledV700=>!widget.readOnlyPreview&&!widget.draftModeV688;
  Future<void> restoreDraftV700()async{
    if(!_journalEnabledV700)return;
    try{
      final record=await _channel.invokeMapMethod<String,String>('officeDraftV700',{'op':'open','sourcePath':widget.item.path});
      if(!mounted||record==null)return;
      _draftTokenV700=record['token'];final payload=record['payload']??'';if(payload.isEmpty)return;
      final decoded=jsonDecode(payload);if(decoded is! Map||decoded.length>50)throw const FormatException('Draft');
      final restored=<String,Map<String,String>>{};
      final validParts=<String>{for(final part in parts)part['part'] as String,
        for(final part in parts)for(final obj in (part['inlineObjects'] as List? ?? const []).whereType<Map>())if(obj['drawingPart'] is String)obj['drawingPart'] as String};
      for(final entry in decoded.entries){
        if(entry.key is! String||!validParts.contains(entry.key)||entry.value is! Map||(entry.value as Map).length>16000)throw const FormatException('Draft');
        final values=<String,String>{};for(final e in (entry.value as Map).entries){if(e.key is! String||e.value is! String||(e.value as String).length>8000)throw const FormatException('Draft');values[e.key as String]=e.value as String;}
        if((entry.key as String).startsWith('xl/drawings/')){
          for(final e in values.entries){if(!RegExp(r'^rId[1-9][0-9]*$').hasMatch(e.key))throw const FormatException('Draft drawing');if(e.value=='delete')continue;
            final fields=e.value.split(',');if(fields.length!=7&&fields.length!=11)throw const FormatException('Draft drawing');
            if(int.tryParse(fields[0])==null||int.tryParse(fields[1])==null||int.tryParse(fields[6])==null||fields.sublist(2,6).any((v)=>double.tryParse(v)?.isFinite!=true)||fields.skip(7).any((v)=>int.tryParse(v)==null))throw const FormatException('Draft drawing');
          }
        }
        if(values.isNotEmpty)restored[entry.key as String]=values;
      }
      if(restored.isEmpty)return;
      // Do not silently overwrite the currently open document or automatically save recovered edits.
      final yes=await showDialog<bool>(context:context,barrierDismissible:false,builder:(ctx)=>AlertDialog(
        title:Text(tr('Kaydedilmemiş düzenleme bulundu','Unsaved edits found','Ungespeicherte Änderungen gefunden')),
        content:Text(tr('Bu belgedeki son onaylanmış düzenlemeleri geri yükleyebilirsiniz. Orijinal dosya değişmedi.','Restore the last applied edits. The original file is unchanged.','Letzte bestätigte Änderungen wiederherstellen. Die Originaldatei ist unverändert.')),
        actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:Text(tr('Sil','Discard','Verwerfen'))),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(tr('Kurtar','Restore','Wiederherstellen')))]));
      if(!mounted)return;
      if(yes==true){_lastWrittenDraftPayloadV700=payload;setState(()=>changes.addAll(restored));}else if(yes==false){await clearDraftV700();}
      else{_draftTokenV700=null;setState(()=>_draftFailedV700=true);}
    }catch(_){if(mounted)setState(()=>_draftFailedV700=true);}
  }
  void checkpointV700(){
    final token=_draftTokenV700;if(!_journalEnabledV700||token==null)return;
    final revision=++_draftRevisionV700;
    // Bound serialized snapshots before enqueueing; keep the latest only.
    var chars=0;for(final entry in changes.entries){chars+=entry.key.length;for(final e in entry.value.entries){chars+=e.key.length+e.value.length+16;if(chars>2*1024*1024)break;}if(chars>2*1024*1024)break;}
    if(chars>2*1024*1024){_pendingDraftPayloadV700=null;if(mounted)setState(()=>_draftFailedV700=true);return;}
    final payload=jsonEncode(changes);
    if(payload.length>2*1024*1024){_pendingDraftPayloadV700=null;if(mounted)setState(()=>_draftFailedV700=true);return;}
    _pendingDraftPayloadV700=payload;_pendingDraftRevisionV700=revision;
    if(_draftWritingV700)return;
    _draftWritingV700=true;final source=widget.item.path;
    _draftTailV700=()async{
      try{
        while(_pendingDraftPayloadV700!=null){
          final payload=_pendingDraftPayloadV700!,writtenRevision=_pendingDraftRevisionV700;_pendingDraftPayloadV700=null;
          try{
            await _channel.invokeMethod<void>('officeDraftV700',{'op':'write','sourcePath':source,'token':token,'payload':payload});
            _lastWrittenDraftPayloadV700=payload;
            if(mounted&&writtenRevision==_draftRevisionV700&&_draftFailedV700)setState(()=>_draftFailedV700=false);
          }catch(_){if(mounted&&writtenRevision==_draftRevisionV700&&!_draftFailedV700)setState(()=>_draftFailedV700=true);}
        }
      }finally{_draftWritingV700=false;if(mounted)setState((){});}
    }();
  }
  Future<void> clearDraftV700()async{
    await _draftTailV700;final token=_draftTokenV700;if(token==null)return;
    final cleared=await _channel.invokeMethod<bool>('officeDraftV700',{'op':'clear','sourcePath':widget.item.path,'token':token});
    if(cleared!=true)throw StateError('Draft changed');
    _lastWrittenDraftPayloadV700=null;
  }

  String tr(String a,String b,String c)=>_v670(a,b,c);
  Map<String,Map<String,String>> copy()=>{for(final e in changes.entries)e.key:Map<String,String>.from(e.value)};
  void remember(){undo.add(copy());if(undo.length>60)undo.removeAt(0);redo.clear();}
  Map<String,dynamic> get part=>parts[page];
  String get path=>part['part'] as String;
  Map<String,String> get values=>{for(final e in (part['items'] as List).cast<Map>()) e['id'] as String:e['text'] as String,for(final e in (changes[path]??const <String,String>{}).entries)if(!e.key.contains('@'))e.key:e.value};
  Map<String,dynamic>? imageSelectionV696;
  Offset _imageDragV696=Offset.zero;
  List<Map> get inlineObjectsV691{
    final result=<Map>[];
    for(final original in (part['inlineObjects'] as List? ?? const []).whereType<Map>()){
      final obj=Map<String,dynamic>.from(original);
      final edit=changes[obj['drawingPart']]?[obj['id']];
      if(edit=='delete')continue;
      if(edit!=null){
        final v=edit.split(',');
        if(v.length==7||v.length==11){
          obj.remove('endRow');obj.remove('endCol');
          obj.addAll({'row':int.parse(v[0]),'col':int.parse(v[1]),'dx':double.parse(v[2]),'dy':double.parse(v[3]),'w':double.parse(v[4]),'h':double.parse(v[5]),'rotation':int.parse(v[6])});
          if(v.length==11)obj['cropV700']=v.skip(7).map(int.parse).toList();
        }
      }
      result.add(obj);
    }
    return result;
  }
  void editImageV696({int dr=0,int dc=0,double scale=1,int turn=0,bool remove=false,(int,int,double,double)? position,List<int>? cropV700}){
    final obj=imageSelectionV696;if(obj==null||saving)return;
    if(obj['pictureV705']==true){editSlidePictureV705(delta:Offset((dc*(obj['slideWidthV705'] as num)*.025).toDouble(),(dr*(obj['slideHeightV705'] as num)*.025).toDouble()),scale:scale,turn:turn,remove:remove,crop:cropV700);return;}
    final row=position?.$1??((obj['row'] as num).toInt()+dr).clamp(0,2999).toInt(),col=position?.$2??((obj['col'] as num).toInt()+dc).clamp(0,199).toInt();
    final w=((obj['w'] as num)*scale).clamp(1,4000).toDouble(),h=((obj['h'] as num)*scale).clamp(1,4000).toDouble();
    final rot=(((obj['rotation'] as num?)?.round()??0)+turn)%360;
    final crop=cropV700??imageCropV700(obj);
    final previous=changes[obj['drawingPart']]?[obj['id']];
    final includeCrop=cropV700!=null||(previous?.split(',').length==11);
    final dx=position?.$3??(dr==0&&dc==0?(obj['dx'] as num).toDouble():0.0),dy=position?.$4??(dr==0&&dc==0?(obj['dy'] as num).toDouble():0.0);
    setState((){
      _imageDragV696=Offset.zero;remember();changes.putIfAbsent(obj['drawingPart'] as String,()=>{})[obj['id'] as String]=remove?'delete':'$row,$col,$dx,$dy,$w,$h,$rot${includeCrop?',${crop.join(',')}':''}';
      imageSelectionV696=remove?null:{...obj,'row':row,'col':col,'w':w,'h':h,'dx':dx,'dy':dy,'rotation':rot,'cropV700':crop};
    });checkpointV700();
  }
  // Coordinates are in slide points, not screen pixels. Both the unrotated
  // extent and rotated visible bounds stay inside the slide.
  void editSlidePictureV705({Offset delta=Offset.zero,double scale=1,int turn=0,bool remove=false,List<int>? crop}){
    final obj=imageSelectionV696;if(obj==null||obj['pictureV705']!=true||saving||widget.readOnlyPreview)return;
    final pw=(obj['slideWidthV705'] as num).toDouble(),ph=(obj['slideHeightV705'] as num).toDouble();
    final oldW=(obj['w'] as num).toDouble(),oldH=(obj['h'] as num).toDouble();
    final oldX=(obj['x'] as num).toDouble(),oldY=(obj['y'] as num).toDouble();
    final rot=(((obj['rotation'] as num?)?.round()??0)+turn)%360;
    var w=math.max(1.0,oldW*scale),h=math.max(1.0,oldH*scale);
    final a=rot*math.pi/180,c=math.cos(a).abs(),si=math.sin(a).abs();
    final maxW=math.max(w,w*c+h*si),maxH=math.max(h,w*si+h*c);
    final fit=math.min(1.0,math.min(math.min(pw/maxW,ph/maxH),math.sqrt(pw*ph*.715/(w*h))));
    w*=fit;h*=fit;if(w<1||h<1)return;
    final bx=math.max(w,w*c+h*si)/2,by=math.max(h,w*si+h*c)/2;
    final x=(oldX+oldW/2+delta.dx).clamp(bx,math.max(bx,pw-bx)).toDouble()-w/2;
    final y=(oldY+oldH/2+delta.dy).clamp(by,math.max(by,ph-by)).toDouble()-h/2;
    final margins=crop??imageCropV700(obj);
    final safeX=math.max(0.0,x),safeY=math.max(0.0,y);
    setState((){
      remember();_imageDragV696=Offset.zero;
      changes.putIfAbsent(path,()=>{})['${obj['id']}@pictureV705']=remove?'delete':'$safeX,$safeY,$w,$h,$rot,${margins.join(',')}';
      imageSelectionV696=remove?null:{...obj,'x':safeX,'y':safeY,'w':w,'h':h,'rotation':rot,'cropV700':margins};
    });checkpointV700();
  }
  List<Map> slideObjectsV705(Map data){
    final result=<Map>[];
    for(final original in (data['objects'] as List).whereType<Map>()){
      if(original['pictureV705']!=true){result.add(original);continue;}
      final edit=changes[path]?['${original['id']}@pictureV705'];
      if(edit=='delete')continue;
      if(edit==null){result.add(original);continue;}
      final v=edit.split(',');
      if(v.length!=9){result.add(original);continue;}
      final coords=v.take(4).map(double.tryParse).toList(),rot=int.tryParse(v[4]),crop=v.skip(5).map(int.tryParse).toList();
      if(coords.any((x)=>x==null||!x.isFinite)||rot==null||rot<0||rot>=360||crop.any((x)=>x==null||x<0||x>90000)||coords[0]! < 0||coords[1]! < 0||coords[2]! < 1||coords[3]! < 1){result.add(original);continue;}
      final pw=(original['slideWidthV705'] as num).toDouble(),ph=(original['slideHeightV705'] as num).toDouble();
      if(coords[0]!+coords[2]!>pw+.01||coords[1]!+coords[3]!>ph+.01||crop[0]!+crop[2]!>95000||crop[1]!+crop[3]!>95000){result.add(original);continue;}
      result.add({...original,'x':coords[0]!,'y':coords[1]!,'w':coords[2]!,'h':coords[3]!,'rotation':rot,'cropV700':crop.cast<int>()});
    }
    return result;
  }
  Widget richPictureV705(Map obj,double scale){
    final canEdit=obj['pictureV705']==true&&!widget.readOnlyPreview;
    final active=canEdit&&imageSelectionV696?['pictureV705']==true&&imageSelectionV696?['id']==obj['id'];
    final bytes=pageMedia[obj['mediaPath']];
    final image=Transform.rotate(angle:((obj['rotation'] as num?)?.toDouble()??0)*math.pi/180,child:Container(
      decoration:BoxDecoration(border:Border.all(color:active?Theme.of(context).colorScheme.primary:Colors.transparent,width:active?2:0)),
      child:bytes!=null?croppedPictureV700(bytes,imageCropV700(obj)):Center(child:mediaLoading?const SizedBox(width:16,height:16,child:CircularProgressIndicator(strokeWidth:2)):const Icon(Icons.image_not_supported_outlined))));
    if(!canEdit)return IgnorePointer(child:image);
    return GestureDetector(behavior:HitTestBehavior.opaque,
      onTap:saving?null:(){FocusManager.instance.primaryFocus?.unfocus();setState((){selected=null;pendingStyle.clear();selectedCells.clear();_imageDragV696=Offset.zero;imageSelectionV696=Map<String,dynamic>.from(obj);});},
      onPanStart:active&&!saving?(_)=>setState(()=>_imageDragV696=Offset.zero):null,
      onPanUpdate:active&&!saving?(d)=>setState(()=>_imageDragV696+=d.delta):null,
      onPanCancel:active?()=>setState(()=>_imageDragV696=Offset.zero):null,
      onPanEnd:active&&!saving?(_)=>editSlidePictureV705(delta:_imageDragV696/scale):null,
      child:Transform.translate(offset:active?_imageDragV696:Offset.zero,child:image));
  }
  List<int> imageCropV700(Map obj){
    final raw=obj['cropV700'];if(raw is! List||raw.length!=4)return [0,0,0,0];
    final v=raw.map((e)=>e is num?e.toInt().clamp(0,90000).toInt():0).toList();
    if(v[0]+v[2]>95000||v[1]+v[3]>95000)return [0,0,0,0];return v;
  }
  Widget croppedPictureV700(Uint8List bytes,List<int> crop){
    final l=crop[0]/100000,t=crop[1]/100000,r=crop[2]/100000,b=crop[3]/100000;
    if(l+t+r+b==0)return Image.memory(bytes,fit:BoxFit.fill,errorBuilder:(_,__,___)=>const Icon(Icons.broken_image_outlined));
    return LayoutBuilder(builder:(_,c){
      final w=c.maxWidth/(1-l-r),h=c.maxHeight/(1-t-b);
      return ClipRect(child:Stack(clipBehavior:Clip.hardEdge,children:[Positioned(left:-l*w,top:-t*h,width:w,height:h,child:Image.memory(bytes,fit:BoxFit.fill,errorBuilder:(_,__,___)=>const Icon(Icons.broken_image_outlined)))]));
    });
  }
  Future<void> cropPictureV700()async{
    final obj=imageSelectionV696;if(obj==null||saving)return;
    final current=imageCropV700(obj),draft=List<int>.from(current);
    final result=await showDialog<List<int>>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,update){
      final bytes=pageMedia[obj['mediaPath']];
      final names=[tr('Sol','Left','Links'),tr('Üst','Top','Oben'),tr('Sağ','Right','Rechts'),tr('Alt','Bottom','Unten')];
      return AlertDialog(title:Text(tr('Görseli kırp','Crop image','Bild zuschneiden')),content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
        if(bytes!=null)SizedBox(height:120,width:180,child:croppedPictureV700(bytes,draft)),
        for(var i=0;i<4;i++)...[
          Text('${names[i]}: ${(draft[i]/1000).toStringAsFixed(1)}%'),
          Slider(value:draft[i].toDouble(),max:math.min(90000,95000-draft[(i+2)%4]).toDouble(),onChanged:(v)=>update(()=>draft[i]=v.round())),
        ],
        TextButton(onPressed:()=>update(()=>draft.fillRange(0,4,0)),child:Text(tr('Kırpmayı sıfırla','Reset crop','Zuschnitt zurücksetzen'))),
      ])),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:Text(tr('İptal','Cancel','Abbrechen'))),FilledButton(onPressed:()=>Navigator.pop(ctx,List<int>.from(draft)),child:Text(tr('Uygula','Apply','Anwenden')))]);
    }));
    if(mounted&&result!=null&&imageSelectionV696==obj&&!listEquals(result,current))editImageV696(cropV700:result);
  }
  Widget imageToolsV696()=>Wrap(alignment:WrapAlignment.center,children:[
    TextButton.icon(onPressed:saving?null:()=>editImageV696(dc:-1),icon:const Icon(Icons.arrow_back),label:Text(tr('Sol','Left','Links'))),
    TextButton.icon(onPressed:saving?null:()=>editImageV696(dc:1),icon:const Icon(Icons.arrow_forward),label:Text(tr('Sağ','Right','Rechts'))),
    TextButton.icon(onPressed:saving?null:()=>editImageV696(dr:-1),icon:const Icon(Icons.arrow_upward),label:Text(tr('Yukarı','Up','Hoch'))),
    TextButton.icon(onPressed:saving?null:()=>editImageV696(dr:1),icon:const Icon(Icons.arrow_downward),label:Text(tr('Aşağı','Down','Runter'))),
    TextButton.icon(onPressed:saving?null:()=>editImageV696(scale:.9),icon:const Icon(Icons.remove),label:Text(tr('Küçült','Shrink','Kleiner'))),
    TextButton.icon(onPressed:saving?null:()=>editImageV696(scale:1.1),icon:const Icon(Icons.add),label:Text(tr('Büyüt','Enlarge','Größer'))),
    TextButton.icon(onPressed:saving?null:()=>editImageV696(turn:90),icon:const Icon(Icons.rotate_right),label:Text(tr('Döndür','Rotate','Drehen'))),
    TextButton.icon(onPressed:saving?null:cropPictureV700,icon:const Icon(Icons.crop),label:Text(tr('Kırp','Crop','Zuschneiden'))),
    TextButton.icon(onPressed:saving?null:()=>editImageV696(remove:true),icon:const Icon(Icons.delete_outline),label:Text(tr('Görseli sil','Delete image','Bild löschen'))),
    TextButton.icon(onPressed:()=>setState(()=>imageSelectionV696=null),icon:const Icon(Icons.check),label:Text(tr('Bitti','Done','Fertig'))),
  ]);
  static const _styleKeysV691=['font','size','color','bold','italic','underline','alignment'];
  Map? richTextObject(String id){
    if(parts.isEmpty||richPagesV688.isEmpty)return null;
    final p=richPagesV688[visualPage.clamp(0,richPagesV688.length-1).toInt()];
    for(final o in (p['objects'] as List).whereType<Map>()){if(o['kind']=='text'&&o['id']==id)return o;}return null;
  }
  Map? formatObject(String id){
    if(part['sheet']!=true)return richTextObject(id);
    if(part['sourceView']==true)return null;
    final items=(part['items'] as List? ?? const []).whereType<Map>();
    final styles=(part['styles'] as List? ?? const []).whereType<Map>().toList();
    final cell=items.where((x)=>x['id']==id).firstOrNull;
    final index=(cell?['style'] as num?)?.toInt();
    final style=index!=null&&index>=0&&index<styles.length?styles[index]:const <String,dynamic>{};
    String rgb(Object? x,String fallback){final v=x?.toString()??fallback;return v.length==8?v.substring(2):v;}
    final align=style['align']?.toString()??'left';
    return {'id':id,'font':style['font']??'Arial','size':style['size']??'11','color':rgb(style['color'],'000000'),'fill':rgb(style['fill'],'FFFFFF'),'bold':style['bold']==true,'italic':style['italic']==true,'underline':style['underline']==true,'alignment':align=='justify'?'both':(['left','center','right','both'].contains(align)?align:'left'),'wrap':style['wrap']!=false,'borders':(style['borders'] as int? ?? 0)&15};
  }
  String storedStyle(Map obj,String key)=>changes[path]?['${obj['id']}@$key']??obj[key]?.toString()??(key=='font'?'Arial':key=='size'?'11':key=='color'?'000000':key=='alignment'?'left':'false');
  String activeStyle(Map obj,String key)=>selected==obj['id']?pendingStyle[key]??storedStyle(obj,key):storedStyle(obj,key);
  @override void initState(){super.initState();load();}
  Future<void> load()async{
    try{
      final result=await _channel.invokeListMethod<Map>('officePreviewV679',{'sourcePath':widget.item.path});
      if(!mounted)return;
      setState((){parts.addAll((result??[]).map((e)=>Map<String,dynamic>.from(e)));if(parts.isEmpty)error=tr('Düzenlenebilir içerik yok','No editable content','Kein bearbeitbarer Inhalt');});
      if(parts.isNotEmpty)await restoreDraftV700();
      if(!mounted)return;setState(()=>loading=false);await loadMedia();
    }catch(e){if(mounted)setState((){loading=false;error=_errorV664(e);});}
  }
  void retryLoadV719(){
    if(loading||saving||changes.isNotEmpty)return;
    setState((){loading=true;error=null;parts.clear();page=0;visualPage=0;pageMedia.clear();});
    load();
  }
  Future<void> loadMedia()async{
    final token=++mediaRequest;
    if(!mounted||parts.isEmpty)return;
    setState((){pageMedia.clear();mediaLoading=richPagesV688.isNotEmpty||inlineObjectsV691.isNotEmpty;});
    if(!mediaLoading)return;
    try{
      final result=await _channel.invokeMapMethod<String,Uint8List>('officeMediaPageV689',{'sourcePath':widget.item.path,'page':visualPage,'part':page});
      if(mounted&&token==mediaRequest)setState((){pageMedia.addAll(result??{});mediaLoading=false;});
    }catch(_){if(mounted&&token==mediaRequest)setState(()=>mediaLoading=false);}
  }
  void pick(String id){
    if(widget.readOnlyPreview||saving||asking||loading)return;
    if(part['sourceView']==true||(part['locked'] as List? ?? const []).contains(id))return;
    final obj=formatObject(id);
    setState((){imageSelectionV696=null;selected=id;field.text=values[id]??'';pendingStyle.clear();if(obj!=null){for(final key in [..._styleKeysV691,if(part['sheet']==true)...['fill','wrap','borders']]){pendingStyle[key]=storedStyle(obj,key);}}});
  }
  void apply(){
    if(selected==null||widget.readOnlyPreview)return;
    final id=selected!,value=field.text,obj=formatObject(id);
    final edits=<String,String>{};
    if(values[id]!=value)edits[id]=value;
    if(obj!=null){for(final e in pendingStyle.entries){if(storedStyle(obj,e.key)!=e.value)edits['$id@${e.key}']=e.value;}}
    FocusManager.instance.primaryFocus?.unfocus();
    setState((){if(edits.isNotEmpty){remember();changes.putIfAbsent(path,()=>{}).addAll(edits);}selected=null;pendingStyle.clear();});if(edits.isNotEmpty)checkpointV700();
  }
  void closeSelection(){FocusManager.instance.primaryFocus?.unfocus();setState((){imageSelectionV696=null;selected=null;pendingStyle.clear();});}
  void formatV691(String key,String value){if(selected!=null&&pendingStyle.isNotEmpty)setState(()=>pendingStyle[key]=value);}
  Widget richFormatPanelV691(){
    if(selected==null||pendingStyle.isEmpty)return const SizedBox.shrink();
    final size=double.tryParse(pendingStyle['size']??'11')??11;
    final fonts=<String>{'Arial','Times New Roman','Calibri','Courier New','Verdana','Georgia',pendingStyle['font']??'Arial'}.toList();
    final colors=<String>{'000000','333333','FFFFFF','B91C1C','1558C0','08734F','B78328',pendingStyle['color']??'000000'}.toList();
    final align=pendingStyle['alignment']??'left';
    return Material(color:Theme.of(context).colorScheme.surfaceContainerLow,child:SingleChildScrollView(scrollDirection:Axis.horizontal,padding:const EdgeInsets.symmetric(horizontal:8),child:Row(children:[
      DropdownButton<String>(value:pendingStyle['font'],items:fonts.map((f)=>DropdownMenuItem(value:f,child:Text(f))).toList(),onChanged:(v){if(v!=null)formatV691('font',v);}),
      IconButton(tooltip:tr('Yazıyı küçült','Decrease font size','Schrift verkleinern'),onPressed:()=>formatV691('size',(size-1).clamp(4,144).toString()),icon:const Icon(Icons.text_decrease)),
      Text('${size.toStringAsFixed(size%1==0?0:1)} pt'),
      IconButton(tooltip:tr('Yazıyı büyüt','Increase font size','Schrift vergrößern'),onPressed:()=>formatV691('size',(size+1).clamp(4,144).toString()),icon:const Icon(Icons.text_increase)),
      for(final entry in {'bold':Icons.format_bold,'italic':Icons.format_italic,'underline':Icons.format_underlined}.entries)IconButton(isSelected:pendingStyle[entry.key]=='true',selectedIcon:Icon(entry.value,color:Theme.of(context).colorScheme.primary),onPressed:()=>formatV691(entry.key,pendingStyle[entry.key]=='true'?'false':'true'),icon:Icon(entry.value)),
      for(final c in colors)Padding(padding:const EdgeInsets.symmetric(horizontal:3),child:InkWell(
        onTap:()=>formatV691('color',c),borderRadius:BorderRadius.circular(20),
        child:Container(width:29,height:29,decoration:BoxDecoration(
          color:Color(0xff000000|(int.tryParse(c,radix:16)??0)),shape:BoxShape.circle,
          border:Border.all(color:pendingStyle['color']==c?Theme.of(context).colorScheme.primary:Theme.of(context).dividerColor,width:pendingStyle['color']==c?3:1)),
          child:pendingStyle['color']==c?Icon(Icons.check,size:17,color:c=='FFFFFF'?Colors.black:Colors.white):null))),

      if(part['sheet']==true)...[
        IconButton(tooltip:tr('Metni kaydır','Wrap text','Zeilenumbruch'),isSelected:pendingStyle['wrap']=='true',selectedIcon:Icon(Icons.wrap_text,color:Theme.of(context).colorScheme.primary),onPressed:()=>formatV691('wrap',pendingStyle['wrap']=='true'?'false':'true'),icon:const Icon(Icons.wrap_text)),
        PopupMenuButton<int>(tooltip:tr('Kenarlıklar','Borders','Rahmen'),icon:const Icon(Icons.border_all),onSelected:(v){final mask=int.tryParse(pendingStyle['borders']??'0')??0;formatV691('borders',(v==0||v==15?v:mask^v).toString());},itemBuilder:(_)=>[
          PopupMenuItem(value:15,child:Text(tr('Tüm kenarlar','All borders','Alle Rahmen'))),
          PopupMenuItem(value:0,child:Text(tr('Kenarlıkları kaldır','No borders','Keine Rahmen'))),
          for(final item in [(1,tr('Sol','Left','Links')),(2,tr('Sağ','Right','Rechts')),(4,tr('Üst','Top','Oben')),(8,tr('Alt','Bottom','Unten'))])
            CheckedPopupMenuItem(value:item.$1,checked:((int.tryParse(pendingStyle['borders']??'0')??0)&item.$1)!=0,child:Text(item.$2)),
        ]),
        const Icon(Icons.format_color_fill,size:18),
        for(final c in <String>{'FFFFFF','E3F3EB','FFF2AD','FADADD','D6E8FF','EEEEEE',pendingStyle['fill']??'FFFFFF'})
          Padding(padding:const EdgeInsets.symmetric(horizontal:2),child:InkWell(onTap:()=>formatV691('fill',c),child:Container(width:24,height:24,decoration:BoxDecoration(color:Color(0xff000000|(int.tryParse(c,radix:16)??0)),shape:BoxShape.circle,border:Border.all(color:pendingStyle['fill']==c?Theme.of(context).colorScheme.primary:Theme.of(context).dividerColor,width:pendingStyle['fill']==c?3:1))))),
      ],
      for(final entry in {'left':Icons.format_align_left,'center':Icons.format_align_center,'right':Icons.format_align_right,'both':Icons.format_align_justify}.entries)IconButton(isSelected:align==entry.key,selectedIcon:Icon(entry.value,color:Theme.of(context).colorScheme.primary),onPressed:()=>formatV691('alignment',entry.key),icon:Icon(entry.value)),
    ])));
  }
  Future<void> back()async{
    if(saving||asking)return;
    if(loading){Navigator.pop(context);return;}
    if(MediaQuery.viewInsetsOf(context).bottom>0){FocusManager.instance.primaryFocus?.unfocus();return;}
    if(selected!=null){closeSelection();return;}
    if(changes.isNotEmpty||widget.draftModeV688){
      asking=true;
      final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:Text(tr('Değişiklikler silinsin mi?','Discard changes?','Änderungen verwerfen?')),actions:[
        TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const _UiText('İptal')),
        FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(tr('Vazgeç','Discard','Verwerfen')))]));
      asking=false;if(ok!=true)return;
    }
    if(mounted)setState(()=>saving=true);
    try{await clearDraftV700();}catch(_){if(mounted){ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(tr('Taslak silinemedi; tekrar açıldığında görünebilir.','Draft could not be removed; it may appear next time.','Entwurf konnte nicht entfernt werden.'))));}}
    if(mounted)Navigator.pop(context);
  }
  Future<void> save()async{
    if(saving)return;
    if(changes.isEmpty){if(widget.draftModeV688)Navigator.pop(context,widget.item.path);return;}
    setState(()=>saving=true);
    try{
      await _draftTailV700;
      final output=await _channel.invokeMethod<String>('officeSaveV679',{'sourcePath':widget.item.path,'changes':changes,if(_draftTokenV700!=null)'sourceTokenV700':_draftTokenV700});
      if(!mounted)return;
      if(output==null||output.isEmpty)throw StateError('Empty output');
      final token=_draftTokenV700;
      if(token!=null&&_lastWrittenDraftPayloadV700!=null)widget.onCheckpointSavedV700?.call({'token':token,'expectedPayload':_lastWrittenDraftPayloadV700!});
      Navigator.pop(context,output);
    }catch(e){if(mounted){setState(()=>saving=false);ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(_errorV664(e))));}}
  }
  @override void dispose(){field.dispose();_cellEditFocus.dispose();_richTransform.dispose();_sheetTransformV701.dispose();super.dispose();}
  (int,int)? coordinate(String value){
    final m=RegExp(r'^([A-Z]+)([0-9]+)$').firstMatch(value);if(m==null)return null;
    var c=0;for(final ch in m[1]!.codeUnits)c=c*26+ch-64;return (int.parse(m[2]!),c);
  }
  String column(int c){var result='';while(c>0){c--;result=String.fromCharCode(65+c%26)+result;c~/=26;}return result;}
  List<Map> get formFieldsV698=>(part['formFieldsV698'] as List? ?? const []).whereType<Map>().where((f)=>f['ref'] is String).toList();
  Future<void> chooseFormFieldV698()async{
    if(widget.readOnlyPreview||saving||selected!=null)return;
    final fields=formFieldsV698;if(fields.isEmpty)return;
    final ref=await showModalBottomSheet<String>(context:context,isScrollControlled:true,showDragHandle:true,builder:(ctx)=>SafeArea(child:FractionallySizedBox(heightFactor:.78,child:Column(children:[
      Padding(padding:const EdgeInsets.all(12),child:Text(tr('Algılanan form alanları','Detected form fields','Erkannte Formularfelder'),style:Theme.of(ctx).textTheme.titleLarge)),
      Padding(padding:const EdgeInsets.symmetric(horizontal:16),child:Text(tr('Listeden gerçek Excel hücresini seçip doldurun. Etiketler OCR sonucuna göre eşleştirildi.','Select a real Excel cell to fill. Labels are matched from OCR.','Wählen Sie eine echte Excel-Zelle. Beschriftungen stammen aus der OCR.'),style:Theme.of(ctx).textTheme.bodySmall)),
      Expanded(child:ListView.builder(itemCount:fields.length,itemBuilder:(_,i){final f=fields[i],id=f['ref'] as String;final label=values[f['labelRef']]??'',value=values[id]??'';return ListTile(
        leading:Icon(f['kind']=='check'?Icons.check_box_outline_blank:f['kind']=='box'?Icons.crop_square:Icons.edit_note),
        title:Text(label.trim().isEmpty?id:label,maxLines:2,overflow:TextOverflow.ellipsis),
        subtitle:Text(value.isEmpty?id:'$id · $value',maxLines:2,overflow:TextOverflow.ellipsis),
        trailing:const Icon(Icons.chevron_right),onTap:()=>Navigator.pop(ctx,id));})),
    ]))));
    if(mounted&&ref!=null){_revealCellV701=ref;pick(ref); }
  }
  Widget worksheet(){
    final cells=values,coords=cells.keys.map(coordinate).whereType<(int,int)>().toList();
    final widths=(part['widths'] as Map? ?? const {}),heights=(part['heights'] as Map? ?? const {});
    final physical=part['physicalFormV697']==true;
    final natural=part['naturalForm']==true;
    final headers=!widget.readOnlyPreview&&(!physical||showFormHeadersV698);
    var rows=0,cols=0;
    if(physical)for(final k in widths.keys){cols=math.max(cols,int.tryParse('$k')??0);}
    for(final c in coords){rows=math.max(rows,c.$1);cols=math.max(cols,c.$2);}
    for(final k in heights.keys){rows=math.max(rows,int.tryParse('$k')??0);}
    // Width ranges can describe the entire Excel grid; use actual cells, merges
    // and drawings to bound the viewport, rather than unused column formatting.
    for(final ref in (part['merges'] as List? ?? const []).whereType<String>()){
      final end=coordinate(ref.split(':').last);if(end!=null){rows=math.max(rows,end.$1);cols=math.max(cols,end.$2);}
    }
    for(final obj in inlineObjectsV691){
      rows=math.max(rows,math.max(((obj['row'] as num?)?.toInt()??-1)+1,(obj['endRow'] as num?)?.toInt()??0));
      cols=math.max(cols,math.max(((obj['col'] as num?)?.toInt()??-1)+1,(obj['endCol'] as num?)?.toInt()??0));
    }
    if(rows==0||cols==0)return Center(child:Text(tr('Düzenlenebilir hücre yok','No editable cells','Keine bearbeitbaren Zellen')));
    if(rows>3000||cols>200)return Center(child:Text(tr('Bu tablo dahili düzenleyici sınırını aşıyor','This sheet exceeds the internal editor limit','Dieses Blatt überschreitet das interne Editorlimit')));
    double width(int c)=>(((widths['$c'] as num? ?? 12)*(physical?8:7))+(physical?0:5)).clamp(physical?1.0:8.0,1790).toDouble();
    final mergeMap=<String,(int,int)>{},covered=<String>{};
    for(final ref in (part['merges'] as List).whereType<String>()){
      final ends=ref.split(':');if(ends.length!=2)continue;
      final a=coordinate(ends[0]),b=coordinate(ends[1]);if(a==null||b==null||b.$1>rows||b.$2>cols)continue;
      for(var r=a.$1;r<=b.$1;r++)for(var c=a.$2;c<=b.$2;c++)if(r!=a.$1||c!=a.$2)covered.add('${column(c)}$r');
      mergeMap[ends[0]]=(b.$1,b.$2);
    }
    final theme=Theme.of(context).colorScheme;
    final locked=(part['locked'] as List? ?? const []).whereType<String>().toSet();
    final styles=(part['styles'] as List? ?? const []).whereType<Map>().toList();
    final cellStyles=<String,Map>{};
    for(final item in (part['items'] as List).whereType<Map>()){final i=item['style'] as int?;if(i!=null&&i>=0&&i<styles.length)cellStyles[item['id'] as String]=styles[i];}
    Color rgb(Object? raw,Color fallback){final v=int.tryParse(raw?.toString()??'',radix:16);return v==null?fallback:Color(v|0xff000000);}
    TextStyle styleFor(Map? style)=>TextStyle(fontFamily:style?['font']?.toString(),fontSize:((double.tryParse(style?['size']?.toString()??'')??8.25)*1.333).clamp(4,192).toDouble(),color:rgb(style?['color'],natural?Colors.black87:theme.onSurface),fontWeight:style?['bold']==true?FontWeight.bold:FontWeight.normal,fontStyle:style?['italic']==true?FontStyle.italic:FontStyle.normal,decoration:style?['underline']==true?TextDecoration.underline:TextDecoration.none);
    final styleIds=<String>{for(final k in (changes[path]??const <String,String>{}).keys)if(k.contains('@'))k.split('@').first,if(selected!=null)selected!};
    for(final id in styleIds){
      final obj=formatObject(id);if(obj==null)continue;
      final base=Map<dynamic,dynamic>.from(cellStyles[id]??const {});
      for(final key in [..._styleKeysV691,'fill','wrap','borders']){
        final value=activeStyle(obj,key);
        base[key=='alignment'?'align':key]=key=='borders'?(int.tryParse(value)??0):['bold','italic','underline','wrap'].contains(key)?value=='true':value;
      }
      cellStyles[id]=base;
    }
    final headerW=natural?26.0:36.0,headerH=natural?23.0:28.0;
    final x=<double>[headers?headerW:0],y=<double>[headers?headerH:0];
    for(var c=1;c<=cols;c++){x.add(x.last+width(c));}
    final calculated=List<double>.filled(rows,25);
    for(final e in cells.entries){
      final rc=coordinate(e.key);if(rc==null||covered.contains(e.key))continue;
      final end=mergeMap[e.key]??rc;
      final w=x[end.$2]-x[rc.$2-1];
      final painter=TextPainter(text:TextSpan(text:e.value,style:styleFor(cellStyles[e.key])),textDirection:TextDirection.ltr,maxLines:cellStyles[e.key]?['wrap']==false?1:null)..layout(maxWidth:math.max(1,w-8));
      calculated[rc.$1-1]=math.max(calculated[rc.$1-1],(painter.height+10)/(end.$1-rc.$1+1));
      painter.dispose();
    }
    for(var r=1;r<=rows;r++){
      final declared=heights['$r'] as num?;
      y.add(y.last+(declared!=null?math.max(physical?1.0:2.0,declared.toDouble()*96/72):math.max(23.0,calculated[r-1])));
    }
    double canvasW=x.last,canvasH=y.last;
    for(final o in inlineObjectsV691){
      final r=(o['row'] as num).toInt(),c=(o['col'] as num).toInt();
      if(r<0||c<0||r>=rows||c>=cols)continue;
      if(o['w'] is num&&o['h'] is num){
        canvasW=math.max(canvasW,x[c]+(o['dx'] as num).toDouble()+(o['w'] as num).toDouble());
        canvasH=math.max(canvasH,y[r]+(o['dy'] as num).toDouble()+(o['h'] as num).toDouble());
      }
    }
    final gridColor=(physical||natural||widget.readOnlyPreview&&part['hideGridLines']==true)?Colors.transparent:theme.outlineVariant;
    final horizontalGridColor=natural?const Color(0xffdedede):gridColor;
    Widget tile(String text,{VoidCallback? onTap,VoidCallback? onDoubleTap,VoidCallback? onLongPress,bool active=false,bool header=false,Map? style})=>InkWell(onTap:onTap,onDoubleTap:onDoubleTap,onLongPress:onLongPress,child:Container(padding:EdgeInsets.only(left:header?0.0:natural?1.0+(double.tryParse(style?['indent']?.toString()??'0')??0).clamp(0,30).toDouble()*(styleFor(style).fontSize??11)*.9:physical?0.5:4.0,right:header?0.0:natural?2.0:physical?0.5:4.0),alignment:Alignment.centerLeft,decoration:BoxDecoration(
      color:active?theme.primaryContainer:header?(natural?const Color(0xffe6e6e6):theme.surfaceContainerHighest):rgb(style?['fill'],natural?Colors.white:theme.surface),
      border:active||header?Border.all(color:active?theme.primary:theme.outlineVariant,width:active?1.5:.5):Border(left:BorderSide(color:((style?['borders'] as int? ?? 0)&1)!=0?Colors.black:gridColor,width:.6),right:BorderSide(color:((style?['borders'] as int? ?? 0)&2)!=0?Colors.black:gridColor,width:.6),top:BorderSide(color:((style?['borders'] as int? ?? 0)&4)!=0?Colors.black:horizontalGridColor,width:.5),bottom:BorderSide(color:((style?['borders'] as int? ?? 0)&8)!=0?(style?['rowGuideV7196']==true?const Color(0xffdadada):Colors.black):horizontalGridColor,width:.5))),child:Align(alignment:header&&natural?Alignment.center:style?['align']=='right'?Alignment.centerRight:style?['align']=='center'?Alignment.center:Alignment.centerLeft,child:Text(text,softWrap:style?['wrap']!=false,overflow:TextOverflow.clip,style:header?TextStyle(fontSize:11,color:natural?Colors.black87:theme.onSurface,fontWeight:FontWeight.w700):styleFor(style)))));
    return LayoutBuilder(builder:(ctx,box){
      final fullPage=!natural&&(physical||part['fitPage']==true||(rows<=80&&cols<=30));
      final freshRatio=fitSheet?math.max(.005,math.min(1.0,math.min((box.maxWidth-(natural?4:0))/canvasW,fullPage?box.maxHeight/canvasH:double.infinity))):1.0;
      // Selection and keyboard must not continuously shrink the whole page.
      if(_fitPage!=page||_sheetFitRatio==null||selected==null&&imageSelectionV696==null&&MediaQuery.viewInsetsOf(context).bottom==0){_fitPage=page;_sheetFitRatio=freshRatio;}
      final ratio=fitSheet?(_sheetFitRatio??freshRatio):1.0;
      if(_revealCellV701!=null){
        final id=_revealCellV701!,rc=coordinate(id);_revealCellV701=null;
        if(rc!=null&&rc.$1>=1&&rc.$1<=rows&&rc.$2>=1&&rc.$2<=cols){
          final px=x[rc.$2-1]*ratio,py=y[rc.$1-1]*ratio;
          WidgetsBinding.instance.addPostFrameCallback((_){if(mounted&&selected==id){final scale=_sheetTransformV701.value.getMaxScaleOnAxis();_sheetTransformV701.value=Matrix4.identity()..translate(-math.max(0.0,px*scale-box.maxWidth*.15),-math.max(0.0,py*scale-box.maxHeight*.15))..scale(scale);}});
        }
      }
      return InteractiveViewer.builder(transformationController:_sheetTransformV701,key:ValueKey('sheet-$page-$fitSheet-$headers'),minScale:.35,maxScale:6,boundaryMargin:const EdgeInsets.all(24),builder:(ctx,viewport){
        final vx=[viewport.point0.x,viewport.point1.x,viewport.point2.x,viewport.point3.x];
        final vy=[viewport.point0.y,viewport.point1.y,viewport.point2.y,viewport.point3.y];
        final left=vx.reduce(math.min)/ratio,right=vx.reduce(math.max)/ratio,top=vy.reduce(math.min)/ratio,bottom=vy.reduce(math.max)/ratio;
        final children=<Widget>[];
        void add(double l,double t,double w,double h,Widget child){
          if(l+w<left||l>right||t+h<top||t>bottom)return;
          children.add(Positioned(left:l*ratio,top:t*ratio,width:w*ratio,height:h*ratio,child:FittedBox(fit:BoxFit.fill,child:SizedBox(width:w,height:h,child:child))));
        }
        if(headers)add(0,0,headerW,headerH,tile('',header:true));
        if(headers)for(var c=1;c<=cols;c++){if(x[c]<left||x[c-1]>right)continue;final cw=x[c]-x[c-1];add(x[c-1],0,cw,headerH,tile(physical&&cw*ratio<15?'':column(c),header:true));}
        void cell(int r,int c){
          final id='${column(c)}$r';if(covered.contains(id))return;
          final end=mergeMap[id]??(r,c);
          add(x[c-1],y[r-1],x[end.$2]-x[c-1],y[end.$1]-y[r-1],tile(cells[id]??'',style:cellStyles[id],active:selected==id||selectedCells.contains(id),onTap:widget.readOnlyPreview||locked.contains(id)?null:(){if(selectedCells.isNotEmpty){setState((){if(!selectedCells.add(id))selectedCells.remove(id);});}else{pick(id);}},onDoubleTap:!natural||widget.readOnlyPreview||locked.contains(id)?null:(){pick(id);WidgetsBinding.instance.addPostFrameCallback((_){if(mounted&&selected==id)_cellEditFocus.requestFocus();});},onLongPress:widget.readOnlyPreview||locked.contains(id)?null:()=>setState(()=>selectedCells.add(id))));
        }
        final rendered=<String>{};
        for(var r=1;r<=rows;r++){
          if(y[r]<top||y[r-1]>bottom)continue;
          if(headers)add(0,y[r-1],headerW,y[r]-y[r-1],tile(physical&&(y[r]-y[r-1])*ratio<11?'':'$r',header:true,onLongPress:widget.readOnlyPreview?null:(){setState((){selectedCells.clear();for(var c=1;c<=cols;c++){final id='${column(c)}$r';if(!covered.contains(id)&&!locked.contains(id))selectedCells.add(id);}});}));
          for(var c=1;c<=cols;c++){if(x[c]<left||x[c-1]>right)continue;final id='${column(c)}$r';rendered.add(id);cell(r,c);}
        }
        for(final id in mergeMap.keys){if(rendered.contains(id))continue;final rc=coordinate(id)!;cell(rc.$1,rc.$2);}
        for(final obj in inlineObjectsV691){
          final row=(obj['row'] as num).toInt(),col=(obj['col'] as num).toInt();
          if(row<0||col<0||row>=rows||col>=cols)continue;
          final er=(obj['endRow'] as num?)?.toInt(),ec=(obj['endCol'] as num?)?.toInt();
          final w=ec!=null&&ec<=cols&&ec>col?x[ec]-x[col]:(obj['w'] as num?)?.toDouble()??0;
          final h=er!=null&&er<=rows&&er>row?y[er]-y[row]:(obj['h'] as num?)?.toDouble()??0;
          if(w<=0||h<=0)continue;
          final active=imageSelectionV696?['id']==obj['id']&&imageSelectionV696?['drawingPart']==obj['drawingPart'];
          final image=Transform.translate(offset:active?_imageDragV696:Offset.zero,child:Transform.rotate(angle:((obj['rotation'] as num?)?.toDouble()??0)*math.pi/180,child:pageMedia.containsKey(obj['mediaPath'])?croppedPictureV700(pageMedia[obj['mediaPath']]!,imageCropV700(obj)):Center(child:mediaLoading?const SizedBox(width:18,height:18,child:CircularProgressIndicator(strokeWidth:2)):const Icon(Icons.image_not_supported_outlined))));
          add(x[col]+(obj['dx'] as num).toDouble(),y[row]+(obj['dy'] as num).toDouble(),w,h,
            widget.readOnlyPreview||obj['drawingPart']==null?IgnorePointer(child:image):GestureDetector(
              onTap:(){if(saving)return;FocusManager.instance.primaryFocus?.unfocus();setState((){_imageDragV696=Offset.zero;selected=null;selectedCells.clear();pendingStyle.clear();imageSelectionV696={...Map<String,dynamic>.from(obj),'w':w,'h':h};});},
              onPanStart:active&&!saving?(_)=>setState(()=>_imageDragV696=Offset.zero):null,
              onPanUpdate:active&&!saving?(d)=>setState(()=>_imageDragV696+=d.delta):null,
              onPanCancel:active?()=>setState(()=>_imageDragV696=Offset.zero):null,
              onPanEnd:active&&!saving?(_){
                final px=(x[col]+(obj['dx'] as num)+_imageDragV696.dx).clamp(x.first,x.last-1).toDouble();
                final py=(y[row]+(obj['dy'] as num)+_imageDragV696.dy).clamp(y.first,y.last-1).toDouble();
                final cc=x.lastIndexWhere((v)=>v<=px).clamp(0,cols-1).toInt(),rr=y.lastIndexWhere((v)=>v<=py).clamp(0,rows-1).toInt();
                editImageV696(position:(rr,cc,px-x[cc],py-y[rr]));
              }:null,
              child:Container(clipBehavior:Clip.none,decoration:BoxDecoration(border:Border.all(color:active?theme.primary:Colors.transparent,width:active?2:0)),child:image)));

        }
        if(natural)for(final rule in (part['sheetRules'] as List? ?? const []).whereType<Map>()){
          final rx=(rule['x'] as num).toDouble(),ry=(rule['y'] as num).toDouble(),rw=(rule['w'] as num).toDouble(),rh=(rule['h'] as num).toDouble();
          add(x.first+rx,y.first+ry,rw,rh,IgnorePointer(child:ColoredBox(color:rgb(rule['color'],const Color(0xff444444)))));
        }
        return SizedBox(width:canvasW*ratio,height:canvasH*ratio,child:Stack(children:children));
      });
    });
  }
  // Search only editable runs/cells, not the raster source sheet or protected formulas.
  Future<void> findEditableV700()async{
    if(loading||saving||selected!=null||parts.isEmpty||widget.readOnlyPreview)return;
    final entries=<(int,int,String,String)>[];
    for(var i=0;i<parts.length;i++){
      final p=parts[i];if(p['sourceView']==true)continue;
      final key=p['part'] as String;
      final locked=(p['locked'] as List? ?? const []).whereType<String>().toSet();
      final visual=<String,int>{};final pages=(p['richPages'] as List? ?? const []).whereType<Map>().toList();
      for(var j=0;j<pages.length;j++)for(final obj in (pages[j]['objects'] as List? ?? const []).whereType<Map>())if(obj['kind']=='text'&&obj['id'] is String)visual[obj['id'] as String]=j;
      final texts=<String,String>{for(final item in (p['items'] as List? ?? const []).whereType<Map>())if(item['id'] is String&&item['text'] is String)item['id'] as String:item['text'] as String,
        for(final e in (changes[key]??const <String,String>{}).entries)if(!e.key.contains('@'))e.key:e.value};
      for(final e in texts.entries){if(locked.contains(e.key)||pages.isNotEmpty&&!visual.containsKey(e.key))continue;entries.add((i,visual[e.key]??0,e.key,e.value));}
    }
    var query='';
    final hit=await showDialog<(int,int,String)>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,update){
      final q=query.trim().toLowerCase();final hits=q.isEmpty ? <(int,int,String,String)>[] : entries.where((e)=>e.$4.toLowerCase().contains(q)||e.$3.toLowerCase()==q).take(120).toList();
      return AlertDialog(title:Text(tr('Düzenlenebilir metin bul','Find editable text','Bearbeitbaren Text suchen')),content:SizedBox(width:340,height:340,child:Column(children:[
        TextField(key:const ValueKey('office-search-input-v700'),maxLength:128,decoration:InputDecoration(prefixIcon:const Icon(Icons.search),labelText:tr('Metin veya hücre','Text or cell','Text oder Zelle'),counterText:''),onChanged:(v)=>update(()=>query=v)),
        const SizedBox(height:8),
        if(q.isNotEmpty)Text('${hits.length}${hits.length==120?'+':''} ${tr('sonuç · düzenlemek için dokunun','results · tap to edit','Treffer · zum Bearbeiten tippen')}'),
        Expanded(child:hits.isEmpty?Center(child:Text(q.isEmpty?tr('Aranacak metni yazın.','Enter search text.','Suchtext eingeben.'):tr('Eşleşme bulunamadı.','No match found.','Keine Übereinstimmung.'))):ListView.builder(itemCount:hits.length,itemBuilder:(_,index){final e=hits[index];final label=parts[e.$1]['sheet']==true?tr('Sayfa','Sheet','Blatt'):tr('Bölüm','Part','Teil');return ListTile(dense:true,title:Text(e.$4.isEmpty?tr('Boş hücre','Empty cell','Leere Zelle'):e.$4,maxLines:2,overflow:TextOverflow.ellipsis),subtitle:Text('$label ${e.$1+1} · ${e.$3}'),trailing:const Icon(Icons.edit_outlined),onTap:()=>Navigator.pop(ctx,(e.$1,e.$2,e.$3)));})),
      ])),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:Text(tr('Kapat','Close','Schließen')))]);
    }));
    if(!mounted||hit==null||saving)return;
    closeSelection();setState((){page=hit.$1;visualPage=hit.$2;_richFitScale=null;_richTransform.value=Matrix4.identity();selectedCells.clear();});
    _revealCellV701=hit.$3;pick(hit.$3);await loadMedia();
  }
  Widget document()=>ListView.builder(padding:const EdgeInsets.all(14),itemCount:values.length,itemBuilder:(_,i){
    final e=values.entries.elementAt(i);
    return ListTile(dense:true,selected:selected==e.key,leading:Text('${i+1}'),title:Text(e.value),onTap:()=>pick(e.key));
  });
  List<Map> get richPagesV688=>(part['richPages'] as List? ?? const []).whereType<Map>().toList();
  Widget richTextV691(Map obj,double scale){
    final font=activeStyle(obj,'font'),size=double.tryParse(activeStyle(obj,'size'))??11;
    final color=Color(0xff000000|(int.tryParse(activeStyle(obj,'color'),radix:16)??0));
    final align=activeStyle(obj,'alignment');
    final alignment=align=='center'?Alignment.topCenter:align=='right'?Alignment.topRight:Alignment.topLeft;
    final textAlign=align=='center'?TextAlign.center:align=='right'?TextAlign.right:align=='both'?TextAlign.justify:TextAlign.left;
    return InkWell(onTap:widget.readOnlyPreview?null:()=>pick(obj['id'] as String),child:Container(
      decoration:BoxDecoration(border:Border.all(color:selected==obj['id']?Colors.blue:Colors.transparent)),
      child:FittedBox(fit:BoxFit.scaleDown,alignment:alignment,child:Text(values[obj['id']]??obj['text']?.toString()??'',textAlign:textAlign,style:TextStyle(
        fontFamily:font,fontFamilyFallback:[font.toLowerCase().contains('times')||font=='Georgia'?'serif':font.toLowerCase().contains('courier')?'monospace':'sans-serif'],
        fontSize:math.max(1.0,size*scale),color:color,fontWeight:activeStyle(obj,'bold')=='true'?FontWeight.bold:FontWeight.normal,fontStyle:activeStyle(obj,'italic')=='true'?FontStyle.italic:FontStyle.normal,decoration:activeStyle(obj,'underline')=='true'?TextDecoration.underline:TextDecoration.none)))));
  }
  void stepVisualPage(int delta){
    final next=visualPage+delta;
    if(next<0||next>=richPagesV688.length||selected!=null||imageSelectionV696!=null)return;
    _richTransform.value=Matrix4.identity();
    setState(()=>visualPage=next);loadMedia();
  }
  Widget richDocumentV688(){
    final pages=richPagesV688;final data=pages[visualPage.clamp(0,pages.length-1).toInt()];
    final width=(data['width'] as num).toDouble(),height=(data['height'] as num).toDouble();
    final objects=path.startsWith('ppt/')?slideObjectsV705(data):(data['objects'] as List).whereType<Map>().toList();
    return Column(children:[
      if(mediaLoading)const LinearProgressIndicator(minHeight:2),
      if(!widget.readOnlyPreview&&data.containsKey('editableWords'))Padding(padding:const EdgeInsets.symmetric(horizontal:12,vertical:4),child:Text(tr('Dönüşüm: ${data['editableWords']} sözcük düzenlenebilir, ${data['retainedWords']} görsel olarak korundu.','Conversion: ${data['editableWords']} editable words, ${data['retainedWords']} retained as image.','Konvertierung: ${data['editableWords']} Wörter bearbeitbar, ${data['retainedWords']} als Bild erhalten.'),style:Theme.of(context).textTheme.bodySmall)),
      if(pages.length>1)Row(mainAxisAlignment:MainAxisAlignment.center,children:[IconButton(onPressed:visualPage==0?null:()=>stepVisualPage(-1),icon:const Icon(Icons.chevron_left)),Text('${visualPage+1} / ${pages.length}'),IconButton(onPressed:visualPage+1>=pages.length?null:()=>stepVisualPage(1),icon:const Icon(Icons.chevron_right))]),
      Expanded(child:LayoutBuilder(builder:(context,constraints){
        final freshScale=math.min(constraints.maxWidth/width,constraints.maxHeight/height)*.96;
        if(_richFitPage!=visualPage||_richFitScale==null||selected==null&&imageSelectionV696==null&&MediaQuery.viewInsetsOf(context).bottom==0){_richFitPage=visualPage;_richFitScale=freshScale;}
        final scale=_richFitScale??freshScale;
        return InteractiveViewer(key:ValueKey('office-visual-$visualPage'),transformationController:_richTransform,minScale:1,maxScale:6,panEnabled:imageSelectionV696?['pictureV705']!=true,scaleEnabled:imageSelectionV696?['pictureV705']!=true,
          onInteractionStart:(details){_swipeStart=details.focalPoint;_swipeEnd=null;_singlePointerSwipe=details.pointerCount==1&&_richTransform.value.getMaxScaleOnAxis()<=1.01&&selected==null&&imageSelectionV696==null;},
          onInteractionUpdate:(details){_swipeEnd=details.focalPoint;if(details.pointerCount!=1||_richTransform.value.getMaxScaleOnAxis()>1.01)_singlePointerSwipe=false;},
          onInteractionEnd:(_){final start=_swipeStart,end=_swipeEnd;if(_singlePointerSwipe&&start!=null&&end!=null){final d=end-start;if(d.dx.abs()>80&&d.dx.abs()>d.dy.abs()*1.7)stepVisualPage(d.dx<0?1:-1);} _singlePointerSwipe=false;},
          child:Align(alignment:widget.readOnlyPreview?Alignment.topCenter:Alignment.center,child:Material(elevation:3,color:Colors.white,child:SizedBox(width:width*scale,height:height*scale,child:Stack(clipBehavior:Clip.hardEdge,children:[
          for(final obj in objects)Positioned(left:(obj['x'] as num)*scale,top:(obj['y'] as num)*scale,width:math.max(1.0,(obj['w'] as num)*scale),height:math.max(1.0,(obj['h'] as num)*scale),child:obj['kind']=='image'?(path.startsWith('ppt/')?richPictureV705(obj,scale):(pageMedia.containsKey(obj['mediaPath'])?Image.memory(pageMedia[obj['mediaPath']]!,fit:BoxFit.fill,errorBuilder:(_,__,___)=>const Center(child:Icon(Icons.broken_image_outlined))):Center(child:mediaLoading?const SizedBox(width:16,height:16,child:CircularProgressIndicator(strokeWidth:2)):const Icon(Icons.image_not_supported_outlined)))):obj['kind']=='shape'?IgnorePointer(child:ColoredBox(color:Color(0xff000000|(int.tryParse(obj['color'].toString(),radix:16)??0x555555)))):richTextV691(obj,scale))
        ])))));
      })),
    ]);
  }
  void clearSelectedV688(){if(selectedCells.isEmpty)return;setState((){remember();for(final id in selectedCells)changes.putIfAbsent(path,()=>{})[id]='';selectedCells.clear();});checkpointV700();}
  Future<void> copySelectedV688()async{if(selectedCells.isEmpty)return;final ids=selectedCells.toList()..sort((a,b){final x=coordinate(a)!,y=coordinate(b)!;return x.$1==y.$1?x.$2.compareTo(y.$2):x.$1.compareTo(y.$1);});await Clipboard.setData(ClipboardData(text:ids.map((id)=>values[id]??'').join('\n')));}
  Widget previewOnlyV691(){
    if(loading)return const Center(child:CircularProgressIndicator());
    if(error!=null)return Center(child:Text(error!,textAlign:TextAlign.center));
    final available=<int>[for(var i=0;i<parts.length;i++)if(parts[i]['sourceView']!=true&&parts[i]['detailFormPage']==null)i];
    if(available.isEmpty)return Center(child:Text(tr('Karşılaştırılabilir belge yok','No comparable document','Kein vergleichbares Dokument')));
    final index=available.indexOf(page);
    return Column(children:[
      SizedBox(height:34,child:Center(child:Text(richPagesV688.isNotEmpty||part['sheet']==true?tr('Biçimli belge önizlemesi','Formatted document preview','Formatierte Dokumentvorschau'):tr('Metin önizlemesi','Text preview','Textvorschau'),style:Theme.of(context).textTheme.bodySmall,textAlign:TextAlign.center,maxLines:2,overflow:TextOverflow.ellipsis))),
      if(available.length>1)Row(children:[IconButton(onPressed:index<=0?null:(){setState((){page=available[index-1];visualPage=0;});loadMedia();},icon:const Icon(Icons.chevron_left)),Expanded(child:Text('${index+1}/${available.length}',textAlign:TextAlign.center)),IconButton(onPressed:index<0||index>=available.length-1?null:(){setState((){page=available[index+1];visualPage=0;});loadMedia();},icon:const Icon(Icons.chevron_right))]),
      Expanded(child:richPagesV688.isNotEmpty?richDocumentV688():part['sheet']==true?worksheet():document()),
    ]);
  }
  @override Widget build(BuildContext context){
    if(widget.readOnlyPreview)return previewOnlyV691();
    final theme=Theme.of(context).colorScheme;
    return PopScope(canPop:false,onPopInvokedWithResult:(didPop,_) {if(!didPop)back();},child:Scaffold(
      appBar:AppBar(leading:IconButton(onPressed:back,icon:const Icon(Icons.arrow_back)),title:Text(widget.item.name,maxLines:1,overflow:TextOverflow.ellipsis),
        actions:[IconButton(key:const ValueKey('office-search-v700'),tooltip:tr('Düzenlenebilir metin bul','Find editable text','Bearbeitbaren Text suchen'),onPressed:saving||loading||selected!=null||parts.isEmpty?null:findEditableV700,icon:const Icon(Icons.search)),IconButton(tooltip:tr('Harici uygulamada aç','Open externally','Extern öffnen'),onPressed:saving?null:widget.onExternal,icon:const Icon(Icons.open_in_new))]),
      body:SafeArea(child:loading?const Center(child:CircularProgressIndicator()):error!=null?Center(child:Padding(padding:const EdgeInsets.all(20),child:Column(mainAxisSize:MainAxisSize.min,children:[Text(error!,textAlign:TextAlign.center),const SizedBox(height:12),FilledButton(onPressed:retryLoadV719,child:Text(tr('Tekrar dene','Retry','Erneut versuchen'))),TextButton(onPressed:widget.onExternal,child:Text(tr('Harici uygulamada aç','Open externally','Extern öffnen')))]))):Column(children:[
        Padding(padding:const EdgeInsets.symmetric(horizontal:12,vertical:5),child:Text(part['sheet']!=true&&richPagesV688.isNotEmpty&&(part['items'] as List? ?? const []).isEmpty?tr('Görsel belge · düzenlenebilir metin yok','Image document · no editable text','Bilddokument · kein bearbeitbarer Text'):part['sourceView']==true?tr('Kaynak görünümü · düzenlenebilir hücreler diğer sayfada','Source view · editable cells on the other sheet','Quellansicht · bearbeitbare Zellen im anderen Blatt'):part['sheet']==true?tr('Hücre düzenleyici','Cell editor','Zelleneditor'):path.startsWith('ppt/')?(richPagesV688.isNotEmpty?tr('Slayt düzenleme önizlemesi','Slide editing preview','Folienvorschau'):tr('Slayt metin düzenleyici · görsel önizleme değil','Slide text editor · not a visual preview','Folientexteditor · keine visuelle Vorschau')):tr('Metin düzenleme önizlemesi','Text editing preview','Textvorschau'),style:Theme.of(context).textTheme.bodySmall)),
        if(!_draftFailedV700&&_draftTokenV700!=null&&changes.isNotEmpty)Padding(padding:const EdgeInsets.symmetric(horizontal:10),child:Text(_draftWritingV700?tr('Taslak kaydediliyor…','Saving draft…','Entwurf wird gespeichert…'):tr('Taslak cihazda saklandı','Draft stored on device','Entwurf auf dem Gerät gespeichert'),style:Theme.of(context).textTheme.bodySmall?.copyWith(color:theme.primary))),
        if(_draftFailedV700)Padding(padding:const EdgeInsets.symmetric(horizontal:10),child:Text(tr('Otomatik taslak kaydı kullanılamıyor. Kopyanızı kaydedin.','Automatic draft recovery is unavailable. Save your copy.','Automatische Entwurfssicherung nicht verfügbar. Kopie speichern.'),style:Theme.of(context).textTheme.bodySmall?.copyWith(color:theme.error))),
        if(part['sheet']==true&&part.containsKey('retainedWords'))Padding(padding:const EdgeInsets.symmetric(horizontal:10),child:Text(tr('Kısmi düzenlenebilir belge: ${part['editableWords']} metin alanı düzenlenebilir, ${part['retainedWords']} görsel olarak korundu.','Partially editable: ${part['editableWords']} text regions editable, ${part['retainedWords']} retained visually.','Teilweise bearbeitbar: ${part['editableWords']} Textbereiche bearbeitbar, ${part['retainedWords']} visuell erhalten.'),style:Theme.of(context).textTheme.bodySmall)),
        if(parts.length>1)SizedBox(height:42,child:ListView(scrollDirection:Axis.horizontal,children:[for(var i=0;i<parts.length;i++)Padding(padding:const EdgeInsets.symmetric(horizontal:3),child:ChoiceChip(label:Text(parts[i]['sourceView']==true?tr('Kaynak','Source','Quelle')+' ${parts[i]['sourceIndex']??i+1}':parts[i]['detailFormPage']!=null?tr('Form','Form','Formular')+' ${parts[i]['detailFormPage']}':'${tr('Sayfa','Sheet','Blatt')} ${i+1}'),selected:i==page,onSelected:saving?null:(_){closeSelection();setState((){page=i;visualPage=0;_sheetTransformV701.value=Matrix4.identity();_richFitScale=null;_richTransform.value=Matrix4.identity();selectedCells.clear();});loadMedia();}))])),
        if(part['detailFormPage']!=null)Padding(padding:const EdgeInsets.symmetric(horizontal:10),child:Text(tr('Ayrı form sayfası · değişiklikler diğer sayfaya otomatik aktarılmaz.','Separate form sheet · changes are not synced to the other sheet.','Separates Formularblatt · Änderungen werden nicht automatisch synchronisiert.'),style:Theme.of(context).textTheme.bodySmall)),
        Expanded(child:richPagesV688.isNotEmpty?richDocumentV688():part['sheet']==true?worksheet():document()),
        if(part['physicalFormV697']==true&&part['sourceView']!=true&&selected==null)Wrap(alignment:WrapAlignment.center,children:[
          if(formFieldsV698.isNotEmpty)TextButton.icon(onPressed:saving?null:chooseFormFieldV698,icon:const Icon(Icons.list_alt),label:Text(tr('Form alanları','Form fields','Formularfelder'))),
          TextButton.icon(onPressed:()=>setState((){showFormHeadersV698=!showFormHeadersV698;_sheetFitRatio=null;}),icon:Icon(showFormHeadersV698?Icons.grid_off:Icons.grid_on),label:Text(showFormHeadersV698?tr('Başlıkları gizle','Hide headings','Kopfzeilen ausblenden'):tr('Hücre başlıkları','Cell headings','Zellüberschriften'))),
        ]),
        if(part['sheet']==true&&part['sourceView']!=true)SizedBox(height:42,child:Row(children:[if(selected==null&&selectedCells.isEmpty&&!widget.readOnlyPreview)TextButton.icon(onPressed:saving?null:findEditableV700,icon:const Icon(Icons.edit_note),label:Text(tr('Hücre düzenle','Edit cell','Zelle bearbeiten'))),IconButton(tooltip:tr('Ekrana sığdır / gerçek boyut','Fit / actual size','Einpassen / Originalgröße'),onPressed:()=>setState((){fitSheet=!fitSheet;_sheetFitRatio=null;_sheetTransformV701.value=Matrix4.identity();}),icon:Icon(fitSheet?Icons.zoom_in:Icons.fit_screen)),if(selectedCells.isNotEmpty)...[Text('${selectedCells.length}'),IconButton(tooltip:tr('Kopyala','Copy','Kopieren'),onPressed:copySelectedV688,icon:const Icon(Icons.copy)),IconButton(tooltip:tr('Temizle','Clear','Leeren'),onPressed:clearSelectedV688,icon:const Icon(Icons.delete_outline)),IconButton(tooltip:tr('Seçimi kapat','Clear selection','Auswahl schließen'),onPressed:()=>setState(()=>selectedCells.clear()),icon:const Icon(Icons.close))]])),
        if(imageSelectionV696?['pictureV705']==true)Padding(padding:const EdgeInsets.symmetric(horizontal:8),child:Text(tr('Görsel bölge · sürükle veya boyutlandır. Korunan metin içerebilir.','Image region · drag or resize. May contain retained text.','Bildbereich · ziehen oder skalieren. Kann erhaltenen Text enthalten.'),style:Theme.of(context).textTheme.bodySmall)),
        if(imageSelectionV696!=null)imageToolsV696(),
        if(selected!=null&&pendingStyle.isNotEmpty)...[Padding(padding:const EdgeInsets.symmetric(horizontal:8),child:Row(children:[Icon(Icons.edit_note,color:theme.primary),const SizedBox(width:6),Expanded(child:Text(tr('Hücre / metin biçimi','Cell / text formatting','Zell- / Textformat'))),const Icon(Icons.swipe_left,size:18)])),richFormatPanelV691()],
        if(selected!=null&&part['physicalFormV697']==true&&formFieldsV698.any((f)=>f['ref']==selected&&f['kind']=='check'))
          TextButton.icon(onPressed:()=>setState(()=>field.text=field.text.trim().isEmpty?'X':''),icon:const Icon(Icons.check_box_outlined),label:Text(tr('Kutu işaretini değiştir','Toggle box mark','Kastenmarkierung ändern'))),
        if(selected!=null)Padding(padding:const EdgeInsets.all(8),child:Row(children:[Expanded(child:TextField(controller:field,focusNode:_cellEditFocus,minLines:1,maxLines:3,maxLength:8000,decoration:InputDecoration(labelText:selected,counterText:''))),IconButton(tooltip:_ui('İptal'),onPressed:closeSelection,icon:const Icon(Icons.close)),IconButton(tooltip:_ui('Tamam'),onPressed:apply,icon:Icon(Icons.check_circle,color:theme.primary))])),
        if(selected==null)Row(mainAxisAlignment:MainAxisAlignment.center,children:[
          IconButton(tooltip:_ui('Geri al'),onPressed:undo.isEmpty||saving?null:(){setState((){imageSelectionV696=null;redo.add(copy());changes..clear()..addAll(undo.removeLast());});checkpointV700();},icon:const Icon(Icons.undo)),
          IconButton(tooltip:tr('Yinele','Redo','Wiederholen'),onPressed:redo.isEmpty||saving?null:(){setState((){imageSelectionV696=null;undo.add(copy());changes..clear()..addAll(redo.removeLast());});checkpointV700();},icon:const Icon(Icons.redo)),
          Expanded(child:Padding(padding:const EdgeInsets.all(8),child:FilledButton.icon(onPressed:saving||(!widget.draftModeV688&&changes.isEmpty)?null:save,icon:const Icon(Icons.save_outlined),label:Text(widget.draftModeV688?tr('Kaydet','Save','Speichern'):tr('Kopya kaydet','Save copy','Kopie speichern'))))),
        ]),
      ])),
    ));
  }
}

class _PlainTextEditorV689 extends StatefulWidget {
  const _PlainTextEditorV689({required this.name,required this.original});
  final String name,original;
  @override State<_PlainTextEditorV689> createState()=>_PlainTextEditorV689State();
}
class _PlainTextEditorV689State extends State<_PlainTextEditorV689>{
  late final TextEditingController input=TextEditingController(text:widget.original);
  bool exiting=false;
  Future<void> leave()async{
    if(exiting)return;
    if(input.text==widget.original){Navigator.pop(context);return;}
    exiting=true;
    final discard=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:Text(_v670('Değişiklikler silinsin mi?','Discard changes?','Änderungen verwerfen?')),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const _UiText('İptal')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(_v670('Vazgeç','Discard','Verwerfen')))]));
    exiting=false;if(mounted&&discard==true)Navigator.pop(context);
  }
  @override void dispose(){input.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>PopScope(canPop:false,onPopInvokedWithResult:(didPop,_) {if(!didPop)leave();},child:Scaffold(appBar:AppBar(leading:IconButton(onPressed:leave,icon:const Icon(Icons.arrow_back)),title:Text(widget.name),actions:[IconButton(tooltip:_v670('Kopya kaydet','Save copy','Kopie speichern'),onPressed:()=>Navigator.pop(context,input.text),icon:const Icon(Icons.save_outlined))]),body:SafeArea(child:Padding(padding:const EdgeInsets.all(12),child:TextField(controller:input,expands:true,minLines:null,maxLines:null,textAlignVertical:TextAlignVertical.top,decoration:const InputDecoration(border:OutlineInputBorder()))))));
}
