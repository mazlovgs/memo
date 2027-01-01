part of 'main.dart';

// The same normalized, rotated bounding box is used by SignatureGeometryV701
// in the native scan and PDF export paths. No screen pixels are persisted.
({Offset center,Size image,Size bounds}) signaturePoseV701(Size page,double aspect,double x,double y,double fraction,double angle,{double minFraction=.08,double maxFraction=.75,double maxHeight=.30}){
  var iw=math.min(page.width*fraction.clamp(minFraction,maxFraction),page.height*aspect*maxHeight).toDouble();
  var ih=iw/aspect;
  final rad=angle*math.pi/180,c=math.cos(rad).abs(),s=math.sin(rad).abs();
  var bw=iw*c+ih*s,bh=iw*s+ih*c;
  final scale=math.min(1.0,math.min(page.width/bw,page.height/bh));
  iw*=scale;ih*=scale;bw*=scale;bh*=scale;
  return (center:Offset(bw/2+x.clamp(0.0,1.0).toDouble()*math.max(0.0,page.width-bw),bh/2+y.clamp(0.0,1.0).toDouble()*math.max(0.0,page.height-bh)),image:Size(iw,ih),bounds:Size(bw,bh));
}

Future<Size> _signatureImageSizeV701(Uint8List bytes) async {
  final codec=await ui.instantiateImageCodec(bytes);
  try {final frame=await codec.getNextFrame();try{return Size(frame.image.width.toDouble(),frame.image.height.toDouble());}finally{frame.image.dispose();}}
  finally{codec.dispose();}
}

Future<(double,double,double,double)?> _placeSignatureV701(BuildContext context,Uint8List pageBytes,String signaturePath,double x,double y,double width,double angle,{bool pdf=false}) async {
  final signature=await File(signaturePath).readAsBytes();
  final pageSize=await _signatureImageSizeV701(pageBytes),sigSize=await _signatureImageSizeV701(signature);
  if(!context.mounted)return null;
  return Navigator.push<(double,double,double,double)>(context,MaterialPageRoute(builder:(_)=>_SignaturePlacementV701(page:pageBytes,signature:signature,pageSize:pageSize,aspect:sigSize.aspectRatio,x:x,y:y,fraction:width,angle:angle,pdf:pdf)));
}

@visibleForTesting
Widget signaturePlacementV701(Uint8List page,Uint8List signature,Size pageSize,double aspect,{double x=.5,double y=.5,double fraction=.3,double angle=0})=>_SignaturePlacementV701(page:page,signature:signature,pageSize:pageSize,aspect:aspect,x:x,y:y,fraction:fraction,angle:angle,pdf:false);

