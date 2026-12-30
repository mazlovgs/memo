import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';

// Finite motion replays when a scene comes back into view, and when scrolling reverses.
class _SceneMotionV595 extends StatefulWidget {
  const _SceneMotionV595({required this.builder,required this.duration,super.key});
  final Widget Function(BuildContext,double,Widget?) builder;
  final Duration duration;
  @override State<_SceneMotionV595> createState()=>_SceneMotionV595State();
}
class _SceneMotionV595State extends State<_SceneMotionV595> with SingleTickerProviderStateMixin {
  late final AnimationController _motion=AnimationController(vsync:this,duration:widget.duration);
  ScrollPosition? _scroll;
  double? _lastOffset;
  int _direction=0;
  bool _visible=false,_queued=false,_reversed=false,_reduced=false;
  @override void didChangeDependencies(){
    super.didChangeDependencies();
    final reduce=MediaQuery.disableAnimationsOf(context);
    final next=Scrollable.maybeOf(context)?.position;
    if(next!=_scroll){
      _scroll?.removeListener(_onScroll);
      _scroll=next;_lastOffset=next!=null&&next.hasPixels?next.pixels:null;_direction=0;
      _scroll?.addListener(_onScroll);
    }
    _reduced=reduce;
    if(reduce){_motion.stop();_motion.value=1;}
    _schedule();
  }
  void _onScroll(){
    final position=_scroll;if(position==null||!position.hasPixels)return;
    final value=position.pixels,previous=_lastOffset??value;
    final delta=value-previous;_lastOffset=value;
    if(delta.abs()>.5){
      final dir=delta>0?1:-1;
      if(_direction!=0&&dir!=_direction)_reversed=true;
      _direction=dir;
    }
    _schedule();
  }
  void _schedule(){
    if(_queued)return;_queued=true;
    WidgetsBinding.instance.addPostFrameCallback((_){
      _queued=false;if(!mounted)return;
      final render=context.findRenderObject();
      if(render is! RenderBox||!render.hasSize)return;
      final rect=render.localToGlobal(Offset.zero)&render.size;
      final viewport=MediaQuery.sizeOf(context);
      final visible=rect.bottom>0&&rect.top<viewport.height&&rect.right>0&&rect.left<viewport.width;
      if(!_reduced&&visible&&(!_visible||_reversed))_motion.forward(from:0);
      if(!visible){_motion.stop();_motion.value=0;}
      _visible=visible;_reversed=false;
    });
  }
  @override Widget build(BuildContext context)=>AnimatedBuilder(animation:_motion,builder:(ctx,child)=>widget.builder(ctx,_reduced?1:Curves.easeInOutCubic.transform(_motion.value),child));
  @override void dispose(){_scroll?.removeListener(_onScroll);_motion.dispose();super.dispose();}
}
// Original, intentionally illustrative document scenes. No imported competitor art.
class DocumentSceneV592 extends StatelessWidget {
  const DocumentSceneV592({super.key,required this.kind,this.height=170});
  final int kind;
  final double height;
  @override Widget build(BuildContext context) => EditorialSceneV596(kind:kind,height:height);

}

