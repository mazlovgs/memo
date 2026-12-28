import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tospik_pdf_app/showcase_v592.dart';

void main() {
  test('all stable tool visual IDs map to distinct menu and operation assets', () {
    expect(toolVisualIdsV597.length, 32);
    expect(toolVisualIdsV597.map((id) => toolVisualV597(id)).toSet().length, 32);
    expect(toolVisualIdsV597.map((id) => toolVisualV597(id, operation: true)).toSet().length, 32);
  });
  testWidgets('art is animated and disposed cleanly with reduced motion supported', (tester) async {
    await tester.pumpWidget(const MaterialApp(home:Scaffold(
      body:SceneV597(asset:'premium',height:150,brand:true),
    )));
    await tester.pump(const Duration(milliseconds:500));
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const MaterialApp(home:Scaffold(
      body:MediaQuery(data:MediaQueryData(disableAnimations:true),child:SceneV597(asset:'intro',height:150)),
    )));
    await tester.pump(const Duration(milliseconds:3300));
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
