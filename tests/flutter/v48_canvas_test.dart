import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:tospik_pdf_app/main.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel=MethodChannel('tospik/v48_test');
  testWidgets('canvas preserves edits across pages and saves normalized positions',(tester)async{
    final bytes=base64Decode('iVBORw0KGgoAAAANSUhEUgAAABAAAAAYCAIAAAB8wupbAAAAHUlEQVR4nGP8//8/AymAiSTVoxpGNYxqGNVAsgYAJ+gDLaR+vkEAAAAASUVORK5CYII=');
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel,(call)async{
      if(call.method=='pdfReaderInfo')return 2;
      if(call.method=='pdfReaderPage')return bytes;
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(channel,null));
    final values=<String,dynamic>{};
    bool saved=false;
    await tester.pumpWidget(MaterialApp(locale:const Locale('tr'),supportedLocales:const [Locale('tr')],localizationsDelegates:GlobalMaterialLocalizations.delegates,home:Scaffold(body:PdfCanvasV48(
      channel:channel,path:'/mock/source.pdf',name:'source.pdf',operation:'edit',
      values:values,pickImage:()async=>null,save:()async{saved=true;},
      changeFile:()async{},onBusy:(_){},busy:false,error:'',
    ))));
    await tester.pumpAndSettle();
    expect(find.text('Sayfa 1 / 2'),findsOneWidget);
    await tester.tap(find.text('Metin ekle'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField),'Test belge');
    await tester.tap(find.text('Ekle'));await tester.pumpAndSettle();
    final list=values['canvas'] as List;
    expect(list.length,1);
    expect(list.first['page'],0);
    expect(find.text('Test belge'),findsOneWidget);
    final objectRect=tester.getRect(find.byKey(ObjectKey(list.first)));
    for(final key in ['v50-rotate-handle','v50-resize-handle']){
      final handle=find.byKey(ValueKey(key));
      expect(handle,findsOneWidget);
      expect(tester.getRect(handle).overlaps(objectRect),isFalse);
    }
    await tester.drag(find.text('Test belge'),const Offset(40,30));
    await tester.pumpAndSettle();
    expect(list.first['x'],greaterThan(.1));
    expect(list.first['y'],greaterThan(.15));
    expect(list.first['angle'],0.0);
    await tester.tap(find.byTooltip('Sonraki sayfa'));await tester.pumpAndSettle();
    expect(find.text('Sayfa 2 / 2'),findsOneWidget);
    expect(find.text('Test belge'),findsNothing);
    expect(list.length,1);
    await tester.tap(find.byKey(const ValueKey('v48-canvas-save')));
    expect(saved,isTrue);
    expect(tester.takeException(),isNull);
  });
}
