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
    final preview=find.byKey(const ValueKey('logo-preview-v603'));
    final scrollable=find.descendant(
      of:find.byKey(const ValueKey('logo-controls-v603')),
      matching:find.byWidgetPredicate((w)=>w is Scrollable && w.axisDirection==AxisDirection.down),
    );
    expect(preview,findsOneWidget);
    expect(scrollable,findsOneWidget);
    final top=tester.getTopLeft(preview);
    expect(find.byType(TextField),findsNWidgets(2));
    await tester.scrollUntilVisible(find.byType(TextField).first,70,scrollable:scrollable);
    await tester.enterText(find.byType(TextField).first,'Tospik');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('logo-panel-v665-2')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('3D'),100,scrollable:scrollable);
    final chip=find.widgetWithText(FilterChip,'3D');
    expect(tester.widget<FilterChip>(chip).selected,isTrue);
    await tester.tap(chip);
    await tester.pumpAndSettle();
    expect(tester.widget<FilterChip>(chip).selected,isFalse);
    expect(tester.getTopLeft(preview),top);
    expect(tester.takeException(),isNull);
  });
}
