part of 'main.dart';

// Normalized convex quad, with a much smaller minimum than document crops.
// A small keyboard key can cover less than 0.1% of the photograph.
bool countValidQuadV712(List<Offset> q){
  if(q.length!=4||q.any((v)=>!v.dx.isFinite||!v.dy.isFinite||v.dx<0||v.dx>1||v.dy<0||v.dy>1))return false;
  var area=0.0;
  for(var i=0;i<4;i++){
    final a=q[i],b=q[(i+1)%4],c=q[(i+2)%4],ab=b-a,bc=c-b;
    if(ab.distance<.001||ab.dx*bc.dy-ab.dy*bc.dx<=1e-8)return false;
    area+=a.dx*b.dy-b.dx*a.dy;
  }
  return area>1e-6;
}
bool countContainsV712(List<Offset> q,Offset p){
  if(!countValidQuadV712(q)||!p.dx.isFinite||!p.dy.isFinite)return false;
  for(var i=0;i<4;i++){final a=q[i],b=q[(i+1)%4];if((b.dx-a.dx)*(p.dy-a.dy)-(b.dy-a.dy)*(p.dx-a.dx)<-1e-8)return false;}return true;
}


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
  bool _automaticV712=true;
  List<Offset>? _sampleQuadV712,_regionQuadV712,_beforeSampleQuadV712,_beforeRegionQuadV712;
  int? _handleV712;
  Offset? _quadStartV712;
  List<Offset>? get _activeQuadV712=>_mode=='region'?_regionQuadV712:_sampleQuadV712;
  List<Offset> _rectQuadV712(Rect r)=>[r.topLeft,r.topRight,r.bottomRight,r.bottomLeft];
  Rect _quadBoundsV712(List<Offset> q)=>Rect.fromLTRB(q.map((v)=>v.dx).reduce((a,b)=>a<b?a:b),q.map((v)=>v.dy).reduce((a,b)=>a<b?a:b),q.map((v)=>v.dx).reduce((a,b)=>a>b?a:b),q.map((v)=>v.dy).reduce((a,b)=>a>b?a:b));
  Offset _clampPointV712(Offset v)=>Offset(v.dx.clamp(0.0,1.0).toDouble(),v.dy.clamp(0.0,1.0).toDouble());
  void _setQuadV712(List<Offset> q){
    if(!countValidQuadV712(q))return;
    _message=null;
    if(_mode=='region'){_regionQuadV712=q;_regionV711=_quadBoundsV712(q);}
    else{_sampleQuadV712=q;_sample=_quadBoundsV712(q);}
  }
  void _selectV712(String mode){setState((){_mode=mode;_navigateV710=false;_message=null;
    if(mode=='region'&&_regionQuadV712==null){_setQuadV712(_rectQuadV712(const Rect.fromLTRB(.03,.03,.97,.97)));}
  });}
  void _clearSelectionV712(){setState((){if(_mode=='region'){_regionV711=null;_regionQuadV712=null;}else{_sample=null;_sampleQuadV712=null;}_message=null;});}
  Future<void> _settingsV712()async{
    final choice=await showModalBottomSheet<int>(context:context,builder:(ctx)=>SafeArea(child:Column(mainAxisSize:MainAxisSize.min,children:[
      ListTile(title:Text(tr('Otomatik (önerilen)','Automatic (recommended)','Automatisch (empfohlen)')),trailing:_automaticV712?const Icon(Icons.check):null,onTap:()=>Navigator.pop(ctx,0)),
      ListTile(title:Text(tr('Geometrik sayım (deneysel)','Geometric count (experimental)','Geometrische Zählung (experimentell)')),trailing:!_automaticV712&&_contourV711?const Icon(Icons.check):null,onTap:()=>Navigator.pop(ctx,1)),
      ListTile(title:Text(tr('Benzer şekiller','Similar shapes','Ähnliche Formen')),trailing:!_automaticV712&&!_contourV711&&_shapeV706?const Icon(Icons.check):null,onTap:()=>Navigator.pop(ctx,2)),
      ListTile(title:Text(tr('Birebir benzerlik','Exact similarity','Exakte Ähnlichkeit')),trailing:!_automaticV712&&!_contourV711&&!_shapeV706?const Icon(Icons.check):null,onTap:()=>Navigator.pop(ctx,3)),
    ])));
    if(!mounted||choice==null)return;setState((){_automaticV712=choice==0;_contourV711=choice==1;_shapeV706=choice!=3;});
  }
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
    _beforeSampleQuadV712=_sampleQuadV712;_beforeRegionQuadV712=_regionQuadV712;
    _handleV712=null;_quadStartV712=_start;
    if(!_navigateV710&&!_multiGestureV710&&(_mode=='sample'||_mode=='region')){
      final q=_activeQuadV712;
      if(q!=null){
        final rect=_viewRectV710(s);
        Offset screen(Offset v)=>rect.topLeft+Offset(v.dx*rect.width,v.dy*rect.height);
        var best=26.0;
        for(var i=0;i<4;i++){final dist=(screen(q[i])-d.localFocalPoint).distance;if(dist<best){best=dist;_handleV712=i;}}
        if(_handleV712==null){for(var i=0;i<4;i++){final mid=(q[i]+q[(i+1)%4])/2;final dist=(screen(mid)-d.localFocalPoint).distance;if(dist<best){best=dist;_handleV712=i+4;}}}
      }
    }
  }
  void _scaleUpdateV710(ScaleUpdateDetails d,Size s){
    if(_busy||_lastFocalV710==null||s.width<=0||s.height<=0)return;
    final focal=d.localFocalPoint;
    if(d.pointerCount!=_lastPointersV710){
      if(d.pointerCount>1&&!_multiGestureV710){_multiGestureV710=true;setState((){_sample=_beforeGestureV710;_regionV711=_beforeRegionV711;_sampleQuadV712=_beforeSampleQuadV712;_regionQuadV712=_beforeRegionQuadV712;});}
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
     }else if((_mode=='region'||_mode=='sample')&&_start!=null){
      final target=_imagePointV710(focal,s),old=_mode=='region'?_beforeRegionQuadV712:_beforeSampleQuadV712;
      final handle=_handleV712;
      if(handle!=null&&old!=null){
        final q=List<Offset>.of(old),delta=target-(_quadStartV712??target);
        if(handle<4){q[handle]=_clampPointV712(old[handle]+delta);}
        else{final a=handle-4,b=(a+1)%4;q[a]=_clampPointV712(old[a]+delta);q[b]=_clampPointV712(old[b]+delta);}
        setState(()=>_setQuadV712(q));
      }else{setState(()=>_setQuadV712(_rectQuadV712(Rect.fromPoints(_start!,target))));}
    }
    _lastFocalV710=focal;_lastScaleV710=d.scale;
  }
  void _scaleEndV710(ScaleEndDetails d){_lastFocalV710=null;_start=null;_multiGestureV710=false;_handleV712=null;_quadStartV712=null;}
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
    final region=_regionV711??const Rect.fromLTRB(0,0,1,1);
    final regionValues=[region.left,region.top,region.right,region.bottom];
    final regionQuad=_regionQuadV712??_rectQuadV712(region);
    final sampleQuad=_sampleQuadV712??_rectQuadV712(sample);
    if(sampleQuad.any((p)=>!countContainsV712(regionQuad,p))){
      setState(()=>_message=tr('Örneği kapsayan sayım alanını seçin.','Select a search area containing the example.','Suchbereich mit Beispiel wählen.'));return;
    }
    final id="${DateTime.now().microsecondsSinceEpoch}-${identityHashCode(this)}";
    setState((){_busy=true;_message=null;_requestV706=id;});
    try{
      // Same oriented source for detection and output; preview is only a scaled representation.
      final data=await widget.channel.invokeMapMethod<String,dynamic>('countObjectsV705',{
        'path':widget.path,'selection':[sample.left,sample.top,sample.right,sample.bottom],'contourV711':_automaticV712||_contourV711,'regionV711':regionValues,'regionQuadV712':regionQuad.expand((p)=>[p.dx,p.dy]).toList(),'sampleQuadV712':sampleQuad.expand((p)=>[p.dx,p.dy]).toList(),'automaticV712':_automaticV712,'threshold':_threshold,'shapeV706':_shapeV706,'requestIdV706':id}).timeout(const Duration(seconds:15));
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
        key:const ValueKey('count-canvas-v710'),behavior:HitTestBehavior.opaque,dragStartBehavior:DragStartBehavior.down,
        onTapUp:!_busy&&!_navigateV710&&_mode!='sample'&&_mode!='region'?(d)=>_editMarker(_scenePointV710(d.localPosition,size),rect.size):null,
        onScaleStart:_busy?null:(d)=>_scaleStartV710(d,size),
        onScaleUpdate:_busy?null:(d)=>_scaleUpdateV710(d,size),
        onScaleEnd:_busy?null:_scaleEndV710,
        child:ClipRect(child:Stack(clipBehavior:Clip.hardEdge,children:[
          Positioned.fromRect(rect:rect,child:Stack(fit:StackFit.expand,children:[
            Image.file(File(_preview!),fit:BoxFit.fill,errorBuilder:(_,__,___)=>Center(child:Text(tr('Görsel yok','Image unavailable','Bild fehlt')))),
            IgnorePointer(child:CustomPaint(painter:_CountMarkersV705(List<Offset>.of(_marks),(_mode=='sample'||_mode=='region')?_sampleQuadV712:null,_regionQuadV712,_mode))),
          ])),
        ])),
      )));
    });
  }
  @override
  Widget build(BuildContext context){
    return Scaffold(
      appBar:AppBar(title:Text(tr('Akıllı Sayım','Smart Count','Smart zählen')),actions:[IconButton(tooltip:tr('Gelişmiş ayarlar','Advanced settings','Erweiterte Einstellungen'),onPressed:_busy?null:_settingsV712,icon:const Icon(Icons.tune)),IconButton(tooltip:tr('Geri al','Undo','Rückgängig'),onPressed:_busy||_history.isEmpty?null:_undo,icon:const Icon(Icons.undo))]),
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
          ChoiceChip(label:Text(tr('Nesne seç','Select object','Objekt wählen')),selected:_mode=='sample'&&!_navigateV710,onSelected:_busy||_preview==null?null:(_)=>_selectV712('sample')),
          ChoiceChip(label:Text(tr('Alan seç','Select area','Bereich wählen')),selected:_mode=='region'&&!_navigateV710,onSelected:_busy||_preview==null?null:(_)=>_selectV712('region')),
          ChoiceChip(label:Text(tr('Ekle','Add','Hinzufügen')),selected:_mode=='add'&&!_navigateV710,onSelected:_busy||_preview==null?null:(_)=>setState((){_mode='add';_navigateV710=false;})),
          ChoiceChip(label:Text(tr('Sil','Remove','Entfernen')),selected:_mode=='remove'&&!_navigateV710,onSelected:_busy||_preview==null?null:(_)=>setState((){_mode='remove';_navigateV710=false;})),
        ])),
        if(_mode=='sample'||_mode=='region')Padding(padding:const EdgeInsets.symmetric(horizontal:12),child:Column(children:[
          Text(_mode=='region'?tr('Köşeleri veya kenarları sürükle. Alan seçmek isteğe bağlıdır.','Drag corners or edges. Selecting an area is optional.','Ecken oder Kanten ziehen. Bereich ist optional.'):tr('Bir nesnenin etrafına kutu çiz; köşeleri veya kenarları ayarla.','Draw around one object, then adjust corners or edges.','Ein Objekt umrahmen, dann Ecken oder Kanten anpassen.'),textAlign:TextAlign.center,style:Theme.of(context).textTheme.bodySmall),
          if(_activeQuadV712!=null)TextButton(onPressed:_busy?null:_clearSelectionV712,child:Text(tr('Seçimi sıfırla','Reset selection','Auswahl zurücksetzen'))),
          if(!_automaticV712&&!_contourV711)Row(children:[Text(tr('Eşleşme','Match','Übereinstimmung')),Expanded(child:Slider(min:.82,max:.97,divisions:15,value:_threshold,label:'${(_threshold*100).round()}%',onChanged:_busy?null:(v)=>setState(()=>_threshold=v))),Text('${(_threshold*100).round()}%')]),
        ])),
        Padding(padding:const EdgeInsets.fromLTRB(12,2,12,6),child:SizedBox(width:double.infinity,child:FilledButton.icon(onPressed:_busy||_sample==null||_sample!.isEmpty?null:_find,icon:const Icon(Icons.find_in_page_outlined),label:Text(_automaticV712?tr('Otomatik say','Count automatically','Automatisch zählen'):tr('Say','Count','Zählen'))))),
        Padding(padding:const EdgeInsets.fromLTRB(12,0,12,8),child:Row(children:[
          Expanded(child:OutlinedButton.icon(onPressed:_busy||_marks.isEmpty?null:()=>_save('PNG'),icon:const Icon(Icons.image_outlined),label:Text(tr('Görsel kaydet','Save image','Bild speichern')))),
          const SizedBox(width:8),Expanded(child:OutlinedButton.icon(onPressed:_busy||_marks.isEmpty?null:()=>_save('PDF'),icon:const Icon(Icons.picture_as_pdf_outlined),label:Text(tr('PDF kaydet','Save PDF','PDF speichern')))),
        ])),
      ])),
    );
  }
}

