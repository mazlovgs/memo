import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tospik_pdf_app/main.dart';

void main(){
  testWidgets('19 page preview caches adjacent pages and supports both directions',(tester)async{
    final bytes=base64Decode('iVBORw0KGgoAAAANSUhEUgAAABAAAAAYCAIAAAB8wupbAAAAHUlEQVR4nGP8//8/AymAiSTVoxpGNYxqGNVAsgYAJ+gDLaR+vkEAAAAASUVORK5CYII=');
    final requests=<int>[];
    await tester.pumpWidget(MaterialApp(home:PdfOutputPreviewV718(count:19,initialPage:0,load:(page)async{requests.add(page);return bytes;})));
    await tester.pumpAndSettle();
    expect(find.text('1 / 19'),findsOneWidget);
    expect(requests,[0,1]);
    await tester.drag(find.byType(PdfSwipePageV718),const Offset(-200,0));
    await tester.pumpAndSettle();
    expect(find.text('2 / 19'),findsOneWidget);
    await tester.drag(find.byType(PdfSwipePageV718),const Offset(200,0));
    await tester.pumpAndSettle();
    expect(find.text('1 / 19'),findsOneWidget);
    expect(requests,[0,1,2]);
    await tester.drag(find.byType(PdfSwipePageV718),const Offset(200,0));
    await tester.pumpAndSettle();
    expect(requests,[0,1,2]);
    final arrows=find.widgetWithIcon(IconButton,Icons.chevron_right);
    for(var i=1;i<19;i++){await tester.tap(arrows);await tester.pumpAndSettle();}
    expect(find.text('19 / 19'),findsOneWidget);
    expect(tester.widget<IconButton>(arrows).onPressed,isNull);
    expect(requests.toSet(),Set<int>.from(List.generate(19,(i)=>i)));
  });
  testWidgets('zoom and multi touch cannot turn a page',(tester)async{
    final controller=TransformationController();
    final steps=<int>[];
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:PdfSwipePageV718(controller:controller,onStep:steps.add,child:const SizedBox.expand()))));
    controller.value=Matrix4.diagonal3Values(2,2,1);
    await tester.pump();
    await tester.drag(find.byType(PdfSwipePageV718),const Offset(-150,0));
    expect(steps,isEmpty);
    controller.value=Matrix4.identity();
    await tester.pump();
    final first=await tester.startGesture(const Offset(300,200),pointer:1);
    final second=await tester.startGesture(const Offset(400,200),pointer:2);
    await second.up();await first.moveBy(const Offset(-150,0));await first.up();
    await tester.pumpAndSettle();
    expect(steps,isEmpty);
    await tester.pumpWidget(const SizedBox());controller.dispose();
  });
}
