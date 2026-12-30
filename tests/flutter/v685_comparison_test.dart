import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tospik_pdf_app/main.dart';
void main(){
  testWidgets('comparison reads generated workbook and source text with selectable views',(tester)async{
    const ch=MethodChannel('tospik/v685_comparison');
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(ch,(call)async{
      if(call.method=='comparisonContentV685'){
        if(call.arguments['path']=='/after.xlsx')return [{'title':'Sheet 1','rows':[['Field','Value'],['Name','Ada']],'truncated':false}];
        return [{'title':'before.txt','text':'Original document','truncated':false}];
      }
      return null;
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(ch,null));
    tester.view.physicalSize=const Size(360,720);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(home:fileComparisonV685(ch,'/before.txt','/after.xlsx')));
    await tester.pumpAndSettle();
    expect(find.text('Ada'),findsOneWidget);
    await tester.tap(find.text('Önce').first);await tester.pumpAndSettle();
    expect(find.text('Original document'),findsOneWidget);
    await tester.tap(find.text('Yan yana'));await tester.pumpAndSettle();
    expect(find.text('Original document'),findsOneWidget);
    expect(find.text('Ada'),findsOneWidget);
    expect(tester.takeException(),isNull);
  });
}
