import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:tospik_pdf_app/main.dart';
void main(){
  testWidgets('style brush copies formatting only, and undo restores target style',(tester)async{
    const ch=MethodChannel('tospik/v684_style');
    final bytes=base64Decode('iVBORw0KGgoAAAANSUhEUgAAABAAAAAYCAIAAAB8wupbAAAAHUlEQVR4nGP8//8/AymAiSTVoxpGNYxqGNVAsgYAJ+gDLaR+vkEAAAAASUVORK5CYII=');
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(ch,(call)async{
      if(call.method=='pdfReaderInfo')return 1;
      if(call.method=='pdfReaderPage')return bytes;
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(ch,null));
    final values=<String,dynamic>{};
    await tester.pumpWidget(MaterialApp(locale:const Locale('tr'),supportedLocales:const [Locale('tr')],localizationsDelegates:GlobalMaterialLocalizations.delegates,home:Scaffold(body:PdfCanvasV48(channel:ch,path:'/mock.pdf',name:'mock.pdf',operation:'edit',values:values,pickImage:()async=>null,save:()async{},changeFile:()async{},onBusy:(_){},busy:false,error:''))));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('style-brush-v685')),findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('style-brush-v685')));await tester.pumpAndSettle();
    expect(find.byType(SnackBar),findsOneWidget);
    ScaffoldMessenger.of(tester.element(find.byType(PdfCanvasV48))).hideCurrentSnackBar();
    await tester.pumpAndSettle();
    Future<void> add(String text)async{
      await tester.tap(find.text('Metin ekle'));await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField),text);
      await tester.tap(find.text('Ekle'));await tester.pumpAndSettle();
    }
    await add('Source');
    final list=values['canvas'] as List;
    list.first['color']=0x1565c0;
    list.first['boldV666']=true;
    await tester.tap(find.byKey(const ValueKey('style-copy-v684')));await tester.pumpAndSettle();
    await add('Target');
    final target=list.last;
    expect(target['color'],0x111111);
    await tester.tap(find.byKey(const ValueKey('style-apply-v684')));await tester.pumpAndSettle();
    expect(target['color'],0x1565c0);
    expect(target['boldV666'],true);
    expect(target['text'],'Target');
    await tester.tap(find.byTooltip('Geri al'));await tester.pumpAndSettle();
    expect(list.last['color'],0x111111);
    expect(list.last['text'],'Target');
    expect(tester.takeException(),isNull);
  });
}
