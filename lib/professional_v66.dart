part of 'main.dart';

class _ProJobV66 {
  final String action;
  final Map<String,dynamic> args;
  const _ProJobV66(this.action,this.args);
}

class _PremiumCrownV66 extends StatelessWidget{
  final double size;
  const _PremiumCrownV66({this.size=25});
  @override Widget build(BuildContext context)=>Semantics(label:'Premium',child:SizedBox(width:size,height:size,child:Image.asset('assets/pro_v66/pro_crown.jpg',fit:BoxFit.contain,errorBuilder:(_,__,___)=>ShaderMask(shaderCallback:(r)=>const LinearGradient(colors:[Color(0xFFFFF1A2),Color(0xFFFFB800),Color(0xFFB36B00)],begin:Alignment.topLeft,end:Alignment.bottomRight).createShader(r),child:Icon(Icons.workspace_premium,size:size,color:Colors.white)))));
}

class _ProImageSelectV66 extends StatefulWidget{
  final List<String> paths;
  const _ProImageSelectV66({required this.paths});
  @override State<_ProImageSelectV66> createState()=>_ProImageSelectV66State();
}
class _ProImageSelectV66State extends State<_ProImageSelectV66>{
  late final chosen=widget.paths.toSet();
  @override Widget build(BuildContext context)=>SafeArea(child:FractionallySizedBox(heightFactor:.82,child:Column(children:[
    ListTile(title:Text('Gömülü görseller • '+widget.paths.length.toString()),trailing:TextButton(onPressed:()=>setState((){if(chosen.length==widget.paths.length){chosen.clear();}else{chosen.addAll(widget.paths);}}),child:const Text('Tümünü seç / kaldır'))),
    Expanded(child:GridView.builder(padding:const EdgeInsets.all(14),gridDelegate:const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:3,crossAxisSpacing:8,mainAxisSpacing:8),itemCount:widget.paths.length,itemBuilder:(_,i){
      final path=widget.paths[i];return InkWell(onTap:()=>setState((){if(!chosen.remove(path))chosen.add(path);}),child:Stack(fit:StackFit.expand,children:[
        Card(clipBehavior:Clip.antiAlias,child:Image.file(File(path),fit:BoxFit.contain,cacheWidth:300,errorBuilder:(_,__,___)=>const Icon(Icons.broken_image))),
        Positioned(right:0,top:0,child:Checkbox(value:chosen.contains(path),onChanged:(v)=>setState((){if(v==true){chosen.add(path);}else{chosen.remove(path);}})))
      ]));
    })),
    Padding(padding:const EdgeInsets.all(16),child:FilledButton.icon(onPressed:chosen.isEmpty?null:()=>Navigator.pop(context,widget.paths.where(chosen.contains).toList()),icon:const Icon(Icons.download),label:Text(chosen.length.toString()+' görseli kaydet'))),
  ])));
}

class _ConversionsPageV66 extends StatefulWidget{
  final Future<List<_ToolInput>> Function(String,bool) pick;
  const _ConversionsPageV66({required this.pick});
  @override State<_ConversionsPageV66> createState()=>_ConversionsPageV66State();
}
class _ConversionsPageV66State extends State<_ConversionsPageV66>{
  String kind='image',paper='auto';bool busy=false;String? error;
  final files=<_ToolInput>[];
  static const options=<String,String>{
    'image':'JPG / JPEG / PNG / WEBP / BMP / GIF / HEIC → PDF',
    'png':'PDF → PNG',
    'text':'TXT / Markdown → PDF',
    'csv':'CSV → PDF',
    'html':'HTML → PDF (metin)',
    'rtf':'RTF → PDF (metin)',
    'epub':'EPUB → PDF (metin)',
    'svg':'SVG → PDF',
  };
  String get mime=>kind=='image'?'image/*':kind=='png'?'application/pdf':'*/*';
  Future<void> pick()async{
    if(busy)return;setState((){busy=true;error=null;});
    try{
      final added=await widget.pick(mime,true);
      if(!mounted)return;
      setState((){for(final f in added){if(!files.any((x)=>x.path==f.path))files.add(f);}});
    }catch(e){if(mounted)setState(()=>error=e.toString());}
    finally{if(mounted)setState(()=>busy=false);}
  }
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('Diğer Çeviriler')),body:Column(children:[
    Expanded(child:ListView(padding:const EdgeInsets.all(16),children:[
      SceneV597(asset:toolVisualV597('Diğer Çeviriler'),height:112),
      const SizedBox(height:12),
      DropdownButtonFormField<String>(value:kind,isExpanded:true,decoration:const InputDecoration(labelText:'Dönüşüm biçimi',border:OutlineInputBorder()),items:options.entries.map((e)=>DropdownMenuItem(value:e.key,child:Text(e.value,overflow:TextOverflow.ellipsis))).toList(),onChanged:busy?null:(v){if(v!=null)setState((){kind=v;files.clear();error=null;});}),
      if(kind=='image'||kind=='svg')...[
        const SizedBox(height:12),
        DropdownButtonFormField<String>(value:paper,decoration:const InputDecoration(labelText:'Sayfa boyutu'),items:const [DropdownMenuItem(value:'auto',child:Text('Görsel oranı')),DropdownMenuItem(value:'a4',child:Text('A4'))],onChanged:busy?null:(v){if(v!=null)setState(()=>paper=v);}),
      ],
      if(['html','rtf','epub','text','csv'].contains(kind))const Padding(padding:EdgeInsets.symmetric(vertical:10),child:Text('Yerel, metin odaklı dönüşüm; karmaşık biçimlendirme ve gömülü görseller aktarılmaz.')),
      if(kind=='image')const Padding(padding:EdgeInsets.symmetric(vertical:10),child:Text('HEIC cihaz desteğine bağlıdır. Animasyonlu GIF ilk kare olarak alınır. TIFF desteklenmezse açık hata gösterilir.')),
      OutlinedButton.icon(onPressed:busy?null:pick,icon:const Icon(Icons.add_photo_alternate),label:const Text('Dosya ekle')),
      if(busy)const LinearProgressIndicator(),
      if(error!=null)Text(error!,style:TextStyle(color:Theme.of(context).colorScheme.error)),
      ReorderableListView.builder(shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),itemCount:files.length,onReorder:(a,b)=>setState((){if(b>a)b--;files.insert(b,files.removeAt(a));}),itemBuilder:(_,i){
        final f=files[i];return Card(key:ValueKey(f.path),child:ListTile(leading:kind=='image'?Image.file(File(f.path),width:42,height:48,fit:BoxFit.contain,cacheWidth:100,errorBuilder:(_,__,___)=>const Icon(Icons.image)):const Icon(Icons.description),title:Text(f.name,maxLines:2,overflow:TextOverflow.ellipsis),trailing:IconButton(icon:const Icon(Icons.close),onPressed:busy?null:()=>setState(()=>files.removeAt(i)))));
      }),
    ])),
    SafeArea(top:false,child:Padding(padding:const EdgeInsets.all(16),child:SizedBox(width:double.infinity,child:FilledButton.icon(onPressed:busy||files.isEmpty?null:()=>Navigator.pop(context,_ProJobV66('convert',{'kind':kind,'paper':paper,'paths':files.map((f)=>f.path).toList()})),icon:const Icon(Icons.picture_as_pdf),label:const Text('Dönüştür'))))),
  ]));
}
