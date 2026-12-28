part of 'main.dart';

/// Offline, editable logo artwork. All shapes are original vector paths;
/// the export is rendered at 1024 px, not a screenshot of the controls.
class LogoStudioV599 extends StatefulWidget {
  const LogoStudioV599({super.key,required this.onExport});
  final Future<void> Function(Uint8List,String) onExport;
  @override State<LogoStudioV599> createState()=>_LogoStudioV599State();
}
class _LogoStudioV599State extends State<LogoStudioV599>{
  final _name=TextEditingController(text:'MARKA');
  final _tag=TextEditingController();
  final _boundary=GlobalKey();
  int _shape=0, _palette=0;
  bool _depth=true,_transparent=true,_serif=false,_busy=false;
  double _scale=1,_angle=0;
  String _format='PNG';
  static const _colors=[Color(0xff16856b),Color(0xffc8983d),Color(0xff3165b4),Color(0xff9a4a9b),Color(0xff27333a),Color(0xffd66b32)];
  @override void dispose(){_name.dispose();_tag.dispose();super.dispose();}
  Future<void> _export()async{
    if(_busy)return;
    setState(()=>_busy=true);
    try{
      await WidgetsBinding.instance.endOfFrame;
      if(!mounted)return;
      final boundary=_boundary.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if(boundary==null||boundary.size.width<=0)throw StateError('Önizleme hazırlanamadı.');
      final img=await boundary.toImage(pixelRatio:1024/boundary.size.width);
      try{
        final data=await img.toByteData(format:ui.ImageByteFormat.png);
        if(data==null)throw StateError('Logo oluşturulamadı.');
        await widget.onExport(data.buffer.asUint8List(data.offsetInBytes,data.lengthInBytes),_format);
      }finally{img.dispose();}
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:_UiText('Logo dosyalarına kaydedildi.')));
    }catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.toString())));}
    finally{if(mounted)setState(()=>_busy=false);}
  }
  @override Widget build(BuildContext context){
    final color=_colors[_palette];
    return Scaffold(appBar:AppBar(title:const _UiText('Logo Stüdyosu')),body:SafeArea(child:ListView(
      padding:const EdgeInsets.all(16),children:[
      Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:320),child:AspectRatio(aspectRatio:1,
        child:DecoratedBox(decoration:BoxDecoration(color:const Color(0xffeeeeee),borderRadius:BorderRadius.circular(12)),
          child:RepaintBoundary(key:_boundary,child:CustomPaint(painter:_LogoArtV599(
            shape:_shape,color:color,name:_name.text,tag:_tag.text,depth:_depth,transparent:_transparent&&_format=='PNG',
            serif:_serif,scale:_scale,angle:_angle))))))),
      const SizedBox(height:14),
      TextField(controller:_name,maxLength:26,onChanged:(_)=>setState((){}),decoration:InputDecoration(labelText:_ui('Marka adı'),border:const OutlineInputBorder())),
      TextField(controller:_tag,maxLength:42,onChanged:(_)=>setState((){}),decoration:InputDecoration(labelText:_ui('Slogan (isteğe bağlı)'),border:const OutlineInputBorder())),
      const _UiText('Şablon seç',style:TextStyle(fontWeight:FontWeight.w700)),
      SizedBox(height:84,child:ListView.separated(scrollDirection:Axis.horizontal,itemCount:12,separatorBuilder:(_,__)=>const SizedBox(width:8),itemBuilder:(_,i)=>InkWell(
        onTap:()=>setState(()=>_shape=i),borderRadius:BorderRadius.circular(12),child:Container(width:76,
          decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(12),border:Border.all(color:i==_shape?color:Colors.black12,width:i==_shape?2:1)),
          child:CustomPaint(painter:_LogoArtV599(shape:i,color:color,name:'',tag:'',depth:_depth,transparent:false,serif:false,scale:1,angle:0)))))),
      const SizedBox(height:12),const _UiText('Renk paleti'),
      Wrap(spacing:8,children:[for(var i=0;i<_colors.length;i++)IconButton(tooltip:'Renk ${i+1}',onPressed:()=>setState(()=>_palette=i),icon:Icon(i==_palette?Icons.check_circle:Icons.circle,color:_colors[i],size:32))]),
      Wrap(spacing:8,children:[
        FilterChip(label:const Text('3D'),selected:_depth,onSelected:(v)=>setState(()=>_depth=v)),
        FilterChip(label:const _UiText('Klasik font'),selected:_serif,onSelected:(v)=>setState(()=>_serif=v)),
        FilterChip(label:const _UiText('Şeffaf'),selected:_transparent&&_format=='PNG',onSelected:_format!='PNG'?null:(v)=>setState(()=>_transparent=v)),
      ]),
      Row(children:[const _UiText('Boyut'),Expanded(child:Slider(value:_scale,min:.65,max:1.25,onChanged:(v)=>setState(()=>_scale=v)))]),
      Row(children:[const _UiText('Döndür'),Expanded(child:Slider(value:_angle,min:-math.pi,max:math.pi,onChanged:(v)=>setState(()=>_angle=v)))]),
      Wrap(spacing:8,children:[for(final f in ['PNG','JPG','PDF'])ChoiceChip(label:Text(f),selected:_format==f,onSelected:(_)=>setState(()=>_format=f))]),
      const SizedBox(height:12),FilledButton.icon(onPressed:_busy?null:_export,icon:const Icon(Icons.download),label:_UiText(_busy?'Kaydediliyor…':'Logoyu kaydet')),
    ])));
  }
}