/// Original generated editorial art, with a finite, per-scene entrance and live overlay.
class EditorialSceneV596 extends StatelessWidget{
  const EditorialSceneV596({super.key,required this.kind,this.height=240,this.brand=false});
  final int kind;
  final double height;
  final bool brand;
  static const _art=['scan','edit','ocr','library','convert','edit','library','premium'];
  static const _accent=[Color(0xff9edbff),Color(0xffffce8e),Color(0xffabedff),Color(0xffd5e7a5),Color(0xffe6c6ff),Color(0xffc7e9ae),Color(0xffc7e9ae),Color(0xffffdb88)];
  @override Widget build(BuildContext context){
    final k=kind.clamp(0,7).toInt();
    return ClipRRect(borderRadius:BorderRadius.circular(20),child:SizedBox(height:height,width:double.infinity,
      child:_SceneMotionV595(duration:const Duration(milliseconds:1200),builder:(ctx,v,_)=>
        Stack(fit:StackFit.expand,children:[
          Transform.scale(scale:1.04+.04*(1-v),child:Image.asset('assets/editorial_v596/${_art[k]}.jpg',fit:BoxFit.cover,
            errorBuilder:(_,__,___)=>CustomPaint(painter:_DocumentScenePainter(k,v)))),
          if(k==0||k==2) CustomPaint(painter:_EditorialSweepV596(v,_accent[k],k==2)),
          if(k==4) Align(alignment:Alignment.bottomCenter,child:Padding(padding:const EdgeInsets.all(10),child:
            Transform.translate(offset:Offset(0,12*(1-v)),child:Wrap(spacing:6,runSpacing:4,children:[
              for(final label in ['PDF','DOCX','XLSX','PPTX','JPG']) DecoratedBox(decoration:BoxDecoration(color:const Color(0xdd21242d),borderRadius:BorderRadius.circular(9)),
                child:Padding(padding:const EdgeInsets.symmetric(horizontal:8,vertical:5),child:Text(label,style:const TextStyle(color:Colors.white,fontSize:10,fontWeight:FontWeight.w700))))])))),
          if(brand) Positioned(top:12,right:12,child:Transform.scale(scale:.85+.15*v,child:Container(
            padding:const EdgeInsets.all(5),decoration:BoxDecoration(color:const Color(0xcc103f38),borderRadius:BorderRadius.circular(13)),
            child:Image.asset('assets/tospik_brand_v592.png',width:58,height:58)))),
        ]))));
  }
}
class _EditorialSweepV596 extends CustomPainter{
  const _EditorialSweepV596(this.v,this.accent,this.vertical);
  final double v;final Color accent;final bool vertical;
  @override void paint(Canvas canvas,Size s){
    final p=Paint()..color=accent.withValues(alpha:.28)..strokeWidth=2;
    if(vertical){final x=s.width*(.22+.56*v);canvas.drawLine(Offset(x,s.height*.15),Offset(x,s.height*.85),p);}
    else{final y=s.height*(.22+.56*v);canvas.drawLine(Offset(s.width*.13,y),Offset(s.width*.87,y),p);}
  }
  @override bool shouldRepaint(covariant _EditorialSweepV596 old)=>v!=old.v||accent!=old.accent||vertical!=old.vertical;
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
  void caption(Canvas c,String text,Offset at,Color color,double size){
    final painter=TextPainter(text:TextSpan(text:text,style:TextStyle(color:color,fontSize:size,fontWeight:FontWeight.w700)),textDirection:TextDirection.ltr)..layout();
    painter.paint(c,at);painter.dispose();
  }
  void page(Canvas c,double x,double y,double w,double h,Color accent,{bool grid=false}){
    rect(c,Rect.fromLTWH(x+5,y+6,w,h),const Color(0x30103f38),9);
    rect(c,Rect.fromLTWH(x,y,w,h),Colors.white,9);
    rect(c,Rect.fromLTWH(x+11,y+11,w*.48,12),accent,3);
    caption(c,grid?'XLSX':'PDF',Offset(x+14,y+13),Colors.white,5.8);
    if(w>=85 && h>=100){
      caption(c,'Studio North',Offset(x+11,y+25),deep,6.8);
      caption(c,'PROJECT NOTES',Offset(x+11,y+35),accent,5.2);
      for(var j=0;j<3;j++){
        rect(c,Rect.fromLTWH(x+11,y+46+j*12,w-22,10),j%2==0?const Color(0xffedf4f0):Colors.white,1);
        caption(c,['Review draft','Check details','Archive copy'][j],Offset(x+14,y+48+j*12),deep,4.7);
      }
      line(c,Offset(x+11,y+h-14),Offset(x+w-11,y+h-14),const Color(0xffb6ccc3),.65);
      caption(c,'01',Offset(x+w-18,y+h-11),deep,4.8);
      return;
    }
    final fold=Path()..moveTo(x+w-14,y)..lineTo(x+w,y+14)..lineTo(x+w-14,y+14)..close();
    c.drawPath(fold,Paint()..color=const Color(0xffe2e9e5));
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
    caption(c,'TospikPDF',Offset(x+13,y+15),deep,6);
    line(c,Offset(x+9,y+26),Offset(x+w-9,y+26),const Color(0xffb7d4c7),.8);
    line(c,Offset(x+w*.35,y+h-7),Offset(x+w*.65,y+h-7),deep,1.5);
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
      if(kind==0)rect(c,const Rect.fromLTWH(108,28,105,117),const Color(0xff3b514c),5);
      page(c,117,30,87,108,kind==0?teal:red);
      if(kind==0){
        final y=43+progress*78;
        for(final v in <Offset>[const Offset(114,27),const Offset(207,27),const Offset(114,142),const Offset(207,142)]){
          final sx=v.dx<160?1.0:-1.0,sy=v.dy<85?1.0:-1.0;
          line(c,v,v+Offset(sx*14,0),teal,3);line(c,v,v+Offset(0,sy*14),teal,3);
        }
        rect(c,Rect.fromLTWH(116,y-7,89,14),const Color(0x33178a79),2);
        line(c,Offset(116,y),Offset(205,y),teal,2.5);
        c.drawCircle(const Offset(160,153),9,Paint()..color=deep);
        c.drawCircle(const Offset(160,153),6,Paint()..color=Colors.white);
      }else if(kind==1){
        rect(c,Rect.fromLTWH(127,58,63*progress,12),const Color(0x99e6bc67),3);
        final path=Path()..moveTo(127,110)..quadraticBezierTo(139,86,149,109)..quadraticBezierTo(165,127,175,105)..lineTo(189,99);
        for(final metric in path.computeMetrics()){
          c.drawPath(metric.extractPath(0,metric.length*progress),Paint()..color=teal..strokeWidth=3..style=PaintingStyle.stroke..strokeCap=StrokeCap.round);
        }
        for(var j=0;j<3;j++){
          rect(c,Rect.fromLTWH(116+j*29.0,145,26,12),j==0?teal:const Color(0xffdce9e2),3);
          caption(c,['✎','T','▱'][j],Offset(124+j*29.0,147),j==0?Colors.white:deep,6);
        }
        c.save();c.translate(226-dx,65+dx);c.rotate(.55);
        rect(c,const Rect.fromLTWH(0,0,10,54),deep,4);rect(c,const Rect.fromLTWH(0,42,10,13),gold,2);c.restore();
      }else{
        page(c,229,48,75,97,teal);
        caption(c,'OCR',const Offset(243,35),deep,8);
        for(var i=0;i<4;i++){final y=59.0+i*12; c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(125,y,65.0-i*4,9),const Radius.circular(2)),Paint()..color=teal.withValues(alpha:.6*progress)..style=PaintingStyle.stroke..strokeWidth=1.5);}
      }
    }else if(kind==3||kind==4){
      page(c,54+dx,35,86,116,red);
      page(c,181-dx,35,86,116,teal,grid:kind==4);
      if(kind==4){
        rect(c,Rect.fromLTWH(62+dx,116,70,21),red,5);
        caption(c,'PDF',Offset(83+dx,121),Colors.white,9);
        rect(c,Rect.fromLTWH(189-dx,116,70,21),const Color(0xff2e659c),5);
        caption(c,'DOCX',Offset(206-dx,121),Colors.white,8);
      }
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

class LaunchRevealV592 extends StatefulWidget{
  const LaunchRevealV592({super.key,required this.enabled,required this.child});
  final bool enabled;
  final Widget child;
  @override State<LaunchRevealV592> createState()=>_LaunchRevealV599State();
}
class _LaunchRevealV599State extends State<LaunchRevealV592>{
  bool _done=false;
  @override Widget build(BuildContext context){
    final skip=_done||!widget.enabled||MediaQuery.disableAnimationsOf(context);
    return Stack(fit:StackFit.expand,children:[
      widget.child,
      if(!skip) TweenAnimationBuilder<double>(tween:Tween<double>(begin:0,end:1),
      duration:const Duration(milliseconds:1250),onEnd:(){if(mounted)setState(()=>_done=true);},
      builder:(context,v,home)=>Stack(fit:StackFit.expand,children:[
        if(v<1)AbsorbPointer(child:Opacity(opacity:((1-v)/.18).clamp(0.0,1.0).toDouble(),child:ColoredBox(
          color:Theme.of(context).colorScheme.surface,child:Center(child:FittedBox(fit:BoxFit.scaleDown,child:SizedBox(width:300,height:300,
            child:Stack(alignment:Alignment.center,children:[
              for(int i=0;i<10;i++) Transform.translate(
                offset:Offset(math.cos(i*math.pi/5+v*6.28)*108,math.sin(i*math.pi/5+v*6.28)*108),
                child:Transform.rotate(angle:math.sin(i+v*6)*.32,
                  child:Icon(const [Icons.picture_as_pdf,Icons.document_scanner,Icons.image_outlined,Icons.edit_outlined,Icons.folder_open,Icons.compress,Icons.text_fields,Icons.lock_outline,Icons.draw_outlined,Icons.description_outlined][i],
                  color:const Color(0xff6ab69a).withValues(alpha:.60+.30*math.sin(i+v*4).abs()),size:34))),
              Image.asset('assets/tospik_brand_v592.png',width:144,height:144),
            ])))))))
      ])),
    ]);
  }
}

/// The actual TospikPDF artwork floats above a restrained metallic ribbon.
/// Finite animation respects Android's reduced-motion preference.
class PremiumHeroV593 extends StatelessWidget {
  const PremiumHeroV593({super.key,this.height=220});
  final double height;
  @override Widget build(BuildContext context)=>SizedBox(height:height,child:Stack(fit:StackFit.expand,children:[SceneV597(asset:'premium',height:height),Align(alignment:Alignment.centerRight,child:BrandMedallionV598(size:height*.65))]));
}
class _GoldRibbonV593 extends CustomPainter {
  const _GoldRibbonV593(this.progress);
  final double progress;
  @override void paint(Canvas canvas,Size size){
    final r=Offset.zero&size;
    canvas.drawRect(r,Paint()..shader=const RadialGradient(
      center:Alignment(.15,-.4),radius:1.05,colors:[Color(0xff35332b),Color(0xff151918)]).createShader(r));
    final w=size.width,h=size.height;
    final path=Path()..moveTo(-w*.1,h*.64)..cubicTo(w*.22,h*.03,w*.42,h*.98,w*.73,h*.33)
      ..quadraticBezierTo(w*.92,h*.04,w*1.1,h*.19)..lineTo(w*1.1,h*.42)
      ..cubicTo(w*.7,h*.29,w*.72,h*.91,w*.4,h*.72)..quadraticBezierTo(w*.12,h*.43,-w*.1,h*.92)..close();
    canvas.drawPath(path,Paint()..shader=LinearGradient(
      begin:Alignment(-1+progress*.5,-1),end:Alignment.bottomRight,
      colors:const [Color(0xff8e6128),Color(0xffffe6a1),Color(0xffad7631),Color(0xfff2d189),Color(0xff80501a)],
      stops:const [0,.28,.48,.73,1]).createShader(r));
    final thin=Path()..moveTo(-10,h*.85)..cubicTo(w*.4,h*.17,w*.62,h*1.04,w+10,h*.27);
    canvas.drawPath(thin,Paint()..color=const Color(0x99ffe5aa)..style=PaintingStyle.stroke..strokeWidth=1.1);
  }
  @override bool shouldRepaint(covariant _GoldRibbonV593 old)=>old.progress!=progress;
}

class CompactShowcaseV593 extends StatelessWidget {
  const CompactShowcaseV593({super.key,required this.title,required this.subtitle,required this.onTap,this.premium=false,this.expanded=false});
  final String title,subtitle;
  final VoidCallback? onTap;
  final bool premium,expanded;
  @override Widget build(BuildContext context){
    final colors=Theme.of(context).colorScheme;
    final foreground=premium?const Color(0xffffe3a4):colors.onSurface;
    if(premium)return Padding(padding:const EdgeInsets.only(top:10,bottom:18),child:LayoutBuilder(builder:(context,box){
      final width=box.maxWidth;
      final medal=(width*.34).clamp(128.0,148.0).toDouble();
      final left=width*.61;
      return SizedBox(height:126,child:Stack(clipBehavior:Clip.none,children:[
        Positioned.fill(child:Material(color:const Color(0xff112e26),borderRadius:BorderRadius.circular(20),
          clipBehavior:Clip.antiAlias,child:InkWell(onTap:onTap,child:Stack(fit:StackFit.expand,children:[
            const DecoratedBox(decoration:BoxDecoration(gradient:LinearGradient(colors:[Color(0xff0d3027),Color(0xff1a4537),Color(0xff102b24)]))),
            Positioned(right:0,top:0,bottom:0,width:width*.25,child:const Opacity(opacity:.23,child:CustomPaint(painter:MintBackdropV598()))),
            Positioned(left:16,top:14,bottom:12,width:math.max(60.0,left-medal/2-22),child:Column(mainAxisAlignment:MainAxisAlignment.center,crossAxisAlignment:CrossAxisAlignment.start,children:[
              Text(title,maxLines:2,style:const TextStyle(color:Color(0xffffe3a4),fontWeight:FontWeight.w800,fontSize:18,height:1.04)),
              const SizedBox(height:7),Flexible(child:Text(subtitle,maxLines:3,overflow:TextOverflow.ellipsis,style:const TextStyle(color:Colors.white,fontSize:12,height:1.16))),
              const SizedBox(height:4),const Icon(Icons.arrow_forward_rounded,color:Color(0xffffe3a4),size:18),
            ])),
          ])))),
        Positioned(left:left-medal/2,top:(126-medal)/2,child:IgnorePointer(child:Transform.scale(scale:1.25,child:BrandMedallionV598(size:medal)))),
        Positioned(right:13,top:0,bottom:0,child:IgnorePointer(child:Icon(Icons.auto_awesome,color:const Color(0xffffdf93).withValues(alpha:.65),size:28))),
      ]));
    }));
    if(expanded){
      return Padding(padding:const EdgeInsets.only(bottom:14),child:Material(
        color:colors.surfaceContainerLow,borderRadius:BorderRadius.circular(20),clipBehavior:Clip.antiAlias,child:InkWell(onTap:onTap,
        child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          const Padding(padding:EdgeInsets.all(8),child:SceneV597(asset:'intro',height:226)),
          Padding(padding:const EdgeInsets.fromLTRB(18,6,16,16),child:Row(children:[
            Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Text(title,style:TextStyle(color:foreground,fontSize:22,fontWeight:FontWeight.w800)),
              const SizedBox(height:6),Text(subtitle,maxLines:3,overflow:TextOverflow.ellipsis,style:TextStyle(color:foreground,fontSize:13)),
            ])),const SizedBox(width:10),Icon(Icons.arrow_forward_rounded,color:colors.primary),
          ])),
        ]))));
    }
    return Padding(padding:const EdgeInsets.only(bottom:10),child:Material(
      color:premium?const Color(0xff202522):colors.surfaceContainerLow,
      shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(18),side:BorderSide(color:premium?const Color(0xff806337):colors.outlineVariant)),
      clipBehavior:Clip.antiAlias,child:InkWell(onTap:onTap,child:Padding(padding:const EdgeInsets.all(12),
        child:Row(children:[
          if(!premium)...[SizedBox(width:92,child:DocumentSceneV592(kind:1,height:82)),const SizedBox(width:14)],
          Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Text(title,style:TextStyle(color:foreground,fontSize:16,fontWeight:FontWeight.w800)),
            const SizedBox(height:5),Text(subtitle,style:TextStyle(color:foreground,fontSize:12.5),maxLines:3,overflow:TextOverflow.ellipsis),
          ])),
          const SizedBox(width:8),if(premium)const BrandMedallionV598(size:80) else Icon(Icons.chevron_right,color:foreground),
        ])))));
  }
}

