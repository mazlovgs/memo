import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:tospik_pdf_app/main.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel=MethodChannel('tospik/v50_test');
  testWidgets('on-document transform handles and undo', (tester) async{
    final bytes=base64Decode('iVBORw0KGgoAAAANSUhEUgAAABAAAAAYCAIAAAB8wupbAAAAHUlEQVR4nGP8//8/AymAiSTVoxpGNYxqGNVAsgYAJ+gDLaR+vkEAAAAASUVORK5CYII=');
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel,(call)async{
      if(call.method=='pdfReaderInfo')return 1;
      if(call.method=='pdfReaderPage')return bytes;
      if(call.method=='pdfCanvasOcrV49')return [
        {'text':'Original line','x':.2,'y':.35,'width':.6,'height':.09,'background':0xffffff}
      ];
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(channel,null));
    final values=<String,dynamic>{};
    await tester.pumpWidget(MaterialApp(locale:const Locale('tr'),supportedLocales:const [Locale('tr')],
      localizationsDelegates:GlobalMaterialLocalizations.delegates,
      home:Scaffold(body:PdfCanvasV48(channel:channel,path:'/mock.pdf',name:'mock.pdf',
      operation:'edit',values:values,pickImage:()async=>null,save:()async{},changeFile:()async{},
      onBusy:(_){},busy:false,error:''))));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Metin ekle'));await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField),'V4.9 test');
    await tester.tap(find.text('Ekle'));await tester.pumpAndSettle();
    final rotate=find.byKey(const ValueKey('v50-rotate-handle'));
    final resize=find.byKey(const ValueKey('v50-resize-handle'));
    expect(rotate,findsOneWidget);
    expect(resize,findsOneWidget);
    final list=values['canvas'] as List;
    final oldScale=list.first['scale'] as num;
    await tester.drag(resize,const Offset(22,22));await tester.pumpAndSettle();
    expect((list.first['scale'] as num),greaterThan(oldScale));
    await tester.drag(rotate,const Offset(32,0));await tester.pumpAndSettle();
    expect((list.first['angle'] as num).abs(),greaterThan(1));
    await tester.tap(find.byTooltip('Geri al'));await tester.pumpAndSettle();
    expect(list.first['angle'],0.0);
    expect(tester.takeException(),isNull);
  });
}

