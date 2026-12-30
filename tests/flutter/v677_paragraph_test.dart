import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:tospik_pdf_app/main.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('OCR paragraph retains text with keyboard and validates preview', (tester) async{
    const ch=MethodChannel('tospik/v677_test');
    final bytes=base64Decode('iVBORw0KGgoAAAANSUhEUgAAABAAAAAYCAIAAAB8wupbAAAAHUlEQVR4nGP8//8/AymAiSTVoxpGNYxqGNVAsgYAJ+gDLaR+vkEAAAAASUVORK5CYII=');
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    Map? trial;
    messenger.setMockMethodCallHandler(ch,(call)async{
      if(call.method=='pdfReaderInfo')return 1;
      if(call.method=='pdfReaderPage')return bytes;
      if(call.method=='pdfCanvasTextV598')return [];
      if(call.method=='pdfCanvasOcrV49')return [{'text':'ZIP CODE','x':.2,'y':.35,'width':.3,'height':.06,'background':0xffffff}];
      if(call.method=='editPdfV44Preview'){trial=call.arguments as Map;return bytes;}
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(ch,null));
    addTearDown(tester.view.resetViewInsets);
    final values=<String,dynamic>{};
    await tester.pumpWidget(MaterialApp(locale:const Locale('tr'),supportedLocales:const [Locale('tr')],
      localizationsDelegates:GlobalMaterialLocalizations.delegates,home:Scaffold(body:PdfCanvasV48(
      channel:ch,path:'/mock.pdf',name:'mock.pdf',operation:'edit',values:values,
      pickImage:()async=>null,save:()async{},changeFile:()async{},onBusy:(_){},busy:false,error:''))));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Metni değiştir'));await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('ocr-region-V677-0.2-0.35')));await tester.pumpAndSettle();
    tester.view.viewInsets=const FakeViewPadding(bottom:220);
    await tester.pumpAndSettle();
    final field=find.byType(TextFormField);
    const long='ZIP CODE revised long text\nSecond line';
    await tester.enterText(field,long);await tester.pumpAndSettle();
    expect(tester.widget<TextFormField>(field).controller!.text,long);
    expect(tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,isTrue);
    tester.view.resetViewInsets();await tester.pumpAndSettle();
    await tester.tap(find.text('Görsel düzeltmeyi uygula'));await tester.pumpAndSettle();
    expect(trial,isNotNull);
    final row=(values['canvas'] as List).single as Map;
    expect(row['text'],long);expect(row['paragraphWidthV673'],isNotNull);
    expect(row['find'],'ZIP CODE');
    expect(find.widgetWithText(InputChip,'ZIP CODE'),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
}