const toolVisualIdsV597 = <String>[
  'PDF Birleştir',
  'PDF Ayır',
  'PDF Sıkıştır',
  'PDF -> Word',
  'Word -> PDF',
  'PDF -> JPG',
  'JPG -> PDF',
  'PDF Döndür',
  'Sayfa Numaraları',
  'Filigran',
  'PDF İmzala',
  'OCR PDF',
  'PDF Oluştur',
  'TXT Dışa Aktar',
  'Resim Sıkıştır',
  'PDF -> PowerPoint',
  'PDF -> Excel',
  'PowerPoint -> PDF',
  'Excel -> PDF',
  "PDF'yi Düzenle",
  'PDF Kilidini Aç',
  "PDF'yi Koru",
  'PDF Organize Et',
  "PDF'yi Onar",
  'PDF -> PDF/A',
  "PDF'yi Kırp",
  "JPG'e Dönüştür",
  "JPG'den Dönüştür",
  'Resmi Boyutlandır',
  'Metinden DOCX',
  'Metin Düzenle',
  'Logo Stüdyosu',
];
String toolVisualV597(String id,{bool operation=false}) {
  const pro={'Akıllı Form Doldur':'pro_form','Hedef Boyuta Sıkıştır':'pro_compress','Kalıcı Bilgi Gizle':'pro_redact','Profesyonel Okuyucu':'pro_reader','PDF Resimlerini Çıkar':'pro_extract','PDF Karşılaştır':'pro_compare','Kimlik Tara':'pro_id','Kitap Tara':'pro_book','Fiş ve Fatura Tara':'pro_receipt','Fiş ve Fatura Bilgileri':'pro_receipt_data','Diğer Çeviriler':'pro_convert'};
  if(pro.containsKey(id))return pro[id]!;

  if(id=='Metin Düzenle')return operation?'flow_31':'tool_31';
  if(id=='Logo Stüdyosu')return operation?'flow_32':'tool_32';
  final i=toolVisualIdsV597.indexOf(id);
  return i<0?'tool_30':(operation?'flow_':'tool_')+i.toString().padLeft(2,'0');
}