class _SignaturePlacementV701 extends StatefulWidget {
  const _SignaturePlacementV701({required this.page,required this.signature,required this.pageSize,required this.aspect,required this.x,required this.y,required this.fraction,required this.angle,required this.pdf});
  final Uint8List page,signature;
  final Size pageSize;
  final double aspect,x,y,fraction,angle;
  final bool pdf;
  @override State<_SignaturePlacementV701> createState()=>_SignaturePlacementV701State();
}
class _SignaturePlacementV701State extends State<_SignaturePlacementV701>{
  final pageKey=GlobalKey();
  late double x=widget.x,y=widget.y,fraction=widget.fraction,angle=widget.angle;
  late double startFraction,startAngle;
  Offset? startFocal,startCenter;
  double get minFraction=>widget.pdf ? .05 : .08;
  double get maxFraction=>widget.pdf ? .90 : .75;
  double get maxHeight=>widget.pdf ? .95 : .30;
  ({Offset center,Size image,Size bounds}) pose(Size p)=>signaturePoseV701(p,widget.aspect,x,y,fraction,angle,minFraction:minFraction,maxFraction:maxFraction,maxHeight:maxHeight);
  Offset local(Offset global)=>(pageKey.currentContext!.findRenderObject()! as RenderBox).globalToLocal(global);
  void moveCenter(Size page,Offset center){
    final b=pose(page).bounds;
    final tx=page.width-b.width,ty=page.height-b.height;
    x=tx<=.0001 ? .5 : ((center.dx-b.width/2)/tx).clamp(0.0,1.0).toDouble();
    y=ty<=.0001 ? .5 : ((center.dy-b.height/2)/ty).clamp(0.0,1.0).toDouble();
  }
  void resize(Size page,double value){final center=pose(page).center;fraction=value.clamp(minFraction,maxFraction).toDouble();moveCenter(page,center);}
  void rotate(Size page,double value){final center=pose(page).center;angle=value%360;moveCenter(page,center);}
  @override Widget build(BuildContext context)=>Scaffold(backgroundColor:const Color(0xFF232428),appBar:AppBar(backgroundColor:const Color(0xFF232428),foregroundColor:Colors.white,title:Text(_v670('İmzayı yerleştir','Place signature','Unterschrift platzieren')),actions:[TextButton(key:const ValueKey('signature-apply-v701'),onPressed:()=>Navigator.pop(context,(x,y,fraction,angle)),child:Text(_v670('Uygula','Apply','Anwenden'),style:const TextStyle(color:Colors.white,fontWeight:FontWeight.bold)))]),body:SafeArea(child:Column(children:[
    Padding(padding:const EdgeInsets.all(12),child:Text(_v670('Belgede istediğiniz noktaya dokunun veya imzayı sürükleyin. İki parmakla boyutlandırın ve döndürün.','Tap anywhere on the page or drag the signature. Pinch to resize and rotate.','Tippen Sie auf die Seite oder ziehen Sie die Unterschrift. Mit zwei Fingern skalieren und drehen.'),style:const TextStyle(color:Colors.white70),textAlign:TextAlign.center)),
    Expanded(child:Padding(padding:const EdgeInsets.all(12),child:LayoutBuilder(builder:(ctx,box){
      final fit=math.min(box.maxWidth/widget.pageSize.width,box.maxHeight/widget.pageSize.height);
      final page=widget.pageSize*fit,p=pose(page);
      return Center(child:SizedBox(key:pageKey,width:page.width,height:page.height,child:GestureDetector(key:const ValueKey('signature-page-v701'),behavior:HitTestBehavior.opaque,
        onTapUp:(d)=>setState(()=>moveCenter(page,d.localPosition)),
        onScaleStart:(d){startFocal=local(d.focalPoint);startCenter=pose(page).center;startFraction=fraction;startAngle=angle;},
        onScaleUpdate:(d){if(startFocal==null||startCenter==null)return;setState((){fraction=(startFraction*d.scale).clamp(minFraction,maxFraction).toDouble();angle=(startAngle+d.rotation*180/math.pi)%360;moveCenter(page,startCenter!+local(d.focalPoint)-startFocal!);});},
        onScaleEnd:(_){startFocal=null;startCenter=null;},
        child:Stack(clipBehavior:Clip.hardEdge,children:[
          Positioned.fill(child:Image.memory(widget.page,fit:BoxFit.fill)),
          Positioned(left:p.center.dx-p.image.width/2,top:p.center.dy-p.image.height/2,width:p.image.width,height:p.image.height,child:IgnorePointer(child:Transform.rotate(angle:angle*math.pi/180,child:Image.memory(widget.signature,fit:BoxFit.fill)))),
          Positioned(left:p.center.dx-p.bounds.width/2,top:p.center.dy-p.bounds.height/2,width:p.bounds.width,height:p.bounds.height,child:IgnorePointer(child:DecoratedBox(decoration:BoxDecoration(border:Border.all(color:Colors.tealAccent,width:2))))),
          // Corner handle scales about the signature center. Its hit area is
          // larger than the drawn circle and stays on the page near edges.
          Positioned(left:(p.center.dx+p.bounds.width/2-22).clamp(0.0,math.max(0.0,page.width-44)).toDouble(),top:(p.center.dy+p.bounds.height/2-22).clamp(0.0,math.max(0.0,page.height-44)).toDouble(),width:44,height:44,child:GestureDetector(key:const ValueKey('signature-size-v701'),behavior:HitTestBehavior.opaque,onPanStart:(d){startCenter=pose(page).center;startFocal=local(d.globalPosition);startFraction=fraction;},onPanUpdate:(d){if(startCenter==null||startFocal==null)return;final initial=(startFocal!-startCenter!).distance;if(initial<1)return;setState((){fraction=(startFraction*(local(d.globalPosition)-startCenter!).distance/initial).clamp(minFraction,maxFraction).toDouble();moveCenter(page,startCenter!);});},onPanEnd:(_){startCenter=null;startFocal=null;},onPanCancel:(){startCenter=null;startFocal=null;},child:const Center(child:CircleAvatar(radius:10,backgroundColor:Color(0xFF08735D),child:Icon(Icons.open_in_full,size:13,color:Colors.white))))),
        ]))));
    }))),
    Row(mainAxisAlignment:MainAxisAlignment.spaceEvenly,children:[
      IconButton(tooltip:_v670('Küçült','Smaller','Verkleinern'),onPressed:(){final p=(pageKey.currentContext?.findRenderObject() as RenderBox?)?.size;if(p!=null)setState(()=>resize(p,fraction-.04));},icon:const Icon(Icons.remove_circle_outline,color:Colors.white)),
      IconButton(tooltip:_v670('Büyüt','Larger','Vergrößern'),onPressed:(){final p=(pageKey.currentContext?.findRenderObject() as RenderBox?)?.size;if(p!=null)setState(()=>resize(p,fraction+.04));},icon:const Icon(Icons.add_circle_outline,color:Colors.white)),
      IconButton(tooltip:_v670('Sola döndür','Rotate left','Links drehen'),onPressed:(){final p=(pageKey.currentContext?.findRenderObject() as RenderBox?)?.size;if(p!=null)setState(()=>rotate(p,angle-15));},icon:const Icon(Icons.rotate_left,color:Colors.white)),
      IconButton(tooltip:_v670('Sağa döndür','Rotate right','Rechts drehen'),onPressed:(){final p=(pageKey.currentContext?.findRenderObject() as RenderBox?)?.size;if(p!=null)setState(()=>rotate(p,angle+15));},icon:const Icon(Icons.rotate_right,color:Colors.white)),
      IconButton(tooltip:_v670('Sıfırla','Reset','Zurücksetzen'),onPressed:()=>setState((){x=widget.x;y=widget.y;fraction=widget.fraction;angle=widget.angle;}),icon:const Icon(Icons.restart_alt,color:Colors.white)),
    ]),
    Padding(padding:const EdgeInsets.fromLTRB(12,4,12,12),child:Text(_v670('Görsel imzadır; sertifikalı dijital imza değildir.','Visual signature, not a certified digital signature.','Grafische, keine zertifizierte digitale Signatur.'),style:const TextStyle(color:Colors.white70),textAlign:TextAlign.center)),
  ])));
}
