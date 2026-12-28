part of 'main.dart';

/// Offline, editable logo artwork. All shapes are original vector paths;
/// the export is rendered at 2048 px, not a screenshot of the controls.
class LogoStudioV599 extends StatefulWidget {
  const LogoStudioV599({super.key,required this.onExport,this.pickImage});
  final Future<void> Function(Uint8List,String) onExport;
  final Future<String?> Function()? pickImage;
  @override State<LogoStudioV599> createState()=>_LogoStudioV599State();
}
class _LogoStudioV599State extends State<LogoStudioV599>{
  final _name=TextEditingController(text:'MARKA');
  final _tag=TextEditingController();
  final _boundary=GlobalKey();
  int _shape=0;
  bool _depth=true,_transparent=true,_serif=false,_busy=false;
  int _layer=0,_effect=1;
  bool _shadow=true;
  final _positions=[const Offset(160,115),const Offset(160,230),const Offset(160,268)];
  final _scales=[1.0,1.0,1.0],_angles=[0.0,0.0,0.0];
  final _layerColors=[const Color(0xff16856b),const Color(0xff172c29),const Color(0xff172c29)];
  ui.Image? _custom;
  Future<void> _import()async{
    try{
      final path=await widget.pickImage?.call();if(path==null||!mounted)return;
      final file=File(path);if(await file.length()>20000000)throw StateError('Görsel çok büyük.');
      final codec=await ui.instantiateImageCodec(await file.readAsBytes(),targetWidth:1024,allowUpscaling:false);
      try{
        final frame=await codec.getNextFrame();
        if(!mounted){frame.image.dispose();return;}
        final old=_custom;setState(()=>_custom=frame.image);old?.dispose();
      }finally{codec.dispose();}
    }catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.toString())));}
  }
  String _format='PNG';
  static const _colors=[Color(0xff16856b),Color(0xffc8983d),Color(0xff3165b4),Color(0xff9a4a9b),Color(0xff27333a),Color(0xffd66b32)];
  @override void dispose(){_name.dispose();_tag.dispose();_custom?.dispose();super.dispose();}
  Future<void> _export()async{
    if(_busy)return;
    setState(()=>_busy=true);
    try{
      await WidgetsBinding.instance.endOfFrame;
      if(!mounted)return;
      if(_format=='SVG'){
        await widget.onExport(Uint8List.fromList(utf8.encode(await _art().svg())),'SVG');
      }else{
      final recorder=ui.PictureRecorder();
      final canvas=Canvas(recorder);
      _art().paint(canvas,const Size(2048,2048));
      final picture=recorder.endRecording();
      final img=await picture.toImage(2048,2048);
      picture.dispose();
      try{
        final data=await img.toByteData(format:ui.ImageByteFormat.png);
        if(data==null)throw StateError('Logo oluşturulamadı.');
        await widget.onExport(data.buffer.asUint8List(data.offsetInBytes,data.lengthInBytes),_format);
      }finally{img.dispose();}
      }
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:_UiText('Logo dosyalarına kaydedildi.')));
    }catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.toString())));}
    finally{if(mounted)setState(()=>_busy=false);}
  }
  _LogoArtV599 _art()=>_LogoArtV599(
      shape:_shape,color:_layerColors[0],name:_name.text,tag:_tag.text,depth:_depth,transparent:_transparent&&(_format=='PNG'||_format=='SVG'),
      serif:_serif,scale:_scales[0],angle:_angles[0],positions:List.of(_positions),scales:List.of(_scales),
      angles:List.of(_angles),layerColors:List.of(_layerColors),effect:_effect,shadow:_shadow,custom:_custom);
  @override Widget build(BuildContext context){
    final color=_layerColors[0];
    return Scaffold(appBar:AppBar(title:const _UiText('Logo Stüdyosu')),body:SafeArea(child:ListView(
      padding:const EdgeInsets.all(16),children:[
      Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:320),child:AspectRatio(aspectRatio:1,
        child:DecoratedBox(decoration:BoxDecoration(color:const Color(0xffeeeeee),borderRadius:BorderRadius.circular(12)),
          child:GestureDetector(
          onPanUpdate:(d)=>setState((){
            final delta=d.delta;final width=(_boundary.currentContext?.findRenderObject() as RenderBox?)?.size.width??320;
            final next=_positions[_layer]+delta*(320/width);
            _positions[_layer]=Offset(next.dx.clamp(18.0,302.0).toDouble(),next.dy.clamp(18.0,302.0).toDouble());
          }),
          child:RepaintBoundary(key:_boundary,child:CustomPaint(painter:_art()))))))),
      const SizedBox(height:8),
      Wrap(spacing:6,children:[for(var i=0;i<3;i++)ChoiceChip(label:_UiText(['Simge','Marka adı','Slogan'][i]),selected:_layer==i,onSelected:(_)=>setState(()=>_layer=i))]),
      const _UiText('Seçili katmanı önizlemede sürükleyin.'),
      if(widget.pickImage!=null)Row(children:[Expanded(child:OutlinedButton.icon(onPressed:_busy?null:_import,icon:const Icon(Icons.add_photo_alternate_outlined),label:const _UiText('Resim ekle'))),
        if(_custom!=null)IconButton(onPressed:(){final old=_custom;setState(()=>_custom=null);old?.dispose();},icon:const Icon(Icons.delete_outline))]),
      const SizedBox(height:14),
      TextField(controller:_name,maxLength:26,onChanged:(_)=>setState((){}),decoration:InputDecoration(labelText:_ui('Marka adı'),border:const OutlineInputBorder())),
      TextField(controller:_tag,maxLength:42,onChanged:(_)=>setState((){}),decoration:InputDecoration(labelText:_ui('Slogan (isteğe bağlı)'),border:const OutlineInputBorder())),
      const _UiText('Şablon seç',style:TextStyle(fontWeight:FontWeight.w700)),
      SizedBox(height:84,child:ListView.separated(scrollDirection:Axis.horizontal,itemCount:12,separatorBuilder:(_,__)=>const SizedBox(width:8),itemBuilder:(_,i)=>InkWell(
        onTap:()=>setState((){_shape=i;final old=_custom;_custom=null;old?.dispose();}),borderRadius:BorderRadius.circular(12),child:Container(width:76,
          decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(12),border:Border.all(color:i==_shape?color:Colors.black12,width:i==_shape?2:1)),
          child:CustomPaint(painter:_LogoArtV599(shape:i,color:color,name:'',tag:'',depth:_depth,transparent:false,serif:false,scale:1,angle:0)))))),
      const SizedBox(height:12),const _UiText('Renk paleti'),
      Wrap(spacing:8,children:[for(var i=0;i<_colors.length;i++)IconButton(tooltip:'Renk ${i+1}',onPressed:()=>setState((){_layerColors[_layer]=_colors[i];}),icon:Icon(_layerColors[_layer]==_colors[i]?Icons.check_circle:Icons.circle,color:_colors[i],size:32))]),
      Wrap(spacing:8,children:[
        FilterChip(label:const Text('3D'),selected:_depth,onSelected:(v)=>setState(()=>_depth=v)),
        FilterChip(label:const _UiText('Klasik font'),selected:_serif,onSelected:(v)=>setState(()=>_serif=v)),
        FilterChip(label:const _UiText('Şeffaf'),selected:_transparent&&(_format=='PNG'||_format=='SVG'),onSelected:!['PNG','SVG'].contains(_format)?null:(v)=>setState(()=>_transparent=v)),
      ]),
      Wrap(spacing:6,children:[for(var i=0;i<5;i++)ChoiceChip(label:_UiText(['Mat','Metalik','Altın','Neon','Cam'][i]),selected:_effect==i,onSelected:(_)=>setState(()=>_effect=i)),
        FilterChip(label:const _UiText('Gölge'),selected:_shadow,onSelected:(v)=>setState(()=>_shadow=v))]),
      Row(children:[const _UiText('Boyut'),Expanded(child:Slider(value:_scales[_layer],min:.35,max:1.65,onChanged:(v)=>setState(()=>_scales[_layer]=v)))]),
      Row(children:[const _UiText('Döndür'),Expanded(child:Slider(value:_angles[_layer],min:-math.pi,max:math.pi,onChanged:(v)=>setState(()=>_angles[_layer]=v)))]),
      TextButton.icon(onPressed:()=>setState((){_positions[_layer]=[const Offset(160,115),const Offset(160,230),const Offset(160,268)][_layer];_scales[_layer]=1;_angles[_layer]=0;}),icon:const Icon(Icons.restart_alt),label:const _UiText('Konumu sıfırla')),
      Wrap(spacing:8,children:[for(final f in ['PNG','JPG','PDF','SVG'])ChoiceChip(label:Text(f),selected:_format==f,onSelected:(_)=>setState(()=>_format=f))]),
      const SizedBox(height:12),FilledButton.icon(onPressed:_busy?null:_export,icon:const Icon(Icons.download),label:_UiText(_busy?'Kaydediliyor…':'Logoyu kaydet')),
    ])));
  }
}

