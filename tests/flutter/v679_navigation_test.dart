import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tospik_pdf_app/main.dart';

void main(){
  testWidgets('Android back in embedded PDF creation closes text panel before leaving studio',(tester)async{
    const channel=MethodChannel('tospik/saf_picker');
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel,(call)async{
      switch(call.method){
        case 'loadSettingsPrefs':return {'appLang':'tr','theme':'light'};
        case 'loadFileIndex':return '';
        case 'appInfoV47':return {'version':'1.4.63','build':66};
        default:return null;
      }
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(channel,null));
    await tester.pumpWidget(const TospikPdfApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Araçlar'));await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first,'PDF Oluştur');await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('tool-tile:PDF Oluştur')));await tester.pumpAndSettle();
    await tester.tap(find.text('Oluştur ve düzenle'));await tester.pumpAndSettle();
    await tester.tap(find.text('Metin ekle'));await tester.pumpAndSettle();
    final selected=find.byKey(const ValueKey('template-text-back-v678'));
    expect(selected,findsOneWidget);
    await tester.enterText(find.byType(TextField).last,'Yeni yazı');
    FocusManager.instance.primaryFocus?.unfocus();await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();await tester.pumpAndSettle();
    expect(selected,findsNothing);
    expect(find.text('Metin ekle'),findsOneWidget);
    await tester.binding.handlePopRoute();await tester.pumpAndSettle();
    expect(find.text('Oluştur ve düzenle'),findsOneWidget);
    await tester.binding.handlePopRoute();await tester.pumpAndSettle();
    expect(find.text('Değişiklikler silinsin mi?'),findsOneWidget);
    await tester.tap(find.text('İptal').last);await tester.pumpAndSettle();
    expect(find.text('Oluştur ve düzenle'),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
}
