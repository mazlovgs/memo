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
  testWidgets('OCR result is editable and exports actual corrected text without translation',(tester)async{
    const ch=MethodChannel('tospik/v685_ocr');
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final calls=<String>[];
    messenger.setMockMethodCallHandler(ch,(call)async{
      calls.add(call.method);
      if(call.method=='exportExtractedTextV685'){expect(call.arguments['text'],'Corrected text');expect(call.arguments['format'],'txt');return '/ocr.txt';}
      if(call.method=='saveFile'){expect(call.arguments['fileName'],'Tospik-OCR.txt');return true;}
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(ch,null));
    await tester.pumpWidget(MaterialApp(home:extractedTextPageV685('Hallo',ch)));
    await tester.pumpAndSettle();
    final editor=find.byKey(const ValueKey('ocr-result-v685'));
    expect(tester.widget<TextField>(editor).controller!.text,'Hallo');
    await tester.enterText(editor,'Corrected text');await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('ocr-export-v685')));await tester.pumpAndSettle();
    await tester.tap(find.text('TXT'));await tester.pumpAndSettle();
    expect(calls,['exportExtractedTextV685','saveFile']);expect(tester.takeException(),isNull);
  });
  testWidgets('OCR share and restore retains original and does not request models',(tester)async{
    const ch=MethodChannel('tospik/v685_ocr_share');
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final calls=<String>[];
    messenger.setMockMethodCallHandler(ch,(call)async{calls.add(call.method);if(call.method=='shareText')expect(call.arguments['text'],'Edited');return null;});
    addTearDown(()=>messenger.setMockMethodCallHandler(ch,null));
    await tester.pumpWidget(MaterialApp(home:extractedTextPageV685('Original',ch)));
    await tester.pumpAndSettle();
    final editor=find.byKey(const ValueKey('ocr-result-v685'));
    await tester.enterText(editor,'Edited');await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.share));await tester.pumpAndSettle();
    expect(calls,['shareText']);
    await tester.tap(find.byIcon(Icons.restart_alt));await tester.pumpAndSettle();
    expect(tester.widget<TextField>(editor).controller!.text,'Original');expect(tester.takeException(),isNull);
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
