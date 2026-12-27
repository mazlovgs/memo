import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tospik_pdf_app/showcase_v592.dart';

void main() {
  testWidgets('document scenes settle and cards support navigation', (tester) async {
    var opened = false;
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:ShowcaseCardV592(
      title:'Explore',subtitle:'Your documents',action:'Open',kind:0,
      onTap:()=>opened=true,
    ))));
    await tester.pumpAndSettle();
    expect(tester.takeException(),isNull);
    await tester.tap(find.text('Open'));
    expect(opened,isTrue);
    for(var i=0;i<7;i++){
      await tester.pumpWidget(MaterialApp(home:Scaffold(body:DocumentSceneV592(kind:i))));
      await tester.pumpAndSettle();
      expect(tester.takeException(),isNull);
    }
  });
}
