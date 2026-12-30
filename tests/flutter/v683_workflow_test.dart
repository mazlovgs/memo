import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tospik_pdf_app/main.dart';
void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  test('QR actions do not treat arbitrary schemes or invalid EAN as links',(){
    expect(qrActionV683('https://example.com'), 'url');
    expect(qrActionV683('javascript:alert(1)'), 'text');
    expect(qrActionV683('intent://example.com'), 'text');
    expect(qrActionV683('mailto:test@example.com'), 'mail');
    expect(qrActionV683('4006381333931'), 'product');
    expect(qrActionV683('4006381333932'), 'text');
    expect(qrActionV683('WIFI:T:WPA;S:Test;P:test;;'), 'wifi');
    expect(qrActionV683('tel:123'), 'tel');
  });
  test('brush serializes independent normalized strokes',(){
    final draft=ScanPageDraft(id:'a',sourcePath:'a');
    draft.eraseBrushV683.add(const ScanBrushV683([Offset(.2,.3),Offset(.4,.5)],.02));
    expect(draft.hasRetouchV683,isTrue);
    expect(draft.eraseBrushV683.first.toMap(),{'points':[[.2,.3],[.4,.5]],'radius':.02});
    expect(draft.eraseRegionsV674,isEmpty);
  });
  testWidgets('translation prepares models first and shows translated output',(tester)async{
    const ch=MethodChannel('tospik/v683_test');
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final calls=<String>[];
    messenger.setMockMethodCallHandler(ch,(call)async{
      calls.add(call.method);
      expect(call.arguments['wifiOnly'],false);
      if(call.method=='prepareTranslationV683')return true;
      if(call.method=='translateTextV675')return 'Çeviri metni';
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(ch,null));
    await tester.pumpWidget(MaterialApp(home:translationPageV683('Hallo',ch)));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FilledButton));await tester.pumpAndSettle();
    expect(calls,['prepareTranslationV683','translateTextV675']);
    expect(find.text('Çeviri metni'),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
  testWidgets('prepared model is reused for repeat translation',(tester)async{
    const ch=MethodChannel('tospik/v684_translation');
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    var prepared=0,translated=0;
    messenger.setMockMethodCallHandler(ch,(call)async{
      if(call.method=='prepareTranslationV683'){prepared++;return true;}
      if(call.method=='translateTextV675'){translated++;expect(call.arguments['modelsPreparedV684'],true);return 'Translated';}
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(ch,null));
    await tester.pumpWidget(MaterialApp(home:translationPageV683('Hello',ch)));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FilledButton));await tester.pumpAndSettle();
    await tester.tap(find.byType(FilledButton));await tester.pumpAndSettle();
    expect(prepared,1);expect(translated,2);expect(tester.takeException(),isNull);
  });
  testWidgets('form box opens editing immediately and keeps draft after confirming',(tester)async{
    const ch=MethodChannel('tospik/v683_form');
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final bytes=base64Decode('iVBORw0KGgoAAAANSUhEUgAAABAAAAAYCAIAAAB8wupbAAAAHUlEQVR4nGP8//8/AymAiSTVoxpGNYxqGNVAsgYAJ+gDLaR+vkEAAAAASUVORK5CYII=');
    messenger.setMockMethodCallHandler(ch,(call)async{
      if(call.method=='pdfReaderInfo')return 1;
      if(call.method=='pdfReaderPage')return bytes;
      if(call.method=='professionalV65'){
        switch(call.arguments['action']){
          case 'fields':return [];
          case 'detectFields':return [{'name':'visual/0/0','label':'Name','kind':'text','value':'','options':[],'candidate':true,'page':0,'x':.12,'y':.35,'w':.65,'h':.12}];
        }
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(ch,null));
    await tester.runAsync(()async{
      await tester.pumpWidget(MaterialApp(home:smartFormPageV683(path:'/form.pdf',channel:ch,onSubmit:(_,__){})));
      await Future<void>.delayed(const Duration(milliseconds:400));
      await tester.pump();
    });
    await tester.pumpAndSettle();
    final box=find.byKey(const ValueKey('form-box/visual/0/0'));
    expect(box,findsOneWidget);
    await tester.tap(box);await tester.pumpAndSettle();
    expect(find.byType(AlertDialog),findsOneWidget);
    await tester.enterText(find.descendant(of:find.byType(AlertDialog),matching:find.byType(TextFormField)),'Test form');
    await tester.tap(find.descendant(of:find.byType(AlertDialog),matching:find.byType(FilledButton)));await tester.pumpAndSettle();
    expect(find.descendant(of:box,matching:find.text('Test form')),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
}
