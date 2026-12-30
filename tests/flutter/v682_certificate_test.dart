import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tospik_pdf_app/main.dart';
void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel=MethodChannel('tospik/v682_test');
  final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  tearDown(()=>messenger.setMockMethodCallHandler(channel,null));
  testWidgets('certificate chooser is explicit, masked and returns input only on confirmation',(tester)async{
    int picks=0;
    messenger.setMockMethodCallHandler(channel,(call)async{
      expect(call.method,'pickCertificateV682');picks++;return 'content://fixture/test.p12';
    });
    (String,String)? result;
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:Builder(builder:(context)=>TextButton(
      onPressed:()async{result=await showDialog<(String,String)>(context:context,builder:(_)=>const CertificateDialogV682(channel:channel));},
      child:const Text('OPEN'))))));
    await tester.tap(find.text('OPEN'));await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,isNull);
    await tester.tap(find.byType(OutlinedButton));await tester.pumpAndSettle();
    expect(picks,1);
    expect(tester.widget<TextField>(find.byType(TextField)).obscureText,isTrue);
    await tester.enterText(find.byType(TextField),'example-secret');
    await tester.tap(find.byType(FilledButton));await tester.pumpAndSettle();
    expect(result,('content://fixture/test.p12','example-secret'));
    await tester.tap(find.text('OPEN'));await tester.pumpAndSettle();
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text,isEmpty);
    await tester.tap(find.descendant(of:find.byType(AlertDialog),matching:find.byType(TextButton)));await tester.pumpAndSettle();
    expect(result,isNull);expect(tester.takeException(),isNull);
  });
  testWidgets('visual signature studio preserves existing controls and calls separate certificate flow',(tester)async{
    final bytes=base64Decode('iVBORw0KGgoAAAANSUhEUgAAABAAAAAYCAIAAAB8wupbAAAAHUlEQVR4nGP8//8/AymAiSTVoxpGNYxqGNVAsgYAJ+gDLaR+vkEAAAAASUVORK5CYII=');
    messenger.setMockMethodCallHandler(channel,(call)async{
      if(call.method=='pdfReaderInfo')return 1;
      if(call.method=='pdfReaderPage')return bytes;
      return null;
    });
    int opened=0;
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:PdfCanvasV48(channel:channel,path:'/mock.pdf',name:'mock.pdf',
      operation:'sign',values:{},pickImage:()async=>null,save:()async{},changeFile:()async{},onBusy:(_){},busy:false,error:'',
      certificateSignV682:()async{opened++;}))));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.draw_outlined),findsOneWidget);
    expect(find.byIcon(Icons.folder_special_outlined),findsOneWidget);
    await tester.tap(find.byIcon(Icons.verified_user_outlined));await tester.pumpAndSettle();
    expect(opened,1);expect(tester.takeException(),isNull);
  });
}
