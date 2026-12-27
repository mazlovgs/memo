import 'package:flutter/material.dart';

// Original, intentionally illustrative document scenes. No imported competitor art.
class DocumentSceneV592 extends StatelessWidget {
  const DocumentSceneV592({super.key,required this.kind,this.height=170});
  final int kind;
  final double height;
  @override Widget build(BuildContext context) => ClipRRect(
    borderRadius:BorderRadius.circular(20),
    child: SizedBox(height:height,width:double.infinity,
      child: TweenAnimationBuilder<double>(
        key:ValueKey(kind),tween:Tween<double>(begin:0,end:1),
        duration:MediaQuery.disableAnimationsOf(context)?Duration.zero:const Duration(milliseconds:800),
        curve:Curves.easeOutCubic,
        builder:(context,v,_)=>CustomPaint(painter:_DocumentScenePainter(kind,v)),
      )));
}

class _DocumentScenePainter extends CustomPainter {
  const _DocumentScenePainter(this.kind,this.progress);
  final int kind;
  final double progress;
  static const deep=Color(0xff103f38), mint=Color(0xffb7e5d5), teal=Color(0xff178a79), gold=Color(0xffe6bc67), red=Color(0xffc44248);
  void rect(Canvas c,Rect r,Color color,[double radius=5]) {
    c.drawRRect(RRect.fromRectAndRadius(r,Radius.circular(radius)),Paint()..color=color);
  }
  void line(Canvas c,Offset a,Offset b,Color color,[double width=2]){
    c.drawLine(a,b,Paint()..color=color..strokeWidth=width..strokeCap=StrokeCap.round);
  }
  void page(Canvas c,double x,double y,double w,double h,Color accent,{bool grid=false}){
    rect(c,Rect.fromLTWH(x+5,y+6,w,h),const Color(0x30103f38),9);
    rect(c,Rect.fromLTWH(x,y,w,h),Colors.white,9);
    rect(c,Rect.fromLTWH(x+11,y+12,w*.48,8),accent,3);
    for(var i=0;i<5;i++){
      final yy=y+32+i*12;
      if(yy<y+h-9)line(c,Offset(x+12,yy),Offset(x+w-12-(i%3)*7,yy),const Color(0xffc6d9d4),2);
    }
    if(grid)for(var i=1;i<4;i++){line(c,Offset(x+12+i*(w-24)/4,y+29),Offset(x+12+i*(w-24)/4,y+h-10),const Color(0xffd5e5e0),1);}
  }
  void phone(Canvas c,double x,double y,double w,double h){
    rect(c,Rect.fromLTWH(x+6,y+7,w,h),const Color(0x40103f38),17);
    rect(c,Rect.fromLTWH(x,y,w,h),deep,17);
    rect(c,Rect.fromLTWH(x+5,y+5,w-10,h-10),const Color(0xffecf7f0),13);
    rect(c,Rect.fromLTWH(x+w*.39,y+8,w*.22,4),deep,2);
  }
  @override void paint(Canvas c,Size s){
    c.drawRect(Offset.zero&s,Paint()..shader=const LinearGradient(colors:[Color(0xffe2f5ec),Color(0xffd3e4f0)],begin:Alignment.topLeft,end:Alignment.bottomRight).createShader(Offset.zero&s));
    c.save();
    final scale=(s.width/320<s.height/180?s.width/320:s.height/180);
    c.translate((s.width-320*scale)/2,(s.height-180*scale)/2);c.scale(scale);
    c.drawCircle(const Offset(78,60),40,Paint()..color=const Color(0xffc7eadc));
    c.drawCircle(const Offset(260,132),37,Paint()..color=const Color(0xffc8dedf));
    final dx=(1-progress)*22;
    if(kind==0||kind==1||kind==2){
      phone(c,101,9,119,162);
      page(c,117,30,87,108,kind==0?teal:red);
      if(kind==0){
        final y=43+progress*78;
        for(final v in <Offset>[const Offset(114,27),const Offset(207,27),const Offset(114,142),const Offset(207,142)]){
          final sx=v.dx<160?1.0:-1.0,sy=v.dy<85?1.0:-1.0;
          line(c,v,v+Offset(sx*14,0),teal,3);line(c,v,v+Offset(0,sy*14),teal,3);
        }
        rect(c,Rect.fromLTWH(116,y-7,89,14),const Color(0x33178a79),2);
        line(c,Offset(116,y),Offset(205,y),teal,2.5);
        c.drawCircle(const Offset(160,153),7,Paint()..color=teal);
      }else if(kind==1){
        rect(c,const Rect.fromLTWH(127,58,63,12),const Color(0x99e6bc67),3);
        final path=Path()..moveTo(127,110)..quadraticBezierTo(139,86,149,109)..quadraticBezierTo(165,127,175,105)..lineTo(189,99);
        c.drawPath(path,Paint()..color=teal..strokeWidth=3..style=PaintingStyle.stroke..strokeCap=StrokeCap.round);
        c.save();c.translate(226-dx,65+dx);c.rotate(.55);
        rect(c,const Rect.fromLTWH(0,0,10,54),deep,4);rect(c,const Rect.fromLTWH(0,42,10,13),gold,2);c.restore();
      }else{
        for(var i=0;i<4;i++){final y=59.0+i*12; c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(125,y,65.0-i*4,9),const Radius.circular(2)),Paint()..color=teal.withValues(alpha:.6*progress)..style=PaintingStyle.stroke..strokeWidth=1.5);}
      }
    }else if(kind==3||kind==4){
      page(c,54+dx,35,86,116,red);
      page(c,181-dx,35,86,116,teal,grid:kind==4);
      line(c,const Offset(148,90),const Offset(173,90),deep,3);
      final x=kind==3?173.0:148.0;
      line(c,Offset(x,90),Offset(x+(kind==3?-8:8),82),deep,3);line(c,Offset(x,90),Offset(x+(kind==3?-8:8),98),deep,3);
    }else if(kind==5){
      for(var i=0;i<3;i++){page(c,43+i*81.0,31+(i==1?0:12)+dx,71,107,[red,teal,gold][i],grid:i==1);}
    }else{
      page(c,83,43+dx,90,110,teal);
      page(c,157,24+dx,89,115,red);
      c.drawCircle(const Offset(234,119),24,Paint()..color=deep);
      line(c,const Offset(222,119),const Offset(231,128),mint,4);line(c,const Offset(231,128),const Offset(246,110),mint,4);
    }
    c.restore();
  }
  @override bool shouldRepaint(covariant _DocumentScenePainter old)=>old.progress!=progress||old.kind!=kind;
}

