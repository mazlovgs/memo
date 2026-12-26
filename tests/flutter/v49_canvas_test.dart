import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:tospik_pdf_app/main.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel=MethodChannel('tospik/v49_test');
  testWidgets('OCR selection, angle, undo and original source references', (tester) async{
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
    await tester.tap(find.byTooltip('360° döndür'));await tester.pumpAndSettle();
    final slider=find.byKey(const ValueKey('v49-angle-slider'));
    expect(slider,findsOneWidget);
    final rect=tester.getRect(slider);
    await tester.tapAt(Offset(rect.right-25,rect.center.dy));await tester.pumpAndSettle();
    final list=values['canvas'] as List;
    expect((list.first['angle'] as num).abs(),greaterThan(1));
    await tester.tap(find.byTooltip('Geri al'));await tester.pumpAndSettle();
    expect(list.first['angle'],0.0);
    await tester.tap(find.byTooltip('Yinele'));await tester.pumpAndSettle();
    expect((list.first['angle'] as num).abs(),greaterThan(1));
    await tester.tap(find.text('Metni değiştir'));await tester.pumpAndSettle();
    expect(find.text('Düzenlemek için mavi satıra dokun.'),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
}
