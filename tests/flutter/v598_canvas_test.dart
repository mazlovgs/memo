import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tospik_pdf_app/main.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('native text preferred over OCR when available', (tester) async{
    const ch=MethodChannel('tospik/v598_test');
    final bytes=base64Decode('iVBORw0KGgoAAAANSUhEUgAAABAAAAAYCAIAAAB8wupbAAAAHUlEQVR4nGP8//8/AymAiSTVoxpGNYxqGNVAsgYAJ+gDLaR+vkEAAAAASUVORK5CYII=');
    var nativeCalls=0,ocrCalls=0;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(ch,(call)async{
      if(call.method=='pdfReaderInfo')return 1;
      if(call.method=='pdfReaderPage')return bytes;
      if(call.method=='pdfCanvasTextV598'){
        nativeCalls++;
        return [{'text':'Original','native':true,'x':.2,'y':.35,'width':.6,'height':.09}];
      }
      if(call.method=='pdfCanvasOcrV49'){ocrCalls++;return [];}
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(ch,null));
    await tester.pumpWidget(MaterialApp(locale:const Locale('tr'),supportedLocales:const [Locale('tr')],
      localizationsDelegates:GlobalMaterialLocalizations.delegates,home:Scaffold(body:PdfCanvasV48(
      channel:ch,path:'/mock.pdf',name:'mock.pdf',operation:'edit',values:{},
      pickImage:()async=>null,save:()async{},changeFile:()async{},onBusy:(_){},busy:false,error:''))));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Metni değiştir'));await tester.pumpAndSettle();
    expect(nativeCalls,1);expect(ocrCalls,0);
    expect(find.text('Düzenlemek için mavi satıra dokun.'),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
}
