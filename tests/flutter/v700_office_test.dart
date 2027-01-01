import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tospik_pdf_app/main.dart';

const channel=MethodChannel('tospik/saf_picker');
ProcessedItem fixture()=>ProcessedItem(path:'/fixture.xlsx',name:'fixture.xlsx',tool:'test',mimeType:'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',createdAt:DateTime(2026));
Map<String,dynamic> sheet(int index,String text,{List<Map<String,dynamic>>? images})=>{
 'part':'xl/worksheets/sheet$index.xml','sheet':true,'fitPage':true,
 'items':[{'id':'A1','text':text,'style':0},{'id':'B1','text':'Other','style':0},{'id':'A2','text':'=LOCKED','style':0}],
 'merges':[],'widths':{'1':25,'2':25},'heights':{'1':50,'2':50},'styles':[{'font':'Arial','size':'11','color':'FF000000','fill':'FFFFFFFF','bold':false,'italic':false,'underline':false,'align':'left','borders':0,'wrap':true}],
 'locked':['A2'],if(images!=null)'inlineObjects':images,
};
void main(){
 testWidgets('applied Office draft can be restored and search selects an editable cell on another sheet',(tester)async{
  tester.view.physicalSize=const Size(400,800);tester.view.devicePixelRatio=1;
  addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
  final calls=<MethodCall>[];
  final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(channel,(call)async{
   calls.add(call);
   if(call.method=='officePreviewV679')return [sheet(1,'Original'),sheet(2,'Second target')];
   if(call.method=='officeDraftV700'){
    final op=(call.arguments as Map)['op'];
    if(op=='open')return {'token':'fixture-token','payload':jsonEncode({'xl/worksheets/sheet1.xml':{'A1':'Recovered text'}})};
    if(op=='clear')return true;
   }
   return null;
  });
  addTearDown(()=>messenger.setMockMethodCallHandler(channel,null));
  await tester.pumpWidget(MaterialApp(home:officeEditorV692(fixture(),(){})));
  // load() awaits the recovery decision while its indeterminate progress
  // indicator is still mounted. Waiting for all frames to settle here would
  // deadlock the test: first wait for the dialog, then make the decision.
  final recoveryTitle=find.text('Kaydedilmemiş düzenleme bulundu');
  for(var i=0;i<100&&recoveryTitle.evaluate().isEmpty;i++){
    await tester.pump(const Duration(milliseconds:20));
  }
  expect(recoveryTitle,findsOneWidget);
  await tester.pump(const Duration(milliseconds:350));
  await tester.tap(find.text('Kurtar'));await tester.pumpAndSettle();
  expect(find.text('Recovered text'),findsOneWidget);
  await tester.tap(find.byKey(const ValueKey('office-search-v700')));await tester.pumpAndSettle();
  await tester.enterText(find.byKey(const ValueKey('office-search-input-v700')),'Second target');await tester.pumpAndSettle();
  // The query is also rendered by EditableText; select the result tile,
  // not the search input. Verify the destination before applying edits.
  final result=find.widgetWithText(ListTile,'Second target');
  expect(result,findsOneWidget);
  expect(find.descendant(of:result,matching:find.text('Sayfa 2 · A1')),findsOneWidget);
  await tester.tap(result);await tester.pumpAndSettle();
  expect(find.byKey(const ValueKey('office-search-input-v700')),findsNothing);
  expect(tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip,'Sayfa 2')).selected,isTrue);
  expect(tester.widget<TextField>(find.byType(TextField)).controller!.text,'Second target');
  await tester.enterText(find.byType(TextField),'Updated target');await tester.pumpAndSettle();
  await tester.tap(find.byTooltip('Tamam'));await tester.pumpAndSettle();
  final writes=calls.where((c)=>c.method=='officeDraftV700'&&(c.arguments as Map)['op']=='write').toList();
  expect(writes,isNotEmpty);
  final payload=jsonDecode((writes.last.arguments as Map)['payload'] as String) as Map;
  expect(payload['xl/worksheets/sheet1.xml']['A1'],'Recovered text');
  expect(payload['xl/worksheets/sheet2.xml']['A1'],'Updated target');
  expect(tester.takeException(),isNull);
 });
 testWidgets('cropping a drawing records crop parameters in the Office edit journal',(tester)async{
  tester.view.physicalSize=const Size(420,850);tester.view.devicePixelRatio=1;
  addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
  final writes=<String>[];
  final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final bytes=base64Decode('iVBORw0KGgoAAAANSUhEUgAAABAAAAAMCAIAAADkharWAAAAF0lEQVR4nGOUawpgIAUwkaR6VMMI0gAAQygBCPu/1XMAAAAASUVORK5CYII=');
  messenger.setMockMethodCallHandler(channel,(call)async{
   if(call.method=='officePreviewV679')return [sheet(1,'Picture',images:[{'kind':'image','id':'rId1','drawingPart':'xl/drawings/drawing1.xml','mediaPath':'xl/media/source1_1.png','row':0,'col':0,'dx':0.0,'dy':0.0,'w':100.0,'h':60.0,'rotation':0.0,'cropV700':[0,0,0,0]}])];
   if(call.method=='officeMediaPageV689')return <String,Uint8List>{'xl/media/source1_1.png':bytes};
   if(call.method=='officeDraftV700'){
    final a=call.arguments as Map;
    if(a['op']=='open')return {'token':'fixture-token','payload':''};
    if(a['op']=='write')writes.add(a['payload'] as String);
    if(a['op']=='clear')return true;
   }
   return null;
  });
  addTearDown(()=>messenger.setMockMethodCallHandler(channel,null));
  await tester.pumpWidget(MaterialApp(home:officeEditorV692(fixture(),(){})));await tester.pumpAndSettle();
  expect(find.byType(Image),findsOneWidget);
  await tester.tap(find.byType(Image));await tester.pumpAndSettle();
  await tester.tap(find.text('Kırp'));await tester.pumpAndSettle();
  final first=find.byType(Slider).first;
  await tester.tapAt(tester.getCenter(first));await tester.pumpAndSettle();
  await tester.tap(find.text('Uygula'));await tester.pumpAndSettle();
  expect(writes,isNotEmpty);
  final payload=jsonDecode(writes.last) as Map;
  final geometry=(payload['xl/drawings/drawing1.xml']['rId1'] as String).split(',');
  expect(geometry.length,11);
  expect(int.parse(geometry[7]),greaterThan(0));
  expect(tester.takeException(),isNull);
 });
}