/// A bounded animation with idle pauses. Only a visible, current route animates.
/// No images are regenerated per tick; the child is decoded once.
class SceneV597 extends StatefulWidget {
  const SceneV597({super.key,required this.asset,this.height=144,this.width,this.brand=false,this.animate=true,this.fit=BoxFit.cover});
  final String asset;
  final double height;
  final double? width;
  final bool brand,animate;
  final BoxFit fit;
  @override State<SceneV597> createState()=>_SceneV597State();
}
class _SceneV597State extends State<SceneV597> with SingleTickerProviderStateMixin,WidgetsBindingObserver {
  late final AnimationController motion=AnimationController(vsync:this,duration:const Duration(milliseconds:2300));
  Timer? pulse;
  bool active=true;
  @override void initState(){
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {if(mounted)_play();});
    pulse=Timer.periodic(const Duration(milliseconds:3200),(_){if(mounted)_play();});
  }
  @override void didChangeAppLifecycleState(AppLifecycleState state){
    active=state==AppLifecycleState.resumed;
    if(!active)motion.stop();else if(mounted)_play();
  }
  void _play(){
    if(!mounted)return;
    if(!active||!widget.animate||MediaQuery.disableAnimationsOf(context)||!TickerMode.of(context)||ModalRoute.of(context)?.isCurrent==false){motion.stop();return;}
    final render=context.findRenderObject();
    if(render is! RenderBox||!render.attached||!render.hasSize){motion.stop();return;}
    final r=render.localToGlobal(Offset.zero)&render.size, screen=MediaQuery.sizeOf(context);
    if(r.bottom<=0||r.top>=screen.height||r.right<=0||r.left>=screen.width){motion.stop();return;}
    if(!motion.isAnimating)motion.forward(from:0);
  }
  @override void dispose(){pulse?.cancel();WidgetsBinding.instance.removeObserver(this);motion.dispose();super.dispose();}
  @override Widget build(BuildContext context){
    final reduced=MediaQuery.disableAnimationsOf(context)||!widget.animate;
    return ClipRRect(borderRadius:BorderRadius.circular(14),child:SizedBox(height:widget.height,width:widget.width??double.infinity,
      child:AnimatedBuilder(animation:motion,
        child:Image.asset(widget.asset.startsWith('pro_')?'assets/pro_v66/${widget.asset}.jpg':'assets/visual_v597/${widget.asset}.jpg',fit:widget.fit,
          errorBuilder:(_,__,___)=>const Center(child:Icon(Icons.description_outlined))),
        builder:(ctx,child){
          final t=reduced?0.0:math.sin(motion.value*math.pi);
          final slide=reduced?0.0:math.sin(motion.value*math.pi*2);
          return Stack(fit:StackFit.expand,children:[
            Transform.translate(offset:widget.fit==BoxFit.contain?Offset.zero:Offset(slide*2, -t*3),child:Transform.scale(scale:widget.fit==BoxFit.contain?1-t*.025:1+t*.055,child:child)),
            if(widget.brand)Positioned(top:8,right:8,child:Transform.rotate(angle:slide*.065,child:
              Image.asset('assets/tospik_brand_v592.png',width:50,height:50))),
            if(!reduced&&widget.height>=100)IgnorePointer(child:CustomPaint(painter:_SceneLightV597(motion.value))),
          ]);
        })));
  }
}
class _SceneLightV597 extends CustomPainter{
  const _SceneLightV597(this.value);
  final double value;
  @override void paint(Canvas canvas,Size size){
    if(value<=0||value>=1)return;
    final x=(value*1.6-.3)*size.width;
    final rect=Rect.fromLTWH(x-size.width*.16,0,size.width*.32,size.height);
    final paint=Paint()..shader=LinearGradient(colors:[Colors.white.withValues(alpha:0),Colors.white.withValues(alpha:.13*math.sin(value*math.pi)),Colors.white.withValues(alpha:0)]).createShader(rect);
    canvas.drawRect(rect,paint);
  }
  @override bool shouldRepaint(covariant _SceneLightV597 old)=>old.value!=value;
}

