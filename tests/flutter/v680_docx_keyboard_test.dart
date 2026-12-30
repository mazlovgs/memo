import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tospik_pdf_app/main.dart';
void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel=MethodChannel('tospik/saf_picker');
  testWidgets('DOCX text survives a small keyboard viewport and reopening',(tester)async{
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel,(call)async{
      switch(call.method){
        case 'loadSettingsPrefs':return {'appLang':'tr','theme':'light'};
        case 'loadFileIndex':return '';
        case 'appInfoV47':return {'version':'1.4.64','build':67};
        default:return null;
      }
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(channel,null));
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpWidget(const TospikPdfApp());await tester.pumpAndSettle();
    await tester.tap(find.text('Araçlar'));await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first,'Metinden DOCX');await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('tool-tile:Metinden DOCX')));await tester.pumpAndSettle();
    final body=find.widgetWithText(TextField,'Belge metni');
    await tester.enterText(body,'Birinci satır\nİkinci satır');
    tester.view.viewInsets=const FakeViewPadding(bottom:320);
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(body).controller!.text,'Birinci satır\nİkinci satır');
    expect(tester.takeException(),isNull);
    tester.view.resetViewInsets();
    FocusManager.instance.primaryFocus?.unfocus();await tester.pumpAndSettle();
    expect(find.text('İşlemi başlat'),findsOneWidget);
    expect(tester.widget<TextField>(body).controller!.text,'Birinci satır\nİkinci satır');
    expect(tester.takeException(),isNull);
  });
}