class _LogoArtV599 extends CustomPainter{
  const _LogoArtV599({required this.shape,required this.color,required this.name,required this.tag,required this.depth,required this.transparent,required this.serif,required this.scale,required this.angle});
  final int shape;final Color color;final String name,tag;final bool depth,transparent,serif;final double scale,angle;
  Path _polygon(int sides,double radius,{double phase=-math.pi/2}){
    final p=Path();
    for(var i=0;i<sides;i++){final a=phase+i*math.pi*2/sides;final x=math.cos(a)*radius,y=math.sin(a)*radius;if(i==0){p.moveTo(x,y);}else{p.lineTo(x,y);}}
    return p..close();
  }
  Path _shape(){
    switch(shape){
      case 0:return _polygon(6,72);
      case 1:return Path()..addRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-63,-63,126,126),const Radius.circular(27)));
      case 2:return _polygon(3,80);
      case 3:return Path()..addOval(const Rect.fromLTWH(-68,-68,136,136));
      case 4:return Path()..moveTo(-68,-55)..lineTo(68,-55)..lineTo(55,20)..quadraticBezierTo(35,59,0,72)..quadraticBezierTo(-35,59,-55,20)..close();
      case 5:return _polygon(4,77);
      case 6:return Path()..moveTo(-70,40)..quadraticBezierTo(-75,-55,0,-70)..quadraticBezierTo(78,-58,66,34)..quadraticBezierTo(0,82,-70,40)..close();
      case 7:return _polygon(8,70);
      case 8:return Path()..moveTo(-70,-18)..lineTo(-18,-70)..lineTo(70,18)..lineTo(18,70)..close();
      case 9:return Path()..moveTo(-70,0)..quadraticBezierTo(0,-110,70,0)..quadraticBezierTo(0,110,-70,0)..close();
      case 10:return Path()..moveTo(-73,-52)..lineTo(0,-29)..lineTo(73,-52)..lineTo(48,63)..lineTo(-48,63)..close();
      default:return Path()..addRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-76,-48,152,96),const Radius.circular(48)));
    }
  }
  @override void paint(Canvas canvas,Size size){
    if(!transparent)canvas.drawRect(Offset.zero&size,Paint()..color=Colors.white);
    canvas.save();canvas.scale(size.width/320,size.height/320);
    canvas.translate(160,name.isEmpty?160:120);canvas.rotate(angle);canvas.scale(scale);
    final p=_shape(), bounds=p.getBounds();
    if(depth){canvas.drawShadow(p,const Color(0x99000000),7,true);for(var i=9;i>=1;i--){canvas.save();canvas.translate(0,i.toDouble());canvas.drawPath(p,Paint()..color=Color.lerp(color,Colors.black,.35)!);canvas.restore();}}
    canvas.drawPath(p,Paint()..shader=(depth?LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:[Color.lerp(color,Colors.white,.36)!,color,Color.lerp(color,Colors.black,.23)!]):LinearGradient(colors:[color,color])).createShader(bounds));
    final inner=Paint()..color=Colors.white..style=PaintingStyle.stroke..strokeWidth=5..strokeCap=StrokeCap.round..strokeJoin=StrokeJoin.round;
    if(shape%3==0){canvas.drawPath(Path()..moveTo(-35,22)..lineTo(0,-32)..lineTo(35,22)..moveTo(-20,5)..lineTo(20,5),inner);}
    else if(shape%3==1){canvas.drawCircle(Offset.zero,31,inner);canvas.drawLine(const Offset(-24,24),const Offset(24,-24),inner);}
    else {canvas.drawPath(Path()..moveTo(-38,22)..lineTo(-12,-19)..lineTo(7,8)..lineTo(36,-31),inner);}
    canvas.restore();
    canvas.save();canvas.scale(size.width/320,size.height/320);
    void line(String value,double y,double fs,FontWeight weight){
      if(value.trim().isEmpty)return;
      final t=TextPainter(text:TextSpan(text:value,style:TextStyle(color:const Color(0xff172c29),fontSize:fs,fontWeight:weight,fontFamily:serif?'serif':null)),textDirection:TextDirection.ltr,maxLines:1)..layout();
      final factor=math.min(1.0,284/math.max(1.0,t.width));
      canvas.save();canvas.translate(160,y);canvas.scale(factor);t.paint(canvas,Offset(-t.width/2,0));canvas.restore();
    }
    line(name,217,30,FontWeight.w800);line(tag,260,14,FontWeight.w500);
    canvas.restore();
  }
  @override bool shouldRepaint(covariant _LogoArtV599 old)=>true;
}
