import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tospik_pdf_app/main.dart';
void main(){
 testWidgets('drawing end bounds extend sheet beyond text cells',(tester)async{
  tester.view.physicalSize=const Size(360,720);
  tester.view.devicePixelRatio=1;
  addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
  const channel=MethodChannel('tospik/saf_picker');
  final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(channel,(call)async{
    if(call.method=='officePreviewV679')return [{'part':'xl/worksheets/sheet1.xml','sheet':true,'fitPage':true,
      'items':[{'id':'A1','text':'Title'}],'merges':[],'widths':{'1':10,'2':10,'3':10},'heights':{},'styles':[],'locked':[],
      'inlineObjects':[{'row':1,'col':1,'endRow':5,'endCol':3,'dx':0.0,'dy':0.0,'mediaPath':'xl/media/test.png'}]}];
    if(call.method=='officeMediaPageV689')return <String,Uint8List>{};
    return null;
  });
  addTearDown(()=>messenger.setMockMethodCallHandler(channel,null));
  final item=ProcessedItem(path:'/fixture.xlsx',name:'fixture.xlsx',tool:'test',mimeType:'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',createdAt:DateTime(2026));
  await tester.pumpWidget(MaterialApp(home:officeEditorV692(item,(){})));await tester.pumpAndSettle();
  expect(find.text('C'),findsOneWidget);
  expect(find.text('5'),findsOneWidget);
  expect(find.byIcon(Icons.image_not_supported_outlined),findsOneWidget);
  expect(tester.takeException(),isNull);
 });
}