/// Subtle original geometric motif, never a bitmap from another application.
class MintBackdropV598 extends CustomPainter {
  const MintBackdropV598();
  @override void paint(Canvas canvas, Size size) {
    final p=Paint()..color=const Color(0x0B168A68);
    final w=size.width,h=size.height;
    canvas.drawCircle(Offset(w*.93,h*.10),w*.36,p);
    canvas.drawCircle(Offset(w*.03,h*.72),w*.29,p);
    canvas.drawPath(Path()..moveTo(w*.68,0)..lineTo(w,0)..lineTo(w,h*.34)..close(),p);
    p..style=PaintingStyle.stroke..strokeWidth=1.2..color=const Color(0x12168A68);
    for(int i=0;i<4;i++){canvas.drawCircle(Offset(w*.92,h*.12),w*(.18+i*.06),p);}
  }
  @override bool shouldRepaint(covariant MintBackdropV598 old)=>false;
}

class BrandMedallionV598 extends StatelessWidget {
  const BrandMedallionV598({super.key,required this.size,this.gold=true});
  final double size; final bool gold;
  @override Widget build(BuildContext context)=>_SceneMotionV595(
    duration:const Duration(milliseconds:1700),
    builder:(ctx,t,_) {
      final wave=math.sin(t*math.pi);
      return SizedBox(width:size,height:size,child:Center(child:Transform.rotate(
        angle:wave*.14,child:Transform.scale(scale:1+wave*.045,child:Container(
          width:size*.88,height:size*.88,padding:EdgeInsets.all(size*.09),
          decoration:BoxDecoration(shape:BoxShape.circle,
            gradient:LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,
              colors:gold?const [Color(0xfffff2b1),Color(0xffc99132),Color(0xffffe19a),Color(0xff8a601d)]:const [Color(0xffe6faef),Color(0xff8bc4a7),Color(0xffdcf6e8)]),
            border:Border.all(color:gold?const Color(0xffffe5a5):const Color(0xffb6e4cc),width:2),
            boxShadow:const [BoxShadow(color:Color(0x30000000),blurRadius:9,offset:Offset(0,4))]),
          child:Image.asset('assets/tospik_brand_v592.png',fit:BoxFit.contain),
        )))));
    });
}

