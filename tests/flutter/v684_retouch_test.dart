import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tospik_pdf_app/main.dart';
void main(){
  testWidgets('pinch does not erase; mixed brush and area history retains coordinates',(tester)async{
    final folder=Directory.systemTemp.createTempSync('retouch684');
    addTearDown(()=>folder.deleteSync(recursive:true));
    final file=File('${folder.path}/page.png')..writeAsBytesSync(base64Decode('iVBORw0KGgoAAAANSUhEUgAAABAAAAAYCAIAAAB8wupbAAAAHUlEQVR4nGP8//8/AymAiSTVoxpGNYxqGNVAsgYAJ+gDLaR+vkEAAAAASUVORK5CYII='));
    final page=ScanPageDraft(id:'a',sourcePath:file.path,eraseBrushV683:[const ScanBrushV683([Offset(.2,.2)],.02)]);
    await tester.runAsync(()async{
      await tester.pumpWidget(MaterialApp(home:scanRetouchPageV684(page,(draft,{maxSide})async=>file.path)));
      for(var i=0;i<15;i++){await Future<void>.delayed(const Duration(milliseconds:25));await tester.pump();}
    });
    final surface=find.byKey(const ValueKey('retouch-surface-v684'));
    expect(surface,findsOneWidget);
    final center=tester.getCenter(surface);
    final a=await tester.startGesture(center-const Offset(20,0),pointer:1);
    final b=await tester.startGesture(center+const Offset(20,0),pointer:2);
    await a.moveBy(const Offset(-35,0));await tester.pump();
    await b.moveBy(const Offset(35,0));await tester.pump();
    await a.up();await b.up();await tester.pumpAndSettle();
    expect(page.eraseBrushV683,hasLength(1));
    expect(page.eraseRegionsV674,isEmpty);
    await tester.tap(find.byType(ChoiceChip).last);await tester.pump();
    await tester.dragFrom(center-const Offset(20,20),const Offset(50,50));await tester.pumpAndSettle();
    expect(page.eraseRegionsV674,hasLength(1));
    expect(page.eraseBrushV683,hasLength(1));
    await tester.tap(find.byIcon(Icons.undo));await tester.pumpAndSettle();
    expect(page.eraseRegionsV674,isEmpty);
    expect(page.eraseBrushV683,hasLength(1));
    await tester.tap(find.byIcon(Icons.redo));await tester.pumpAndSettle();
    expect(page.eraseRegionsV674,hasLength(1));
    expect(tester.takeException(),isNull);
  });
}