class _CountMarkersV705 extends CustomPainter {
  const _CountMarkersV705(this.marks,this.sample,this.region,this.mode);
  final List<Offset> marks;final List<Offset>? sample,region;final String mode;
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
    void quad(List<Offset>? q,Color color,bool active){
      if(q==null||q.length!=4)return;
      final pts=q.map((v)=>Offset(v.dx*size.width,v.dy*size.height)).toList();
      final path=Path()..addPolygon(pts,true);
      if(active)canvas.drawPath(path,Paint()..color=color.withOpacity(.10));
      canvas.drawPath(path,Paint()..color=color..style=PaintingStyle.stroke..strokeWidth=2);
      if(active){for(var i=0;i<4;i++){
        final mid=(pts[i]+pts[(i+1)%4])/2;
        canvas.drawCircle(mid,4,Paint()..color=Colors.white);canvas.drawCircle(mid,4,Paint()..color=color..style=PaintingStyle.stroke..strokeWidth=2);
        canvas.drawCircle(pts[i],7,Paint()..color=Colors.white);canvas.drawCircle(pts[i],7,Paint()..color=color..style=PaintingStyle.stroke..strokeWidth=2);
      }}
    }
    quad(region,Colors.orange,mode=='region');quad(sample,Colors.tealAccent,mode=='sample');
  }
  @override bool shouldRepaint(covariant _CountMarkersV705 oldDelegate)=>true;
}
