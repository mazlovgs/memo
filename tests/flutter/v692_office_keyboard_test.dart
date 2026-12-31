import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tospik_pdf_app/main.dart';
void main(){
 testWidgets('worksheet selection and formatting survive keyboard without collapsing document',(tester)async{
  tester.view.physicalSize=const Size(360,720);
  tester.view.devicePixelRatio=1;
  addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);addTearDown(tester.view.resetViewInsets);
  const channel=MethodChannel('tospik/saf_picker');
  final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(channel,(call)async{
   if(call.method=='officePreviewV679')return [{'part':'xl/worksheets/sheet1.xml','sheet':true,'fitPage':true,
    'items':[{'id':'A1','text':'Alpha','style':0},{'id':'B1','text':'Beta','style':0},{'id':'A2','text':'Name','style':0}],
    'merges':[],'widths':{'1':18,'2':18},'heights':{'1':28,'2':28},'styles':[{'font':'Arial','size':'11','color':'FF000000','fill':'FFFFFFFF','bold':false,'italic':false,'underline':false,'align':'left'}],'locked':[]}];
   return null;
  });
  addTearDown(()=>messenger.setMockMethodCallHandler(channel,null));
  final item=ProcessedItem(path:'/fixture.xlsx',name:'fixture.xlsx',tool:'test',mimeType:'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',createdAt:DateTime(2026));
  await tester.pumpWidget(MaterialApp(home:officeEditorV692(item,(){})));await tester.pumpAndSettle();
  await tester.tap(find.text('Alpha'));await tester.pumpAndSettle();
  expect(find.byType(TextField),findsOneWidget);
  expect(find.text('11 pt'),findsOneWidget);
  final before=tester.getRect(find.text('Beta')).width;
  await tester.enterText(find.byType(TextField),'Edited');
  tester.view.viewInsets=const FakeViewPadding(bottom:290);await tester.pumpAndSettle();
  expect(tester.widget<TextField>(find.byType(TextField)).controller!.text,'Edited');
  expect(tester.getRect(find.text('Beta')).width,closeTo(before,1));
  expect(tester.takeException(),isNull);
  tester.view.resetViewInsets();FocusManager.instance.primaryFocus?.unfocus();await tester.pumpAndSettle();
  await tester.tap(find.byTooltip('Tamam'));await tester.pumpAndSettle();
  expect(find.text('Edited'),findsOneWidget);
  expect(tester.takeException(),isNull);
 });
}
