part of 'main.dart';

class _OfficeEditorV679 extends StatefulWidget {
  const _OfficeEditorV679({required this.item,required this.onExternal});
  final ProcessedItem item;
  final VoidCallback onExternal;
  @override State<_OfficeEditorV679> createState()=>_OfficeEditorV679State();
}
class _OfficeEditorV679State extends State<_OfficeEditorV679>{
  static const _channel=MethodChannel('tospik/saf_picker');
  final parts=<Map<String,dynamic>>[];
  final changes=<String,Map<String,String>>{};
  final undo=<Map<String,Map<String,String>>>[],redo=<Map<String,Map<String,String>>>[];
  final field=TextEditingController();
  int page=0;
  String? selected,error;
  bool loading=true,saving=false,asking=false;
  String tr(String a,String b,String c)=>_v670(a,b,c);
  Map<String,Map<String,String>> copy()=>{for(final e in changes.entries)e.key:Map<String,String>.from(e.value)};
  void remember(){undo.add(copy());if(undo.length>60)undo.removeAt(0);redo.clear();}
  Map<String,dynamic> get part=>parts[page];
  String get path=>part['part'] as String;
  Map<String,String> get values=>{for(final e in (part['items'] as List).cast<Map>()) e['id'] as String:e['text'] as String,...?changes[path]};
  @override void initState(){super.initState();load();}
  Future<void> load()async{
    try{
      final result=await _channel.invokeListMethod<Map>('officePreviewV679',{'sourcePath':widget.item.path});
      if(!mounted)return;
      setState((){parts.addAll((result??[]).map((e)=>Map<String,dynamic>.from(e)));loading=false;if(parts.isEmpty)error=tr('Düzenlenebilir içerik yok','No editable content','Kein bearbeitbarer Inhalt');});
    }catch(e){if(mounted)setState((){loading=false;error=_errorV664(e);});}
  }
  void pick(String id){setState((){selected=id;field.text=values[id]??'';});}
  void apply(){
    if(selected==null)return;
    final id=selected!,value=field.text;
    FocusManager.instance.primaryFocus?.unfocus();
    setState((){if(values[id]!=value){remember();changes.putIfAbsent(path,()=>{})[id]=value;}selected=null;});
  }
  void closeSelection(){FocusManager.instance.primaryFocus?.unfocus();setState(()=>selected=null);}
  Future<void> back()async{
    if(saving||asking)return;
    if(MediaQuery.viewInsetsOf(context).bottom>0){FocusManager.instance.primaryFocus?.unfocus();return;}
    if(selected!=null){closeSelection();return;}
    if(changes.isNotEmpty){
      asking=true;
      final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:Text(tr('Değişiklikler silinsin mi?','Discard changes?','Änderungen verwerfen?')),actions:[
        TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const _UiText('İptal')),
        FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(tr('Vazgeç','Discard','Verwerfen')))]));
      asking=false;if(ok!=true)return;
    }
    if(mounted)Navigator.pop(context);
  }
  Future<void> save()async{
    if(saving||changes.isEmpty)return;
    setState(()=>saving=true);
    try{
      final output=await _channel.invokeMethod<String>('officeSaveV679',{'sourcePath':widget.item.path,'changes':changes});
      if(!mounted)return;
      if(output==null||output.isEmpty)throw StateError('Empty output');
      Navigator.pop(context,output);
    }catch(e){if(mounted){setState(()=>saving=false);ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(_errorV664(e))));}}
  }
  @override void dispose(){field.dispose();super.dispose();}
  (int,int)? coordinate(String value){
    final m=RegExp(r'^([A-Z]+)([0-9]+)$').firstMatch(value);if(m==null)return null;
    var c=0;for(final ch in m[1]!.codeUnits)c=c*26+ch-64;return (int.parse(m[2]!),c);
  }
  String column(int c){var result='';while(c>0){c--;result=String.fromCharCode(65+c%26)+result;c~/=26;}return result;}
  Widget worksheet(){
    final cells=values,coords=cells.keys.map(coordinate).whereType<(int,int)>().toList();
    if(coords.isEmpty)return Center(child:Text(tr('Düzenlenebilir hücre yok','No editable cells','Keine bearbeitbaren Zellen')));
    final rows=coords.map((p)=>p.$1).reduce(math.max),cols=coords.map((p)=>p.$2).reduce(math.max);
    if(rows>3000||cols>200)return Center(child:Text(tr('Bu tablo için harici düzenleyiciyi kullan','Use an external editor for this sheet','Externen Editor für dieses Blatt verwenden')));
    final widths=(part['widths'] as Map? ?? const {}),heights=(part['heights'] as Map? ?? const {});
    double width(int c)=>(((widths['$c'] as num? ?? 12)*7)+5).clamp(28,250).toDouble();
    final mergeMap=<String,(int,int)>{},covered=<String>{};
    for(final ref in (part['merges'] as List).whereType<String>()){
      final ends=ref.split(':');if(ends.length!=2)continue;
      final a=coordinate(ends[0]),b=coordinate(ends[1]);if(a==null||b==null||b.$1>rows||b.$2>cols)continue;
      for(var r=a.$1;r<=b.$1;r++)for(var c=a.$2;c<=b.$2;c++)if(r!=a.$1||c!=a.$2)covered.add('${column(c)}$r');
      mergeMap[ends[0]]=(b.$1,b.$2);
    }
    final theme=Theme.of(context).colorScheme;
    Widget tile(String text,double w,double h,{VoidCallback? onTap,bool active=false,bool header=false})=>InkWell(onTap:onTap,child:Container(width:w,height:h,padding:const EdgeInsets.symmetric(horizontal:4),alignment:Alignment.centerLeft,decoration:BoxDecoration(
      color:active?theme.primaryContainer:header?theme.surfaceContainerHighest:theme.surface,
      border:Border.all(color:active?theme.primary:theme.outlineVariant,width:active?1.5:.5)),child:Text(text,overflow:TextOverflow.ellipsis,maxLines:1,style:TextStyle(fontSize:11,color:theme.onSurface,fontWeight:header?FontWeight.w700:FontWeight.normal))));
    final total=36+List.generate(cols,(i)=>width(i+1)).fold<double>(0,(a,b)=>a+b);
    return LayoutBuilder(builder:(ctx,box)=>SingleChildScrollView(scrollDirection:Axis.horizontal,child:SizedBox(width:total,height:box.maxHeight,child:Column(children:[
      Row(children:[tile('',36,28,header:true),for(var c=1;c<=cols;c++)tile(column(c),width(c),28,header:true)]),
      Expanded(child:ListView.builder(itemCount:rows,itemBuilder:(_,index){
        final r=index+1,h=((heights['$r'] as num? ?? 17)*1.333).clamp(25,72).toDouble();
        final row=<Widget>[tile('$r',36,h,header:true)];
        for(var c=1;c<=cols;c++){
          final id='${column(c)}$r';
          final end=mergeMap[id]?.$2??c;
          var w=0.0;for(var j=c;j<=end;j++)w+=width(j);
          row.add(tile(covered.contains(id)?'':cells[id]??'',w,h,active:selected==id,onTap:!covered.contains(id)&&cells.containsKey(id)?()=>pick(id):null));
          c=end;
        }
        return Row(children:row);
      })),
    ]))));
  }
  Widget document()=>ListView.builder(padding:const EdgeInsets.all(14),itemCount:values.length,itemBuilder:(_,i){
    final e=values.entries.elementAt(i);
    return ListTile(dense:true,selected:selected==e.key,leading:Text('${i+1}'),title:Text(e.value),onTap:()=>pick(e.key));
  });
  @override Widget build(BuildContext context){
    final theme=Theme.of(context).colorScheme;
    return PopScope(canPop:false,onPopInvokedWithResult:(didPop,_) {if(!didPop)back();},child:Scaffold(
      appBar:AppBar(leading:IconButton(onPressed:back,icon:const Icon(Icons.arrow_back)),title:Text(widget.item.name,maxLines:1,overflow:TextOverflow.ellipsis),
        actions:[IconButton(tooltip:tr('Harici uygulamada aç','Open externally','Extern öffnen'),onPressed:saving?null:widget.onExternal,icon:const Icon(Icons.open_in_new))]),
      body:SafeArea(child:loading?const Center(child:CircularProgressIndicator()):error!=null?Center(child:Padding(padding:const EdgeInsets.all(20),child:Column(mainAxisSize:MainAxisSize.min,children:[Text(error!),FilledButton(onPressed:widget.onExternal,child:Text(tr('Harici uygulamada aç','Open externally','Extern öffnen')))]))):Column(children:[
        Padding(padding:const EdgeInsets.symmetric(horizontal:12,vertical:5),child:Text(tr('Metin düzenleme önizlemesi · Dosyanın biçimi korunur','Text editing preview · File formatting retained','Textvorschau · Dateiformat bleibt erhalten'),style:Theme.of(context).textTheme.bodySmall)),
        if(parts.length>1)SizedBox(height:42,child:ListView(scrollDirection:Axis.horizontal,children:[for(var i=0;i<parts.length;i++)Padding(padding:const EdgeInsets.symmetric(horizontal:3),child:ChoiceChip(label:Text('${tr('Sayfa','Sheet','Blatt')} ${i+1}'),selected:i==page,onSelected:saving?null:(_){closeSelection();setState(()=>page=i);}))])),
        Expanded(child:part['sheet']==true?worksheet():document()),
        if(selected!=null)Padding(padding:const EdgeInsets.all(8),child:Row(children:[Expanded(child:TextField(controller:field,minLines:1,maxLines:3,maxLength:8000,decoration:InputDecoration(labelText:selected,counterText:''))),IconButton(tooltip:_ui('İptal'),onPressed:closeSelection,icon:const Icon(Icons.close)),IconButton(tooltip:_ui('Tamam'),onPressed:apply,icon:Icon(Icons.check_circle,color:theme.primary))])),
        if(selected==null)Row(mainAxisAlignment:MainAxisAlignment.center,children:[
          IconButton(tooltip:_ui('Geri al'),onPressed:undo.isEmpty||saving?null:()=>setState((){redo.add(copy());changes..clear()..addAll(undo.removeLast());}),icon:const Icon(Icons.undo)),
          IconButton(tooltip:tr('Yinele','Redo','Wiederholen'),onPressed:redo.isEmpty||saving?null:()=>setState((){undo.add(copy());changes..clear()..addAll(redo.removeLast());}),icon:const Icon(Icons.redo)),
          Expanded(child:Padding(padding:const EdgeInsets.all(8),child:FilledButton.icon(onPressed:saving||changes.isEmpty?null:save,icon:const Icon(Icons.save_outlined),label:Text(tr('Kopya kaydet','Save copy','Kopie speichern'))))),
        ]),
      ])),
    ));
  }
}
