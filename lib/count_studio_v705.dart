part of 'main.dart';

/// Exemplar matching and user-reviewed markers are intentionally separate.
/// A low-texture region cannot silently become an automatic count.
class _CountStudioV705 extends StatefulWidget {
  const _CountStudioV705({required this.path,required this.channel,required this.onSave});
  final String path;
  final MethodChannel channel;
  final Future<void> Function(String) onSave;
  @override
  State<_CountStudioV705> createState()=>_CountStudioV705State();
}

class _CountStudioV705State extends State<_CountStudioV705> {
  String? _preview;
  int _width=0,_height=0;
  bool _busy=true;
  String _mode='sample';
  String? _message;
  Offset? _start;
  Rect? _sample;
  Rect? _regionV711,_beforeRegionV711;
  bool _contourV711=false;
  double _threshold=.91;
  bool _shapeV706=true;
  bool _navigateV710=false;
  double _zoomV710=1;
  Offset _centerV710=const Offset(.5,.5);
  Offset? _lastFocalV710;
  double _lastScaleV710=1;
  int _lastPointersV710=0;
  bool _multiGestureV710=false;
  Rect? _beforeGestureV710;
  void _resetViewV710(){setState((){_zoomV710=1;_centerV710=const Offset(.5,.5);});}
  Rect _viewRectV710(Size s)=>Rect.fromCenter(center:Offset(s.width*(.5+(.5-_centerV710.dx)*_zoomV710),s.height*(.5+(.5-_centerV710.dy)*_zoomV710)),width:s.width*_zoomV710,height:s.height*_zoomV710);
  Offset _scenePointV710(Offset p,Size s)=>p-_viewRectV710(s).topLeft;
  Offset _imagePointV710(Offset p,Size s)=>_normalize(_scenePointV710(p,s),Size(s.width*_zoomV710,s.height*_zoomV710));
  void _scaleStartV710(ScaleStartDetails d,Size s){
    _lastFocalV710=d.localFocalPoint;_lastScaleV710=1;_lastPointersV710=d.pointerCount;
    _multiGestureV710=d.pointerCount>1;_beforeGestureV710=_sample;_beforeRegionV711=_regionV711;
    _start=_imagePointV710(d.localFocalPoint,s);
  }
  void _scaleUpdateV710(ScaleUpdateDetails d,Size s){
    if(_busy||_lastFocalV710==null||s.width<=0||s.height<=0)return;
    final focal=d.localFocalPoint;
    if(d.pointerCount!=_lastPointersV710){
      if(d.pointerCount>1&&!_multiGestureV710){_multiGestureV710=true;setState((){_sample=_beforeGestureV710;_regionV711=_beforeRegionV711;});}
      _lastPointersV710=d.pointerCount;_lastScaleV710=d.scale;_lastFocalV710=focal;return;
    }
    if(_navigateV710||_multiGestureV710||d.pointerCount>1){
      final old=_zoomV710;
      final ratio=d.pointerCount>1&&_lastScaleV710>0?d.scale/_lastScaleV710:1.0;
      final next=(old*ratio).clamp(1.0,6.0).toDouble();
      final last=_lastFocalV710!;
      final anchor=_centerV710+Offset((last.dx/s.width-.5)/old,(last.dy/s.height-.5)/old);
      final center=anchor-Offset((focal.dx/s.width-.5)/next,(focal.dy/s.height-.5)/next);
      final edge=.5/next;
      setState((){_zoomV710=next;_centerV710=Offset(center.dx.clamp(edge,1-edge).toDouble(),center.dy.clamp(edge,1-edge).toDouble());});
    }else if(_mode=='region'&&_start!=null){
      setState(()=>_regionV711=Rect.fromPoints(_start!,_imagePointV710(focal,s)));
    }else if(_mode=='sample'&&_start!=null){
      setState(()=>_sample=Rect.fromPoints(_start!,_imagePointV710(focal,s)));
    }
    _lastFocalV710=focal;_lastScaleV710=d.scale;
  }
  void _scaleEndV710(ScaleEndDetails d){_lastFocalV710=null;_start=null;_multiGestureV710=false;}
  String? _requestV706;
  Future<void> _cancelNativeV706(String id)async{try{await widget.channel.invokeMethod<bool>('cancelCountV706',{'requestIdV706':id});}catch(_){}}
  void _cancelFindV706(){final id=_requestV706;if(id==null)return;unawaited(_cancelNativeV706(id));setState((){_requestV706=null;_busy=false;_message=tr('Sayım iptal edildi.','Count cancelled.','Zählung abgebrochen.');});}
  List<Offset> _marks=[];
  final List<List<Offset>> _history=[];
  String tr(String tr,String en,String de)=>_v670(tr,en,de);
  @override
  void initState(){super.initState();unawaited(_prepare());}
  Future<void> _delete(String? path)async{if(path!=null&&path!=widget.path){try{await File(path).delete();}catch(_){}}}
  @override
  void dispose(){final id=_requestV706;if(id!=null)unawaited(_cancelNativeV706(id));unawaited(_delete(_preview));super.dispose();}
  Future<void> _prepare()async{
    try{
      final data=await widget.channel.invokeMapMethod<String,dynamic>('prepareCountV705',{'path':widget.path});
      final path=data?['path'] as String?;final w=data?['width'] as int? ?? 0;final h=data?['height'] as int? ?? 0;
      if(!mounted){await _delete(path);return;}
      if(path==null||w<1||h<1){await _delete(path);throw StateError('Image unavailable');}
      setState((){_preview=path;_width=w;_height=h;_busy=false;_message=null;_zoomV710=1;_centerV710=const Offset(.5,.5);});
    }catch(_){if(mounted)setState((){_busy=false;_message=tr('Görsel açılamadı.','Image could not be opened.','Bild konnte nicht geöffnet werden.');});}
  }
  void _checkpoint(){_history.add(List<Offset>.of(_marks));if(_history.length>24)_history.removeAt(0);}
  void _undo(){if(_history.isNotEmpty)setState(()=>_marks=_history.removeLast());}
  Offset _normalize(Offset p,Size s)=>Offset((p.dx/s.width).clamp(0.0,1.0).toDouble(),(p.dy/s.height).clamp(0.0,1.0).toDouble());
  void _editMarker(Offset p,Size s){
    if(_busy||!['add','remove'].contains(_mode))return;
    final point=_normalize(p,s);
    if(_mode=='add'){
      if(_marks.length>=500){setState(()=>_message=tr('500 işaret sınırı.','500 marker limit.','Grenze: 500 Markierungen.'));return;}
      if(_marks.any((m)=>Offset((m.dx-point.dx)*s.width,(m.dy-point.dy)*s.height).distance<5))return;
      setState((){_checkpoint();_marks.add(point);_message=null;});
    }else{
      var best=-1;var distance=24.0;
      for(var i=0;i<_marks.length;i++){
        final d=Offset((_marks[i].dx-point.dx)*s.width,(_marks[i].dy-point.dy)*s.height).distance;
        if(d<distance){distance=d;best=i;}
      }
      if(best>=0)setState((){_checkpoint();_marks.removeAt(best);_message=null;});
    }
  }
  Future<void> _find()async{
    final sample=_sample;
    if(_busy||sample==null||sample.width<=0||sample.height<=0)return;
    final region=_regionV711;
    if(_contourV711&&(region==null||region.isEmpty||sample.left<region.left||sample.top<region.top||sample.right>region.right||sample.bottom>region.bottom)){
      setState(()=>_message=tr('Örneği kapsayan sayım alanını seçin.','Select a search area containing the example.','Suchbereich mit Beispiel wählen.'));return;
    }
    final id="${DateTime.now().microsecondsSinceEpoch}-${identityHashCode(this)}";
    setState((){_busy=true;_message=null;_requestV706=id;});
    try{
      // Same oriented source for detection and output; preview is only a scaled representation.
      final data=await widget.channel.invokeMapMethod<String,dynamic>('countObjectsV705',{
        'path':widget.path,'selection':[sample.left,sample.top,sample.right,sample.bottom],'contourV711':_contourV711,'regionV711':region==null?[]:[region.left,region.top,region.right,region.bottom],'threshold':_threshold,'shapeV706':_shapeV706,'requestIdV706':id}).timeout(const Duration(seconds:15));
      if(!mounted||_requestV706!=id)return;
      if(data==null)throw StateError('No count result');
      if(data['lowTexture']==true||data['tooSmall']==true){
        setState(()=>_message=tr('Örneğin tamamını, belirgin kenarlarıyla seçin veya elle işaretleyin.','Select a whole object with visible edges, or mark manually.','Ganzes Objekt mit klaren Kanten wählen oder manuell markieren.'));return;
      }
      final marks=<Offset>[];
      for(final entry in (data['marks'] as List? ?? const []).take(500)){
        if(entry is List&&entry.length>=2&&entry[0] is num&&entry[1] is num){
          final x=(entry[0] as num).toDouble(),y=(entry[1] as num).toDouble();
          if(x.isFinite&&y.isFinite&&x>=0&&x<=1&&y>=0&&y<=1)marks.add(Offset(x,y));
        }
      }
      setState((){
        _checkpoint();_marks=marks;_mode='add';_navigateV710=false;
        _message=data['limited']==true?tr('Arama sınırına ulaşıldı. Sonucu mutlaka elle kontrol edin.','Search limit reached. Review the result manually.','Suchgrenze erreicht. Ergebnis manuell prüfen.'):
          marks.isEmpty?tr('Eşleşme bulunamadı. Örneği ve alanı yeniden seçin.','No matches. Select the example and area again.','Keine Treffer. Beispiel und Bereich erneut wählen.'):tr('Önerilen sayım. Eksik ve fazla işaretleri kontrol edin.','Suggested count. Review missing or extra markers.','Vorgeschlagene Anzahl. Fehlende und zusätzliche Markierungen prüfen.');
      });
    }catch(_){unawaited(_cancelNativeV706(id));if(mounted&&_requestV706==id)setState(()=>_message=tr('Sayım yapılamadı. Elle işaretlemeyi deneyin.','Counting failed. Try manual marking.','Zählung fehlgeschlagen. Manuell markieren.'));}
    finally{if(mounted&&_requestV706==id)setState((){_busy=false;_requestV706=null;});}
  }
  Future<void> _save(String format)async{
    if(_busy||_marks.isEmpty)return;
    final snapshot=List<Offset>.of(_marks);
    setState((){_busy=true;_message=null;});String? output;
    try{
      output=await widget.channel.invokeMethod<String>('exportCountV705',{'path':widget.path,'format':format,
        'marks':snapshot.map((p)=>[p.dx,p.dy]).toList(),'label':tr('Toplam','Total','Gesamt')});
      if(!mounted)return;
      if(output==null||output.isEmpty)throw StateError('No export');
      await widget.onSave(output);
      if(mounted)setState(()=>_message=tr('$format Dosyalar bölümüne kaydedildi.','$format saved to Files.','$format in Dateien gespeichert.'));
    }catch(_){if(mounted)setState(()=>_message=tr('Kaydedilemedi.','Could not save.','Speichern fehlgeschlagen.'));}
    finally{await _delete(output);if(mounted)setState(()=>_busy=false);}
  }
  Widget _canvas(){
    return LayoutBuilder(builder:(_,constraints){
      final ratio=_width/_height;
      final w=math.min(constraints.maxWidth,constraints.maxHeight*ratio);
      final h=w/ratio;
      final size=Size(w,h);
      final rect=_viewRectV710(size);
      return Center(child:SizedBox(width:w,height:h,child:GestureDetector(
        key:const ValueKey('count-canvas-v710'),behavior:HitTestBehavior.opaque,
        onTapUp:!_busy&&!_navigateV710&&_mode!='sample'&&_mode!='region'?(d)=>_editMarker(_scenePointV710(d.localPosition,size),rect.size):null,
        onScaleStart:_busy?null:(d)=>_scaleStartV710(d,size),
        onScaleUpdate:_busy?null:(d)=>_scaleUpdateV710(d,size),
        onScaleEnd:_busy?null:_scaleEndV710,
        child:ClipRect(child:Stack(clipBehavior:Clip.hardEdge,children:[
          Positioned.fromRect(rect:rect,child:Stack(fit:StackFit.expand,children:[
            Image.file(File(_preview!),fit:BoxFit.fill,errorBuilder:(_,__,___)=>Center(child:Text(tr('Görsel yok','Image unavailable','Bild fehlt')))),
            IgnorePointer(child:CustomPaint(painter:_CountMarkersV705(List<Offset>.of(_marks),(_mode=='sample'||_mode=='region')?_sample:null,_contourV711?_regionV711:null))),
          ])),
        ])),
      )));
    });
  }
  @override
  Widget build(BuildContext context){
    return Scaffold(
      appBar:AppBar(title:Text(tr('Akıllı Sayım','Smart Count','Smart zählen')),actions:[IconButton(tooltip:tr('Geri al','Undo','Rückgängig'),onPressed:_busy||_history.isEmpty?null:_undo,icon:const Icon(Icons.undo))]),
      body:SafeArea(child:Column(children:[
        Padding(padding:const EdgeInsets.fromLTRB(12,4,12,4),child:Row(children:[
          Expanded(child:Text(tr('Toplam: ${_marks.length}','Total: ${_marks.length}','Gesamt: ${_marks.length}'),style:Theme.of(context).textTheme.headlineSmall)),
          TextButton(onPressed:_busy||_marks.isEmpty?null:(){setState((){_checkpoint();_marks=[];});},child:Text(tr('Temizle','Clear','Leeren'))),
        ])),
        Expanded(child:_preview!=null?_canvas():Center(child:_busy?const CircularProgressIndicator():TextButton(onPressed:(){setState(()=>_busy=true);unawaited(_prepare());},child:Text(tr('Tekrar dene','Retry','Erneut versuchen'))))),
        Padding(padding:const EdgeInsets.symmetric(horizontal:8),child:Wrap(spacing:4,crossAxisAlignment:WrapCrossAlignment.center,children:[
          ChoiceChip(label:Text(tr('Yakınlaştır / kaydır','Zoom / pan','Zoom / verschieben')),selected:_navigateV710,onSelected:_busy||_preview==null?null:(v)=>setState(()=>_navigateV710=v)),
          TextButton(onPressed:_busy||_preview==null?null:_resetViewV710,child:Text(tr('Tam görüntü','Fit image','Ganzes Bild'))),
          Text('${_zoomV710.toStringAsFixed(1)}×'),
        ])),
        if(_busy)const LinearProgressIndicator(minHeight:3),
        if(_requestV706!=null)TextButton.icon(onPressed:_cancelFindV706,icon:const Icon(Icons.close),label:Text(tr('Sayımı iptal et','Cancel count','Zählung abbrechen'))),
        if(_message!=null)Padding(padding:const EdgeInsets.symmetric(horizontal:12,vertical:3),child:Text(_message!,textAlign:TextAlign.center,style:Theme.of(context).textTheme.bodySmall)),
        Padding(padding:const EdgeInsets.symmetric(horizontal:8),child:Wrap(spacing:4,children:[
          ChoiceChip(label:Text(tr('Örnek seç','Select example','Beispiel wählen')),selected:_mode=='sample'&&!_navigateV710,onSelected:_busy||_preview==null?null:(_)=>setState((){_mode='sample';_navigateV710=false;})),
          ChoiceChip(label:Text(tr('Ekle','Add','Hinzufügen')),selected:_mode=='add'&&!_navigateV710,onSelected:_busy||_preview==null?null:(_)=>setState((){_mode='add';_navigateV710=false;})),
          ChoiceChip(label:Text(tr('Sil','Remove','Entfernen')),selected:_mode=='remove'&&!_navigateV710,onSelected:_busy||_preview==null?null:(_)=>setState((){_mode='remove';_navigateV710=false;})),
        ])),
        if(_mode=='sample'||_mode=='region')Padding(padding:const EdgeInsets.symmetric(horizontal:12),child:Column(children:[
          Text(_mode=='region'?tr('Sayılacak nesnelerin tamamını kapsayan alanı çizin.','Draw the area containing all objects to count.','Rahmen um alle zu zählenden Objekte ziehen.'):tr('İki parmakla yakınlaştırın, tek parmakla nesnenin etrafına kutu çizin.','Pinch to zoom; drag with one finger around one object.','Mit zwei Fingern zoomen; mit einem Finger einen Rahmen ziehen.'),textAlign:TextAlign.center,style:Theme.of(context).textTheme.bodySmall),
          SwitchListTile(dense:true,contentPadding:EdgeInsets.zero,title:Text(tr('Geometrik sayım (deneysel)','Geometric count (experimental)','Geometrische Zählung (experimentell)')),value:_contourV711,onChanged:_busy?null:(v)=>setState((){_contourV711=v;_mode=v?'region':'sample';})),
          if(_contourV711)Row(children:[Expanded(child:TextButton(onPressed:_busy?null:()=>setState(()=>_mode='region'),child:Text(tr('Sayım alanı çiz','Draw search area','Suchbereich zeichnen')))),Expanded(child:TextButton(onPressed:_busy?null:()=>setState(()=>_mode='sample'),child:Text(tr('Örnek çiz','Draw example','Beispiel zeichnen'))))]),
          if(!_contourV711)SwitchListTile(dense:true,contentPadding:EdgeInsets.zero,title:Text(tr('Dış şekle öncelik ver','Prioritize outer shape','Außenform bevorzugen')),value:_shapeV706,onChanged:_busy?null:(v)=>setState(()=>_shapeV706=v)),
          if(!_contourV711)Row(children:[Text(tr('Eşleşme','Match','Übereinstimmung')),Expanded(child:Slider(min:.82,max:.97,divisions:15,value:_threshold,label:'${(_threshold*100).round()}%',onChanged:_busy?null:(v)=>setState(()=>_threshold=v))),Text('${(_threshold*100).round()}%')]),
        ])),
        Padding(padding:const EdgeInsets.fromLTRB(12,2,12,6),child:SizedBox(width:double.infinity,child:FilledButton.icon(onPressed:_busy||_sample==null||_sample!.isEmpty?null:_find,icon:const Icon(Icons.find_in_page_outlined),label:Text(tr('Benzerlerini bul','Find similar','Ähnliche finden'))))),
        Padding(padding:const EdgeInsets.fromLTRB(12,0,12,8),child:Row(children:[
          Expanded(child:OutlinedButton.icon(onPressed:_busy||_marks.isEmpty?null:()=>_save('PNG'),icon:const Icon(Icons.image_outlined),label:Text(tr('Görsel kaydet','Save image','Bild speichern')))),
          const SizedBox(width:8),Expanded(child:OutlinedButton.icon(onPressed:_busy||_marks.isEmpty?null:()=>_save('PDF'),icon:const Icon(Icons.picture_as_pdf_outlined),label:Text(tr('PDF kaydet','Save PDF','PDF speichern')))),
        ])),
      ])),
    );
  }
}

