import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tospik_pdf_app/main.dart';
import 'package:tospik_pdf_app/app_strings.dart';
void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel=MethodChannel('tospik/saf_picker');
  test('stable tool IDs and shared translations',(){
    expect(AppStrings.tools.length,31);
    expect(const AppStrings('de').tool('PDF Birleştir','PDF Birleştir'),'PDF zusammenführen');
    expect(const AppStrings('en').get('completed'),'Task completed');
    expect(AppStrings.supported('fr'),'en');
  });
  testWidgets('language and theme are applied and passed to native preferences',(tester)async{
    Map<dynamic,dynamic>? saved;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel,(call)async{
      switch(call.method){
        case 'loadSettingsPrefs':return {'appLang':'tr','theme':'system','scanQuality':'high','scanFormat':'PDF','ocrLangs':['latin']};
        case 'loadFileIndex':return '';
        case 'appInfoV47':return {'version':'1.4.8','build':11};
        case 'saveSettingsPrefs':saved=Map<dynamic,dynamic>.from(call.arguments as Map);return null;
        default:return null;
      }
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(channel,null));
    await tester.pumpWidget(const TospikPdfApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ayarlar'));
    await tester.pumpAndSettle();
    expect(find.text('Misafir kullanımı'),findsOneWidget);
    await tester.tap(find.text('Uygulama dili'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Deutsch'));
    await tester.pumpAndSettle();
    expect(find.text('Werkzeuge'),findsOneWidget);
    expect(saved?['appLang'],'de');
    await tester.tap(find.text('Darstellung'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dunkel'));
    await tester.pumpAndSettle();
    expect(tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,ThemeMode.dark);
    expect(saved?['theme'],'dark');
    expect(tester.takeException(),isNull);
  });

  testWidgets('completed document has visible back and archived record remains',(tester)async{
    String? index;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel,(call)async{
      switch(call.method){
        case 'loadSettingsPrefs':return {'appLang':'tr','theme':'light'};
        case 'loadFileIndex':return '';
        case 'appInfoV47':return {'version':'1.4.8','build':11};
        case 'documentV45':
          expect((call.arguments as Map)['operation'], 'docx');
          expect((call.arguments as Map)['body'], 'Arşiv testi için örnek metin.');
          return {'path':'/mock/generated.docx'};
        case 'archiveDocuments':return ['/mock/archive/generated.docx'];
        case 'saveFileIndex':index=(call.arguments as Map)['index'] as String;return null;
        default:return null;
      }
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(channel,null));
    await tester.pumpWidget(const TospikPdfApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Araçlar'));await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first,'Metinden DOCX');await tester.pumpAndSettle();
    final toolTile = find.byKey(const ValueKey('tool-tile:Metinden DOCX'));
    expect(toolTile, findsOneWidget);
    await tester.tap(toolTile);await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Belge metni'), 'Arşiv testi için örnek metin.');
    await tester.pumpAndSettle();
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.tap(find.text('İşlemi başlat'));await tester.pumpAndSettle();
    expect(find.text('İşlem tamamlandı'),findsWidgets);
    expect(index,contains('/mock/archive/generated.docx'));
    await tester.tap(find.byTooltip('Geri'));await tester.pumpAndSettle();
    expect(find.text('İşlem tamamlandı'),findsNothing);
    expect(toolTile,findsOneWidget);
    expect(index,contains('/mock/archive/generated.docx'));
    expect(tester.takeException(),isNull);
  });
}