class _LogoArtV599 extends CustomPainter{
  const _LogoArtV599({required this.shape,required this.color,required this.name,required this.tag,required this.depth,required this.transparent,required this.serif,required this.scale,required this.angle,this.positions,this.scales,this.angles,this.layerColors,this.effect=1,this.shadow=true,this.custom});
  final int shape;final Color color;final String name,tag;final bool depth,transparent,serif;final double scale,angle;
  final List<Offset>? positions;final List<double>? scales,angles;final List<Color>? layerColors;final int effect;final bool shadow;final ui.Image? custom;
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
  Path _motif(){
    final p=Path();
    switch(shape){
      case 0:return p..moveTo(-35,22)..lineTo(0,-32)..lineTo(35,22)..moveTo(-20,5)..lineTo(20,5);
      case 1:return p..addOval(const Rect.fromLTWH(-30,-30,60,60))..moveTo(-22,22)..lineTo(22,-22);
      case 2:return p..moveTo(-38,22)..lineTo(-12,-19)..lineTo(7,8)..lineTo(36,-31);
      case 3:return p..addOval(const Rect.fromLTWH(-36,-20,72,40))..moveTo(-28,0)..lineTo(28,0)..moveTo(0,-36)..lineTo(0,36);
      case 4:return p..moveTo(-30,0)..lineTo(-8,24)..lineTo(35,-27);
      case 5:return p..moveTo(-30,30)..lineTo(-30,-30)..lineTo(0,7)..lineTo(30,-30)..lineTo(30,30);
      case 6:return p..moveTo(-35,28)..quadraticBezierTo(-5,-52,37,-31)..quadraticBezierTo(35,15,-35,28)..moveTo(-35,28)..lineTo(18,-12);
      case 7:return p..addOval(const Rect.fromLTWH(-16,-16,32,32))..moveTo(0,-42)..lineTo(0,-26)..moveTo(0,26)..lineTo(0,42)..moveTo(-42,0)..lineTo(-26,0)..moveTo(26,0)..lineTo(42,0);
      case 8:return p..moveTo(-35,-16)..lineTo(2,-16)..lineTo(2,-30)..lineTo(35,0)..lineTo(2,30)..lineTo(2,16)..lineTo(-35,16)..close();
      case 9:return p..moveTo(-37,0)..quadraticBezierTo(0,-40,37,0)..quadraticBezierTo(0,40,-37,0)..close()..addOval(const Rect.fromLTWH(-12,-12,24,24));
      case 10:return p..moveTo(-36,17)..lineTo(-30,-25)..lineTo(0,-4)..lineTo(30,-25)..lineTo(36,17)..close()..moveTo(-30,30)..lineTo(30,30);
      default:return p..moveTo(-36,0)..quadraticBezierTo(-18,-35,0,0)..quadraticBezierTo(18,35,36,0)..quadraticBezierTo(18,-35,0,0)..quadraticBezierTo(-18,35,-36,0)..close();
    }
  }
  List<Color> _gradient()=>effect==4?[Colors.white.withValues(alpha:.85),color.withValues(alpha:.35),color.withValues(alpha:.9)]:effect==2?const [Color(0xfffff3b3),Color(0xffb7791e),Color(0xffffdf7b),Color(0xff93601d)]:effect==0?[color,color]:effect==3?[Color.lerp(color,Colors.white,.65)!,color,Color.lerp(color,Colors.black,.45)!]:[Color.lerp(color,Colors.white,.55)!,color,Color.lerp(color,Colors.black,.32)!];
  // SVG uses the same editable path geometry, positions and colors as the preview.
  // Curve contours are sampled at a fine interval to preserve their silhouette.
  String _svgPath(Path path){
    final b=StringBuffer();
    for(final metric in path.computeMetrics()){
      final count=math.max(1,(metric.length/1.5).ceil());
      for(var i=0;i<=count;i++){
        final pos=metric.getTangentForOffset(metric.length*i/count)?.position;
        if(pos!=null)b.write('${i==0?'M':'L'}${pos.dx.toStringAsFixed(2)} ${pos.dy.toStringAsFixed(2)} ');
      }
      if(metric.isClosed)b.write('Z ');
    }
    return b.toString();
  }
  String _hex(Color c)=>'#${(c.toARGB32()&0xffffff).toRadixString(16).padLeft(6,'0')}';
  Future<String> svg()async{
    final b=StringBuffer('<svg xmlns="http://www.w3.org/2000/svg" width="2048" height="2048" viewBox="0 0 320 320">');
    if(!transparent)b.write('<rect width="320" height="320" fill="white"/>');
    final p=positions?[0]??const Offset(160,115);
    b.write('<g transform="translate(${p.dx} ${p.dy}) rotate(${angle*180/math.pi}) scale($scale)">');
    if(custom!=null){
      final img=custom!,ratio=144/math.max(custom!.width,custom!.height);
      final data=await img.toByteData(format:ui.ImageByteFormat.png);
      if(data==null)throw StateError('Görsel kodlanamadı.');
      final encoded=base64Encode(data.buffer.asUint8List(data.offsetInBytes,data.lengthInBytes));
      final w=img.width*ratio,h=img.height*ratio;
      b.write('<image x="${-w/2}" y="${-h/2}" width="$w" height="$h" href="data:image/png;base64,$encoded"/>');
    }else{
      final d=_svgPath(_shape()),colors=_gradient();
      b.write('<defs><linearGradient id="finish" x1="0%" y1="0%" x2="100%" y2="100%">');
      for(var i=0;i<colors.length;i++){b.write('<stop offset="${i/(colors.length-1)}" stop-color="${_hex(colors[i])}" stop-opacity="${colors[i].a}"/>');}
      b.write('</linearGradient></defs>');
      if(shadow)b.write('<path d="$d" fill="#000000" opacity="0.18" transform="translate(2 8)"/>');
      if(depth)for(var i=9;i>=1;i--){b.write('<path d="$d" fill="${_hex(Color.lerp(color,Colors.black,.35)!)}" transform="translate(0 $i)"/>');}
      b.write('<path d="$d" fill="url(#finish)"/><path d="${_svgPath(_motif())}" fill="none" stroke="white" stroke-width="5" stroke-linecap="round" stroke-linejoin="round"/>');
    }
    b.write('</g>');
    for(var i=1;i<=2;i++){
      final value=i==1?name:tag;if(value.trim().isEmpty)continue;
      final fs=i==1?30.0:14.0,weight=i==1?FontWeight.w800:FontWeight.w500;
      final t=TextPainter(text:TextSpan(text:value,style:TextStyle(fontSize:fs,fontWeight:weight,fontFamily:serif?'serif':null)),textDirection:TextDirection.ltr,maxLines:1)..layout();
      final pos=positions?[i]??Offset(160,i==1?230:268),factor=math.min(1.0,284/math.max(1.0,t.width))*(scales?[i]??1);
      final escaped=const HtmlEscape().convert(value);
      b.write('<g transform="translate(${pos.dx} ${pos.dy}) rotate(${(angles?[i]??0)*180/math.pi}) scale($factor)"><text text-anchor="middle" y="${fs*.32}" font-size="$fs" font-weight="${i==1?800:500}" font-family="${serif?'serif':'sans-serif'}" fill="${_hex(layerColors?[i]??const Color(0xff172c29))}">$escaped</text></g>');
      t.dispose();
    }
    b.write('</svg>');return b.toString();
  }
  @override void paint(Canvas canvas,Size size){
    if(!transparent)canvas.drawRect(Offset.zero&size,Paint()..color=Colors.white);
    canvas.save();canvas.scale(size.width/320,size.height/320);
    final pos=positions?[0]??Offset(160,name.isEmpty?160:120);
    canvas.translate(pos.dx,pos.dy);canvas.rotate(angle);canvas.scale(scale);
    if(custom!=null){
      final img=custom!;final ratio=144/math.max(img.width,img.height);
      canvas.drawImageRect(img,Rect.fromLTWH(0,0,img.width.toDouble(),img.height.toDouble()),Rect.fromCenter(center:Offset.zero,width:img.width*ratio,height:img.height*ratio),Paint()..filterQuality=FilterQuality.high);
    }else{
    final p=_shape(), bounds=p.getBounds();
    if(shadow)canvas.drawShadow(p,const Color(0x77000000),7,true);
    if(depth){for(var i=9;i>=1;i--){canvas.save();canvas.translate(0,i.toDouble());canvas.drawPath(p,Paint()..color=Color.lerp(color,Colors.black,.35)!);canvas.restore();}}
    final colors=_gradient();
    if(effect==3)canvas.drawPath(p,Paint()..color=color.withValues(alpha:.5)..maskFilter=const MaskFilter.blur(BlurStyle.normal,12));
    canvas.drawPath(p,Paint()..shader=LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:colors).createShader(bounds));
    final inner=Paint()..color=Colors.white..style=PaintingStyle.stroke..strokeWidth=5..strokeCap=StrokeCap.round..strokeJoin=StrokeJoin.round;
    canvas.drawPath(_motif(),inner);
    }
    canvas.restore();
    canvas.save();canvas.scale(size.width/320,size.height/320);
    void line(String value,double y,double fs,FontWeight weight,int layer){
      if(value.trim().isEmpty)return;
      final t=TextPainter(text:TextSpan(text:value,style:TextStyle(color:layerColors?[layer]??const Color(0xff172c29),fontSize:fs,fontWeight:weight,fontFamily:serif?'serif':null)),textDirection:TextDirection.ltr,maxLines:1)..layout();
      final factor=math.min(1.0,284/math.max(1.0,t.width));
      final pos=positions?[layer]??Offset(160,y+fs/2);
      canvas.save();canvas.translate(pos.dx,pos.dy);canvas.rotate(angles?[layer]??0);
      canvas.scale(factor*(scales?[layer]??1));t.paint(canvas,Offset(-t.width/2,-t.height/2));canvas.restore();
    }
    line(name,217,30,FontWeight.w800,1);line(tag,260,14,FontWeight.w500,2);
    canvas.restore();
  }
  @override bool shouldRepaint(covariant _LogoArtV599 old)=>true;
}
