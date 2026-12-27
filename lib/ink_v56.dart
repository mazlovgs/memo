import 'dart:math' as math;
import 'dart:ui';

/// Clips a polyline against a swept circular eraser in page/display coordinates.
/// Unchanged strokes are returned by identity; cut strokes retain both ends.
List<List<Offset>> erasePolylineV56(List<Offset> points,Offset a,Offset b,double radius){
  if(points.length<2||radius<=0)return [points];
  final pieces=<List<Offset>>[];
  List<Offset>? current;
  bool changed=false;
  for(var i=1;i<points.length;i++){
    final p=points[i-1],q=points[i],v=q-p;
    final intervals=<List<double>>[];
    void add(double lo,double hi){
      lo=math.max(0.0,lo);hi=math.min(1.0,hi);
      if(hi>lo+1e-9)intervals.add([lo,hi]);
    }
    void circle(Offset center){
      final d=p-center;
      final aa=v.distanceSquared,bb=2*(d.dx*v.dx+d.dy*v.dy),cc=d.distanceSquared-radius*radius;
      if(aa<1e-12){if(cc<=0)add(0,1);return;}
      final disc=bb*bb-4*aa*cc;
      if(disc<=0)return;
      final root=math.sqrt(disc);
      add((-bb-root)/(2*aa),(-bb+root)/(2*aa));
    }
    circle(a);circle(b);
    final er=b-a,len=er.distance;
    if(len>1e-9){
      final u=er/len,n=Offset(-u.dy,u.dx),d=p-a;
      double lo=0,hi=1;
      bool clip(double origin,double slope,double low,double high){
        if(slope.abs()<1e-12)return origin>=low&&origin<=high;
        final t1=(low-origin)/slope,t2=(high-origin)/slope;
        lo=math.max(lo,math.min(t1,t2));hi=math.min(hi,math.max(t1,t2));return hi>lo;
      }
      if(clip(d.dx*u.dx+d.dy*u.dy,v.dx*u.dx+v.dy*u.dy,0,len)&&
         clip(d.dx*n.dx+d.dy*n.dy,v.dx*n.dx+v.dy*n.dy,-radius,radius))add(lo,hi);
    }
    intervals.sort((x,y)=>x[0].compareTo(y[0]));
    final merged=<List<double>>[];
    for(final r in intervals){
      if(merged.isEmpty||r[0]>merged.last[1]+1e-9)merged.add(r);
      else merged.last[1]=math.max(merged.last[1],r[1]);
    }
    if(merged.isNotEmpty)changed=true;
    void keep(double from,double to){
      if(to-from<=1e-9)return;
      final start=p+v*from,end=p+v*to;
      if(current==null||(current!.last-start).distance>1e-6){
        current=[start];pieces.add(current!);
      }
      if((current!.last-end).distance>1e-9)current!.add(end);
    }
    double at=0;
    for(final r in merged){keep(at,r[0]);current=null;at=r[1];}
    keep(at,1);
  }
  if(!changed)return [points];
  return pieces.where((p)=>p.length>=2).toList();
}

/// Highlight rectangles are split into disjoint regions; no opaque white paint.
List<Rect> eraseRectV56(Rect original,Rect cut){
  if(!original.overlaps(cut))return [original];
  final r=original.intersect(cut);
  return [
    Rect.fromLTRB(original.left,original.top,original.right,r.top),
    Rect.fromLTRB(original.left,r.bottom,original.right,original.bottom),
    Rect.fromLTRB(original.left,r.top,r.left,r.bottom),
    Rect.fromLTRB(r.right,r.top,original.right,r.bottom),
  ].where((r)=>r.width>1e-5&&r.height>1e-5).toList();
}

List<Offset> outlineV56(String mode,Offset a,Offset b){
  if(mode=='line')return [a,b];
  final r=Rect.fromPoints(a,b);
  if(mode=='box')return [r.topLeft,r.topRight,r.bottomRight,r.bottomLeft,r.topLeft];
  if(mode=='ellipse')return List.generate(65,(i){
    final angle=2*math.pi*i/64;
    return r.center+Offset(r.width*.5*math.cos(angle),r.height*.5*math.sin(angle));
  });
  return [a,b];
}
