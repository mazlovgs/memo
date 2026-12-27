import 'dart:ui';
import 'package:flutter_test/flutter_test.dart';
import 'package:tospik_pdf_app/ink_v56.dart';

void main(){
  test('circular eraser keeps both ends and misses preserve original',(){
    final line=[const Offset(0,0),const Offset(100,0)];
    final hit=erasePolylineV56(line,const Offset(50,0),const Offset(50,0),10);
    expect(hit.length,2);
    expect(hit[0].last.dx,closeTo(40,1e-6));
    expect(hit[1].first.dx,closeTo(60,1e-6));
    expect(identical(erasePolylineV56(line,const Offset(50,30),const Offset(50,30),10).single,line),isTrue);
  });
  test('swept eraser covers movement between events',(){
    final hit=erasePolylineV56([const Offset(0,0),const Offset(100,0)],const Offset(40,-40),const Offset(60,40),10);
    expect(hit.length,2);
    expect(hit[0].last.dx,lessThan(45));
    expect(hit[1].first.dx,greaterThan(55));
  });
  test('rectangle cut is non-overlapping; shape outlines close',(){
    final pieces=eraseRectV56(const Rect.fromLTWH(0,0,100,100),const Rect.fromLTWH(40,40,20,20));
    expect(pieces.length,4);
    expect(pieces.fold<double>(0,(sum,r)=>sum+r.width*r.height),9600);
    for(final a in pieces){for(final b in pieces){if(a!=b)expect(a.overlaps(b),isFalse);}}
    final ellipse=outlineV56('ellipse',Offset.zero,const Offset(100,50));
    expect((ellipse.first-ellipse.last).distance,lessThan(1e-6));
    expect(outlineV56('box',Offset.zero,const Offset(50,100)).length,5);
    expect(outlineV56('line',Offset.zero,const Offset(50,100)).length,2);
  });
}
