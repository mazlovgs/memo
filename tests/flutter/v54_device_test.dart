import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tospik_pdf_app/main.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('device files are not discovered or imported automatically', (tester) async{
    const channel=MethodChannel('tospik/saf_picker');
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    int discoveries=0, imports=0, thumbnails=0;
    messenger.setMockMethodCallHandler(channel,(call)async{
      switch(call.method){
        case 'loadSettingsPrefs':return {'appLang':'tr','theme':'light'};
        case 'loadFileIndex':return '';
        case 'listDeviceV54':
          discoveries++;
          return [{'uri':'content://demo/test.pdf','name':'test-device.pdf','source':'device','size':20,'modified':123}];
        case 'deviceThumbnailV55':thumbnails++;return null;
        case 'getFileMeta':
        case 'archiveDocuments':imports++;return null;
        default:return null;
      }
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(channel,null));
    await tester.pumpWidget(const TospikPdfApp());
    await tester.pumpAndSettle();
    expect(discoveries,0);
    expect(find.byTooltip('Tospik PDF – Kullanım kılavuzu'),findsOneWidget);
    expect(find.text('test-device.pdf'),findsNothing);
    expect(imports,0);
    expect(thumbnails,0);
    expect(tester.takeException(),isNull);
  });
  for(final fullAccess in [true,false]){
    testWidgets('authorized ${fullAccess?'full storage':'folder'} lists metadata only', (tester) async{
      const channel=MethodChannel('tospik/saf_picker');
      final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      int discoveries=0, imports=0;
      messenger.setMockMethodCallHandler(channel,(call)async{
        switch(call.method){
          case 'loadSettingsPrefs':return {'appLang':'tr','theme':'light'};
          case 'loadFileIndex':return '';
          case 'deviceAccessV55':return {'supported':true,'granted':fullAccess,'folderGranted':!fullAccess,'prompted':true};
          case 'listDeviceV54':
            discoveries++;
            expect((call.arguments as Map)['grantedScopeOnly'],isTrue);
            return [
              {'uri':'content://demo/folder.pdf','name':'folder.pdf','source':'folder','size':20,'modified':123},
              {'uri':'file:///storage/emulated/0/Download/full.pdf','name':'full.pdf','source':'device','size':20,'modified':124},
            ];
          case 'getFileMeta':
          case 'archiveDocuments':imports++;return null;
          default:return null;
        }
      });
      addTearDown(()=>messenger.setMockMethodCallHandler(channel,null));
      await tester.pumpWidget(const TospikPdfApp());
      await tester.pumpAndSettle();
      expect(discoveries,greaterThan(0));
      expect(find.byTooltip('folder.pdf'),findsOneWidget);
      expect(find.byTooltip('full.pdf'),fullAccess?findsOneWidget:findsNothing);
      expect(imports,0);
      expect(tester.takeException(),isNull);
    });
  }
  testWidgets('declining storage permission never starts discovery', (tester) async{
    const channel=MethodChannel('tospik/saf_picker');
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    int discoveries=0,requests=0;
    messenger.setMockMethodCallHandler(channel,(call)async{
      switch(call.method){
        case 'loadSettingsPrefs':return {'appLang':'tr','theme':'light'};
        case 'loadFileIndex':return '';
        case 'deviceAccessV55':return {'supported':true,'granted':false,'folderGranted':false,'prompted':false};
        case 'listDeviceV54':discoveries++;return [];
        case 'requestDeviceAccessV55':requests++;return false;
        default:return null;
      }
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(channel,null));
    await tester.pumpWidget(const TospikPdfApp());
    await tester.pumpAndSettle();
    expect(find.text('Dosya erişimi'),findsOneWidget);
    await tester.tap(find.text('Şimdi değil'));
    await tester.pumpAndSettle();
    expect(discoveries,0);
    expect(requests,0);
    expect(tester.takeException(),isNull);
  });
}