class ShowcaseCardV592 extends StatelessWidget{
  const ShowcaseCardV592({super.key,required this.title,required this.subtitle,required this.action,required this.kind,this.onTap,this.premium=false});
  final String title,subtitle,action;
  final int kind;
  final VoidCallback? onTap;
  final bool premium;
  @override Widget build(BuildContext context){
    final fg=premium?Colors.white:Theme.of(context).colorScheme.onSurface;
    return Card(clipBehavior:Clip.antiAlias,child:InkWell(onTap:onTap,child:Container(
      color:premium?const Color(0xff103f38):null,
      padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        DocumentSceneV592(kind:kind,height:115),
        const SizedBox(height:12),Text(title,style:TextStyle(color:fg,fontSize:19,fontWeight:FontWeight.w800)),
        const SizedBox(height:5),Text(subtitle,style:TextStyle(color:fg.withValues(alpha:.85))),
        const SizedBox(height:12),
        Row(children:[Expanded(child:Text(action,style:TextStyle(color:premium?const Color(0xfff0cc79):Theme.of(context).colorScheme.primary,fontWeight:FontWeight.w700))),Icon(Icons.arrow_forward_rounded,color:premium?const Color(0xfff0cc79):Theme.of(context).colorScheme.primary)]),
      ]))));
  }
}

class LaunchRevealV592 extends StatelessWidget{
  const LaunchRevealV592({super.key,required this.enabled,required this.child});
  final bool enabled;
  final Widget child;
  @override Widget build(BuildContext context){
    if(!enabled||MediaQuery.disableAnimationsOf(context))return child;
    return TweenAnimationBuilder<double>(tween:Tween<double>(begin:0,end:1),
      duration:const Duration(milliseconds:620),child:child,
      builder:(context,v,home)=>Stack(fit:StackFit.expand,children:[
        home!,
        if(v<1)IgnorePointer(child:Opacity(opacity:(1-v).clamp(0.0,1.0).toDouble(),child:ColoredBox(
          color:Theme.of(context).colorScheme.surface,child:Center(child:Transform.scale(scale:.82+.18*v,
            child:Image.asset('assets/tospik_brand_v592.png',width:108,height:108)))))),
      ]));
  }
}
