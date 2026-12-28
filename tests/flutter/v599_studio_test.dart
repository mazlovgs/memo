import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tospik_pdf_app/main.dart';
import 'package:tospik_pdf_app/showcase_v592.dart';

void main(){
  testWidgets('launcher reveal mounts home once and shows the orbit immediately', (tester) async{
    await tester.pumpWidget(const MaterialApp(home:LaunchRevealV592(enabled:true,child:Scaffold(body:Text('ready')))));
    expect(find.text('ready'),findsOneWidget);
    expect(find.byIcon(Icons.picture_as_pdf),findsOneWidget);
    await tester.pump(const Duration(milliseconds:1300));
    await tester.pumpAndSettle();
    expect(find.text('ready'),findsOneWidget);
    expect(find.byIcon(Icons.picture_as_pdf),findsNothing);
  });
  testWidgets('logo studio has functional style controls', (tester) async{
    await tester.pumpWidget(MaterialApp(home:LogoStudioV599(onExport:(_,__)async{})));
    await tester.pumpAndSettle();
    final preview=find.byWidgetPredicate((w)=>w is RepaintBoundary && w.key is GlobalKey);
    expect(preview,findsOneWidget);
    final top=tester.getTopLeft(preview);
    await tester.scrollUntilVisible(find.byType(TextField).first,70,scrollable:find.byType(Scrollable).first);
    await tester.enterText(find.byType(TextField).first,'Tospik');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('3D'),100,scrollable:find.byType(Scrollable).first);
    await tester.tap(find.text('3D'));await tester.pumpAndSettle();
    expect(tester.getTopLeft(preview),top);
    expect(tester.takeException(),isNull);
  });
}
