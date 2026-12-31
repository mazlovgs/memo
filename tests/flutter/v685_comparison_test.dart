import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tospik_pdf_app/main.dart';
void main(){
  testWidgets('comparison reads generated workbook and source text with selectable views',(tester)async{
    const ch=MethodChannel('tospik/v685_comparison');
    const office=MethodChannel('tospik/saf_picker');
    var officeReads=0;
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(ch,(call)async{
      if(call.method=='comparisonContentV685'){
        expect(call.arguments['path'],'/before.txt');
        return [{'title':'before.txt','text':'Original document','truncated':false}];
      }
      return null;
    });
    messenger.setMockMethodCallHandler(office,(call)async{
      if(call.method=='officePreviewV679'){
        expect(call.arguments['sourcePath'],'/after.xlsx');
        officeReads++;
        return [{'part':'xl/worksheets/sheet1.xml','sheet':true,
          'items':[{'id':'A1','text':'Field'},{'id':'B1','text':'Value'},
                   {'id':'A2','text':'Name'},{'id':'B2','text':'Ada'}],
          'merges':[],'widths':{'1':12,'2':12},'heights':{},
          'styles':[],'locked':[]}];
      }
      if(call.method=='officeMediaPageV689')return <String,Uint8List>{};
      throw PlatformException(code:'unexpected_method',message:call.method);
    });
    addTearDown(()=>messenger.setMockMethodCallHandler(office,null));
    addTearDown(()=>messenger.setMockMethodCallHandler(ch,null));
    tester.view.physicalSize=const Size(360,720);
    tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(home:fileComparisonV685(ch,'/before.txt','/after.xlsx')));
    await tester.pumpAndSettle();
    expect(find.text('Ada'),findsOneWidget);
    expect(officeReads,greaterThan(0));
    expect(find.text('Biçimli belge önizlemesi'),findsOneWidget);
    await tester.tap(find.text('Önce').first);await tester.pumpAndSettle();
    expect(find.text('Original document'),findsOneWidget);
    await tester.tap(find.text('Yan yana'));await tester.pumpAndSettle();
    expect(find.text('Original document'),findsOneWidget);
    expect(find.text('Ada'),findsOneWidget);
    expect(officeReads,greaterThan(0));
    expect(find.text('Biçimli belge önizlemesi'),findsOneWidget);
    await tester.tap(find.text('Sonra').first);await tester.pumpAndSettle();
    expect(find.text('Ada'),findsOneWidget);
    expect(find.text('Original document'),findsNothing);
    expect(tester.takeException(),isNull);
  });
}
