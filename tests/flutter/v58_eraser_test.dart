import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:tospik_pdf_app/main.dart';

void main(){
  testWidgets('drag eraser sweeps a stroke and one undo restores entire gesture',(tester)async{
    const channel=MethodChannel('tospik/v55_test');
    final bytes=base64Decode('iVBORw0KGgoAAAANSUhEUgAAABAAAAAYCAIAAAB8wupbAAAAHUlEQVR4nGP8//8/AymAiSTVoxpGNYxqGNVAsgYAJ+gDLaR+vkEAAAAASUVORK5CYII=');
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel,(call)async{
      if(call.method=='pdfReaderInfo')return 2;
      if(call.method=='pdfReaderPage')return bytes;
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(channel,null));
    Map<String,dynamic> mark(int page)=>{'kind':'ink','page':page,'points':[[.3,.5],[.7,.5]],'color':0x1565c0,'stroke':.003};
    final entries=<Map<String,dynamic>>[mark(0),mark(1)];
    final values=<String,dynamic>{'canvas':entries};
    await tester.pumpWidget(MaterialApp(locale:const Locale('tr'),supportedLocales:const [Locale('tr')],
      localizationsDelegates:GlobalMaterialLocalizations.delegates,home:Scaffold(body:PdfCanvasV48(
      channel:channel,path:'/mock.pdf',name:'mock.pdf',operation:'edit',values:values,pickImage:()async=>null,
      save:()async{},changeFile:()async{},onBusy:(_){},busy:false,error:''))));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('v54-mark-eraser')));await tester.pumpAndSettle();
    final surface=tester.getRect(find.byKey(const ValueKey('v53-draw-surface')));
    final gesture=await tester.startGesture(Offset(surface.left+surface.width*.43,surface.center.dy));
    await gesture.moveTo(Offset(surface.left+surface.width*.57,surface.center.dy));
    await tester.pump();await gesture.up();await tester.pumpAndSettle();
    expect(entries.length,3);
    final fragments=entries.where((e)=>e['page']==0).toList();
    expect(fragments.length,2);expect(entries.where((e)=>e['page']==1).length,1);
    expect((fragments[0]['points'] as List).last[0],lessThan(.43));
    expect((fragments[1]['points'] as List).first[0],greaterThan(.57));
    await tester.tap(find.byTooltip('Geri al'));await tester.pumpAndSettle();expect(entries.length,2);
    await tester.tap(find.byTooltip('Daha fazla'));await tester.pumpAndSettle();
    await tester.tap(find.text('Tüm değişiklikleri sıfırla'));await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton,'Temizle'));await tester.pumpAndSettle();
    expect(entries,isEmpty);
    await tester.tap(find.byTooltip('Geri al'));await tester.pumpAndSettle();expect(entries.length,2);
    expect(tester.takeException(),isNull);
  });
}
