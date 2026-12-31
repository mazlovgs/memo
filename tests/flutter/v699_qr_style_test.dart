import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tospik_pdf_app/main.dart';

void main(){
  testWidgets('QR primary action is high contrast and at least 52dp tall',(tester)async{
    var pressed=0;
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:Center(child:SizedBox(width:300,child:FilledButton.icon(
      key:const Key('qr-primary'),style:qrPrimaryStyleV699(),onPressed:()=>pressed++,icon:const Icon(Icons.open_in_new),label:const Text('Open in browser')))))));
    final button=find.byKey(const Key('qr-primary'));
    expect(button,findsOneWidget);
    expect(tester.getSize(button).height,greaterThanOrEqualTo(52));
    final style=tester.widget<FilledButton>(button).style!;
    expect(style.backgroundColor!.resolve({}),const Color(0xFF08735D));
    expect(style.foregroundColor!.resolve({}),Colors.white);
    await tester.tap(button);await tester.pump();expect(pressed,1);
    expect(tester.takeException(),isNull);
  });
  test('private QR keeps provider action, normal text does not get a fake link',(){
    expect(codePrimaryActionV698(ScannerCodeV693('tg://login?token=synthetic','QR_CODE')),'provider');
    expect(codePrimaryActionV698(ScannerCodeV693('https://example.com','QR_CODE')),'url');
    expect(codePrimaryActionV698(ScannerCodeV693('MobileApp','QR_CODE')),'');
  });
}
