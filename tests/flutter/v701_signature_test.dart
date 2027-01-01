import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tospik_pdf_app/main.dart';
void main(){
 test('signature pose moves freely and stays inside page',(){
  final a=signaturePoseV701(const Size(400,600),3,0,0,.3,45);
  final b=signaturePoseV701(const Size(400,600),3,1,1,.3,45);
  expect(b.center.dx,greaterThan(a.center.dx));expect(b.center.dy,greaterThan(a.center.dy));
  expect(b.center.dx+b.bounds.width/2,closeTo(400,.001));
 });
 testWidgets('tap and drag signature on page',(tester)async{
  final bytes=base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAQAAAAECAIAAAAmkwkpAAAAFElEQVR4nGP8//8/AwwwMSAB3BwAlm4DBfIlvvkAAAAASUVORK5CYII=');
  await tester.pumpWidget(MaterialApp(home:Builder(builder:(context)=>Scaffold(body:TextButton(onPressed:()async{await Navigator.push(context,MaterialPageRoute(builder:(_)=>signaturePlacementV701(bytes,bytes,const Size(400,600),3)));},child:const Text('open'))))));
  await tester.tap(find.text('open'));await tester.pumpAndSettle();
  final page=find.byKey(const ValueKey('signature-page-v701'));
  final rect=tester.getRect(page);
  await tester.tapAt(rect.topLeft+Offset(rect.width*.25,rect.height*.25));await tester.pump();
  await tester.dragFrom(rect.topLeft+Offset(rect.width*.25,rect.height*.25),const Offset(35,45));await tester.pump();
  await tester.tap(find.byKey(const ValueKey('signature-apply-v701')));await tester.pumpAndSettle();
  expect(find.text('open'),findsOneWidget);
 });
}