class _CountMarkersV705 extends CustomPainter {
  const _CountMarkersV705(this.marks,this.sample,this.region);
  final List<Offset> marks;final Rect? sample,region;
  @override
  void paint(Canvas canvas,Size size){
    final radius=(math.min(size.width,size.height)*.018).clamp(6.0,13.0).toDouble();
    for(var i=0;i<marks.length;i++){
      final x=(marks[i].dx*size.width).clamp(radius,math.max(radius,size.width-radius)).toDouble();
      final y=(marks[i].dy*size.height).clamp(radius,math.max(radius,size.height-radius)).toDouble();
      final p=Offset(x,y);
      canvas.drawCircle(p,radius,Paint()..color=const Color(0xff006852));
      canvas.drawCircle(p,radius,Paint()..color=Colors.white..style=PaintingStyle.stroke..strokeWidth=1.2);
      final text=TextPainter(text:TextSpan(text:'${i+1}',style:TextStyle(color:Colors.white,fontSize:radius*(i >= 99 ? .68 : .93),fontWeight:FontWeight.bold)),textDirection:TextDirection.ltr)..layout();
      text.paint(canvas,p-Offset(text.width/2,text.height/2));text.dispose();
    }
    if(region!=null){
      final b=Rect.fromLTRB(region!.left*size.width,region!.top*size.height,region!.right*size.width,region!.bottom*size.height);
      canvas.drawRect(b,Paint()..color=Colors.orange..style=PaintingStyle.stroke..strokeWidth=2);
    }
    if(sample!=null){
      final box=Rect.fromLTRB(sample!.left*size.width,sample!.top*size.height,sample!.right*size.width,sample!.bottom*size.height);
      canvas.drawRect(box,Paint()..color=const Color(0x2240e0a0));
      canvas.drawRect(box,Paint()..color=Colors.tealAccent..style=PaintingStyle.stroke..strokeWidth=2);
    }
  }
  @override bool shouldRepaint(covariant _CountMarkersV705 oldDelegate)=>true;
}