/// Raised, static icon treatment for compact storage and scan categories.
class RaisedIconV598 extends StatelessWidget {
  const RaisedIconV598({super.key,required this.icon,this.size=46});
  final IconData icon; final double size;
  @override Widget build(BuildContext context)=>Container(width:size,height:size,
    decoration:BoxDecoration(borderRadius:BorderRadius.circular(size*.28),
      gradient:const LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:[Color(0xffd5f5e4),Color(0xff5eb897)]),
      border:Border.all(color:const Color(0xffa3e4c3)),boxShadow:const [BoxShadow(color:Color(0x29156145),blurRadius:5,offset:Offset(1,3))]),
    child:Icon(icon,color:const Color(0xff125642),size:size*.58));
}

/// Original per-tool artwork, retained while a document is selected.
class ToolBannerV672 extends StatelessWidget {
  const ToolBannerV672({super.key,required this.tool,this.height=100});
  final String tool; final double height;
  @override Widget build(BuildContext context){
    final scheme=Theme.of(context).colorScheme;
    return Padding(padding:const EdgeInsets.fromLTRB(12,5,12,5),child:Container(
      decoration:BoxDecoration(color:scheme.primaryContainer.withValues(alpha:.28),borderRadius:BorderRadius.circular(16),border:Border.all(color:scheme.outlineVariant),boxShadow:[BoxShadow(color:scheme.shadow.withValues(alpha:.09),blurRadius:7,offset:const Offset(0,3))]),
      clipBehavior:Clip.antiAlias,
      child:SceneV597(key:ValueKey('banner/$tool'),asset:toolVisualV597(tool,operation:true),height:height,fit:BoxFit.contain),
    ));
  }
}

