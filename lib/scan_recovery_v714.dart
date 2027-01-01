part of 'main.dart';

// Snapshot the accepted page state, not the live camera surface. Paths are
// separately copied by Android to private, non-backed-up storage.
String scanDraftPayloadV714(List<ScanPageDraft> pages,String? profile)=>jsonEncode({
  'version':1,'profile':profile,'pages':[
    for(final p in pages){
      'id':p.id,'source':p.sourcePath,'preview':p.processedPreviewPath,'filter':p.filter,
      'rotate':p.rotateDeg,'contrast':p.contrast,'brightness':p.brightness,'distortion':p.distortionEnabled,
      'watermark':p.watermarkText,'signature':p.signaturePath,'signatureX':p.signatureXV675,
      'signatureY':p.signatureYV675,'signatureWidth':p.signatureWidthV675,'signatureAngle':p.signatureAngleV701,
      'inkOnly':p.inkOnlyV675,'sharpen':p.sharpenV675,'stamp':p.stampV674,
      'corners':[for(final c in p.corners)[c.dx,c.dy]],
      'seed':[for(final c in p.captureSeed)[c.dx,c.dy]],
      'fallback':p.captureFallback,'analyzed':p.captureAnalyzed,'softFocus':p.softFocus,
      'overlays':[for(final o in p.textOverlays){'text':o.text,'pos':[o.normalizedPos.dx,o.normalizedPos.dy],'size':o.fontSize,'color':o.color.toARGB32()}],
      'erase':[for(final r in p.eraseRegionsV674)[r.left,r.top,r.right,r.bottom]],
      'brush':[for(final b in p.eraseBrushV683)b.toMap()],
    },
  ],
});
List<String> scanDraftMediaV714(List<ScanPageDraft> pages){
  final paths=<String>{};
  for(final p in pages){
    paths.add(p.sourcePath);
    if(p.processedPreviewPath!=null)paths.add(p.processedPreviewPath!);
    if(p.signaturePath!=null)paths.add(p.signaturePath!);
  }
  return paths.toList();
}

({String? profile,List<ScanPageDraft> pages}) scanDraftRestoreV714(String payload,Map<String,String> paths){
  final root=jsonDecode(payload) as Map<String,dynamic>;
  if(root['version']!=1)throw const FormatException('Unknown scan snapshot');
  final rows=root['pages'] as List;
  if(rows.isEmpty||rows.length>200)throw const FormatException('Invalid scan pages');
  Offset point(dynamic raw){final p=raw as List;return Offset((p[0] as num).toDouble(),(p[1] as num).toDouble());}
  List<Offset> points(dynamic raw)=>(raw as List).map(point).toList();
  String? media(dynamic key){if(key==null)return null;final path=paths[key];if(path==null||path.isEmpty)throw const FormatException('Missing scan snapshot media');return path;}
  final pages=<ScanPageDraft>[];
  for(final raw in rows){
    final p=raw as Map<String,dynamic>;
    final corners=points(p['corners']);
    if(!_validScanQuad(corners))throw const FormatException('Invalid scan snapshot corners');
    pages.add(ScanPageDraft(id:p['id'] as String,sourcePath:media(p['source'])!,processedPreviewPath:media(p['preview']),
      filter:p['filter'] as String,rotateDeg:p['rotate'] as int,contrast:(p['contrast'] as num).toDouble(),brightness:(p['brightness'] as num).toDouble(),
      distortionEnabled:p['distortion']==true,watermarkText:p['watermark'] as String?,signaturePath:media(p['signature']),
      signatureXV675:(p['signatureX'] as num).toDouble(),signatureYV675:(p['signatureY'] as num).toDouble(),
      signatureWidthV675:(p['signatureWidth'] as num).toDouble(),signatureAngleV701:(p['signatureAngle'] as num).toDouble(),
      inkOnlyV675:p['inkOnly']==true,sharpenV675:p['sharpen']==true,stampV674:p['stamp'] as String?,corners:corners,captureSeed:points(p['seed']),
      captureFallback:p['fallback']==true,captureAnalyzed:p['analyzed']==true,softFocus:p['softFocus']==true,
      textOverlays:[for(final o in p['overlays'] as List)TextOverlayItem(text:o['text'] as String,normalizedPos:point(o['pos']),fontSize:(o['size'] as num).toDouble(),color:Color(o['color'] as int))],
      eraseRegionsV674:[for(final r in p['erase'] as List)Rect.fromLTRB((r[0] as num).toDouble(),(r[1] as num).toDouble(),(r[2] as num).toDouble(),(r[3] as num).toDouble())],
      eraseBrushV683:[for(final b in p['brush'] as List)ScanBrushV683(points(b['points']),(b['radius'] as num).toDouble())],
    ));
  }
  return (profile:root['profile'] as String?,pages:pages);
}
