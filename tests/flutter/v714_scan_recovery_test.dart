import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tospik_pdf_app/main.dart';

void main(){
  test('reviewed scan snapshot restores media, page order, geometry and accepted edits',(){
    final first=ScanPageDraft(id:'one',sourcePath:'/cache/a.jpg',processedPreviewPath:'/cache/p.jpg',
      filter:'photo',rotateDeg:90,contrast:1.3,brightness:.12,distortionEnabled:true,watermarkText:'Local',signaturePath:'/cache/s.png',
      signatureXV675:.3,signatureYV675:.6,signatureWidthV675:.45,signatureAngleV701:23,
      sharpenV675:true,inkOnlyV675:true,stampV674:'2027-01-01',
      corners:const [Offset(.1,.2),Offset(.9,.1),Offset(.8,.9),Offset(.2,.8)],
      captureSeed:const [Offset.zero,Offset(1,0),Offset(1,1),Offset(0,1)],captureFallback:true,captureAnalyzed:true,softFocus:true,
      textOverlays:const [TextOverlayItem(text:'Sample',normalizedPos:Offset(.2,.3),fontSize:24,color:Color(0xff123456))],
      eraseRegionsV674:const [Rect.fromLTRB(.1,.2,.3,.4)],eraseBrushV683:const [ScanBrushV683([Offset(.2,.4),Offset(.3,.5)],.02)]);
    final copy=duplicateScanPageV693(first,'two');
    final payload=scanDraftPayloadV714([copy,first],'Word');
    final paths=scanDraftMediaV714([copy,first]);
    expect(paths.toSet(),{'/cache/a.jpg','/cache/p.jpg','/cache/s.png'});
    final restored=scanDraftRestoreV714(payload,{for(final path in paths)path:path.replaceFirst('/cache','/private')});
    expect(restored.profile,'Word');expect(restored.pages.map((p)=>p.id),['two','one']);
    final p=restored.pages.last;
    expect(p.sourcePath,'/private/a.jpg');expect(p.processedPreviewPath,'/private/p.jpg');expect(p.signaturePath,'/private/s.png');
    expect(p.corners,first.corners);expect(p.captureSeed,first.captureSeed);expect(p.captureFallback,isTrue);expect(p.captureAnalyzed,isTrue);expect(p.softFocus,isTrue);
    expect(p.rotateDeg,90);expect(p.filter,'photo');expect(p.contrast,1.3);expect(p.brightness,.12);expect(p.distortionEnabled,isTrue);
    expect(p.signatureAngleV701,23);expect(p.signatureXV675,.3);expect(p.signatureYV675,.6);expect(p.signatureWidthV675,.45);
    expect(p.sharpenV675,isTrue);expect(p.inkOnlyV675,isTrue);expect(p.watermarkText,'Local');expect(p.stampV674,'2027-01-01');
    expect(p.eraseRegionsV674,first.eraseRegionsV674);expect(p.eraseBrushV683.single.points,first.eraseBrushV683.single.points);expect(p.eraseBrushV683.single.radius,.02);
    expect(p.textOverlays.single.text,'Sample');expect(p.textOverlays.single.fontSize,24);expect(p.textOverlays.single.color,const Color(0xff123456));
    expect(()=>scanDraftRestoreV714(payload,{}),throwsFormatException);
    final malformed=jsonDecode(payload) as Map<String,dynamic>;malformed['version']=2;
    expect(()=>scanDraftRestoreV714(jsonEncode(malformed),{}),throwsFormatException);
  });
}
