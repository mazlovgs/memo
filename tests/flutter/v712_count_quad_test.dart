import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tospik_pdf_app/main.dart';

void main(){
  test('asymmetric count area rejects outside centers inside bounding rectangle',(){
    const q=[Offset(.15,.1),Offset(.8,.2),Offset(.72,.9),Offset(.05,.8)];
    expect(countValidQuadV712(q),isTrue);
    expect(countContainsV712(q,const Offset(.4,.5)),isTrue);
    expect(countContainsV712(q,const Offset(.06,.12)),isFalse);
    expect(countContainsV712(q,const Offset(.79,.87)),isFalse);
    for(final p in q){expect(countContainsV712(q,p),isTrue);}
    expect(countValidQuadV712([q[0],q[2],q[1],q[3]]),isFalse);
    expect(countValidQuadV712(const [Offset(.4,.4),Offset(.42,.4),Offset(.42,.42),Offset(.4,.42)]),isTrue);
  });
}
