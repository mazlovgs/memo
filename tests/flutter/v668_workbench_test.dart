import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:tospik_pdf_app/main.dart';
import 'package:tospik_pdf_app/app_strings.dart';
import 'package:tospik_pdf_app/ui_strings_v472.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel=MethodChannel('tospik/v668_test');
  test('renamed tools retain stable IDs and three-language names',(){
    expect(const AppStrings('tr').tool('PDF İmzala','PDF İmzala'),'Belge İmzala');
    expect(const AppStrings('de').tool('PDF Karşılaştır','PDF Karşılaştır'),'Dokumente vergleichen');
    expect(UiStringsV472.translate('Ayrıntılı yeniden tara','en'),'Rescan in detail');
    expect(UiStringsV472.translate('Boyut analizi','de'),'Größenanalyse');
  });
  testWidgets('grouped editor preserves typed text and selected style across horizontal panels',(tester)async{
    UiStringsV472.language='tr';
    final bytes=base64Decode('iVBORw0KGgoAAAANSUhEUgAAABAAAAAYCAIAAAB8wupbAAAAHUlEQVR4nGP8//8/AymAiSTVoxpGNYxqGNVAsgYAJ+gDLaR+vkEAAAAASUVORK5CYII=');
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel,(call)async{
      if(call.method=='pdfReaderInfo')return 1;
      if(call.method=='pdfReaderPage')return bytes;
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(channel,null));
    final values=<String,dynamic>{};
    await tester.pumpWidget(MaterialApp(locale:const Locale('tr'),supportedLocales:const [Locale('tr')],
      localizationsDelegates:GlobalMaterialLocalizations.delegates,home:Scaffold(body:PdfCanvasV48(
      channel:channel,path:'/mock.pdf',name:'mock.pdf',operation:'edit',values:values,
      pickImage:()async=>null,save:()async{},changeFile:()async{},onBusy:(_){},busy:false,error:''))));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Metin ekle'));await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField),'Örnek metin');
    await tester.tap(find.widgetWithText(ChoiceChip,'Biçim'));await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilterChip,'Kalın'));await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip,'Metin'));await tester.pumpAndSettle();
    expect(find.text('Örnek metin'),findsWidgets);
    await tester.tap(find.text('Ekle'));await tester.pumpAndSettle();
    final entry=(values['canvas'] as List).single as Map;
    expect(entry['text'],'Örnek metin');
    expect(entry['boldV666'],true);
    expect(tester.takeException(),isNull);
  });
}
