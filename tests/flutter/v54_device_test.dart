import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tospik_pdf_app/main.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('device file metadata appears automatically without importing', (tester) async{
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
    expect(discoveries,greaterThanOrEqualTo(1));
    expect(find.byTooltip('Tospik PDF – Kullanım kılavuzu'),findsOneWidget);
    if(find.text('test-device.pdf').evaluate().isEmpty){
      await tester.scrollUntilVisible(find.text('test-device.pdf'),150,scrollable:find.byType(Scrollable).first);
    }
    expect(find.text('test-device.pdf'),findsOneWidget);
    expect(imports,0);
    expect(thumbnails,greaterThanOrEqualTo(1));
    expect(tester.takeException(),isNull);
  });
}
