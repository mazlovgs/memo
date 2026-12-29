import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tospik_pdf_app/main.dart';
void main(){
  List<Offset> rect(double l,double t,double r,double b)=>[Offset(l,t),Offset(r,t),Offset(r,b),Offset(l,b)];
  test('ID capture accepts a suitably sized horizontal card, not a document or tiny target',(){
    expect(idCardGeometryV667(rect(.06,.29,.94,.71),.75),isTrue);
    expect(idCardGeometryV667(rect(.06,.06,.94,.94),.75),isFalse);
    expect(idCardGeometryV667(rect(.40,.45,.60,.55),.75),isFalse);
    expect(idCardGeometryV667([], .75),isFalse);
    expect(idCardGeometryV667(rect(.06,.29,.94,.71),0),isFalse);
  });
}