/// Compact, uncropped original artwork in the tool title.
class ToolTitleV676 extends StatelessWidget {
  const ToolTitleV676({super.key,required this.tool,required this.label});
  final String tool,label;
  @override Widget build(BuildContext context)=>Row(children:[
    Container(width:44,height:44,padding:const EdgeInsets.all(3),decoration:BoxDecoration(
      gradient:LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:[Theme.of(context).colorScheme.surface,Theme.of(context).colorScheme.primaryContainer]),
      borderRadius:BorderRadius.circular(13),border:Border.all(color:Theme.of(context).colorScheme.outlineVariant),
      boxShadow:[BoxShadow(color:Theme.of(context).colorScheme.shadow.withValues(alpha:.15),blurRadius:5,offset:const Offset(0,3))]),
      child:SceneV597(asset:toolVisualV597(tool,operation:true),width:36,height:36,fit:BoxFit.contain,animate:false)),
    const SizedBox(width:8),Expanded(child:Text(label,maxLines:1,overflow:TextOverflow.ellipsis)),
  ]);
}


/// Artwork is only shown before a document is selected; the real document owns the preview afterwards.
class ToolEmptySceneV677 extends StatelessWidget{
  const ToolEmptySceneV677({super.key,required this.tool});
  final String tool;
  @override Widget build(BuildContext context){
    final c=Theme.of(context).colorScheme;
    return LayoutBuilder(builder:(_,box){
      final h=math.min(190.0,math.max(64.0,box.maxHeight.isFinite?box.maxHeight*.55:140.0));
      return Center(child:Container(width:math.min(280.0,box.maxWidth),margin:const EdgeInsets.all(8),padding:const EdgeInsets.all(6),
        decoration:BoxDecoration(gradient:LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:[c.surface,c.primaryContainer,c.surfaceContainerLow]),
        border:Border.all(color:c.outlineVariant),borderRadius:BorderRadius.circular(22),boxShadow:[BoxShadow(color:c.shadow.withValues(alpha:.16),blurRadius:14,offset:const Offset(0,6))]),
        child:SceneV597(asset:toolVisualV597(tool,operation:true),height:h,fit:BoxFit.contain)));
    });
  }
}
