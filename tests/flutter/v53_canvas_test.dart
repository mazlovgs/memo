import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:tospik_pdf_app/main.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('drawing commits page coordinates and undo; word OCR flag', (tester) async{
    const channel=MethodChannel('tospik/v53_test');
    final bytes=base64Decode('iVBORw0KGgoAAAANSUhEUgAAABAAAAAYCAIAAAB8wupbAAAAHUlEQVR4nGP8//8/AymAiSTVoxpGNYxqGNVAsgYAJ+gDLaR+vkEAAAAASUVORK5CYII=');
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    bool words=false;
    messenger.setMockMethodCallHandler(channel,(call)async{
      if(call.method=='pdfReaderInfo')return 1;
      if(call.method=='pdfReaderPage')return bytes;
      if(call.method=='pdfCanvasOcrV49'){
        words=(call.arguments as Map)['words']==true;
        return [{'text':'Word','x':.2,'y':.35,'width':.2,'height':.09}];
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(channel,null));
    final values=<String,dynamic>{};
    await tester.pumpWidget(MaterialApp(locale:const Locale('tr'),supportedLocales:const [Locale('tr')],
      localizationsDelegates:GlobalMaterialLocalizations.delegates,
      home:Scaffold(body:PdfCanvasV48(
      channel:channel,path:'/mock.pdf',name:'mock.pdf',operation:'edit',
      values:values,pickImage:()async=>null,save:()async{},changeFile:()async{},
      onBusy:(_){},busy:false,error:''))));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Daha fazla'));await tester.pumpAndSettle();
    await tester.tap(find.text('Kalem'));await tester.pumpAndSettle();
    final surface=find.byKey(const ValueKey('v53-draw-surface'));
    expect(surface,findsOneWidget);
    final start=tester.getCenter(surface)-const Offset(40,40);
    final gesture=await tester.startGesture(start);
    await gesture.moveBy(const Offset(20,25));
    await gesture.moveBy(const Offset(20,25));
    await gesture.up();await tester.pumpAndSettle();
    final entries=values['canvas'] as List;
    expect(entries.single['kind'],'ink');
    expect(entries.single['page'],0);
    for(final point in entries.single['points'] as List){
      expect(point[0],inInclusiveRange(0,1));expect(point[1],inInclusiveRange(0,1));
    }
    await tester.tap(find.byTooltip('Geri al'));await tester.pumpAndSettle();
    expect(entries,isEmpty);
    await tester.tap(find.byTooltip('Daha fazla'));await tester.pumpAndSettle();
    await tester.tap(find.text('Kelime bazında tara'));await tester.pumpAndSettle();
    expect(words,isTrue);
    expect(tester.takeException(),isNull);
  });
}
