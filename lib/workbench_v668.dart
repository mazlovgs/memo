part of 'main.dart';

/// Shared, original Tospik workbench. A panel switch never changes the
/// selected document or the operation arguments.
class _WorkbenchPanelV668 {
  final String label;
  final IconData icon;
  final Widget child;
  const _WorkbenchPanelV668(this.label,this.icon,this.child);
}

class _WorkbenchDeckV668 extends StatefulWidget {
  final List<_WorkbenchPanelV668> panels;
  final bool busy;
  final int initialIndex;
  final bool hideTabs;
  const _WorkbenchDeckV668({super.key,required this.panels,this.busy=false,this.initialIndex=0,this.hideTabs=false});
  @override State<_WorkbenchDeckV668> createState()=>_WorkbenchDeckV668State();
}
class _WorkbenchDeckV668State extends State<_WorkbenchDeckV668> {
  late int _index=widget.initialIndex;
  @override Widget build(BuildContext context){
    if(widget.panels.isEmpty)return const SizedBox.shrink();
    final index=_index.clamp(0,widget.panels.length-1).toInt();
    final colors=Theme.of(context).colorScheme;
    // Include icon, label line, card borders and list padding at the actual text scale.
    final stripHeight=math.max(76.0,56.0+MediaQuery.textScalerOf(context).scale(11)*1.6);
    return Column(children:[
      Expanded(child:Container(margin:const EdgeInsets.fromLTRB(8,2,8,3),padding:const EdgeInsets.fromLTRB(8,3,8,3),
      decoration:BoxDecoration(gradient:LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:[colors.surface,colors.surfaceContainerLow]),border:Border.all(color:colors.outlineVariant),borderRadius:BorderRadius.circular(18),boxShadow:[BoxShadow(color:colors.shadow.withValues(alpha:.07),blurRadius:10,offset:const Offset(0,3))]),child:
        // Only the active control group is mounted. On small screens or with
        // the keyboard open, this local panel can scroll for accessibility;
        // the document, tool strip and primary action remain fixed.
        Align(alignment:Alignment.topCenter,child:SingleChildScrollView(
          key:PageStorageKey('workbench-panel-${widget.panels[index].label}'),
          primary:false,padding:const EdgeInsets.symmetric(vertical:4),
          child:widget.panels[index].child)))),
      if(widget.panels.length>1&&!widget.hideTabs)Material(color:colors.surface,child:SizedBox(height:stripHeight,child:
        ListView.separated(scrollDirection:Axis.horizontal,padding:const EdgeInsets.symmetric(horizontal:10,vertical:4),
          itemCount:widget.panels.length,separatorBuilder:(_,__)=>const SizedBox(width:5),itemBuilder:(_,i){
            final p=widget.panels[i];final selected=i==index;
            return Semantics(selected:selected,button:true,child:InkWell(
              key:ValueKey('workbench-${p.label}'),borderRadius:BorderRadius.circular(12),
              onTap:widget.busy?null:(){FocusManager.instance.primaryFocus?.unfocus();setState(()=>_index=i);},
              child:AnimatedContainer(duration:const Duration(milliseconds:120),constraints:const BoxConstraints(minWidth:80),
                padding:const EdgeInsets.symmetric(horizontal:12,vertical:5),
                decoration:BoxDecoration(gradient:LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:selected?[colors.primaryContainer,colors.primary.withValues(alpha:.28)]:[colors.surface,colors.surfaceContainerHighest]),border:Border.all(color:selected?colors.primary:colors.outlineVariant),borderRadius:BorderRadius.circular(14)),
                child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[
                  Container(width:36,height:31,decoration:BoxDecoration(gradient:LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:selected?[colors.primary,colors.primary.withValues(alpha:.70)]:[colors.surface,colors.primaryContainer]),border:Border.all(color:colors.primary.withValues(alpha:.16)),borderRadius:BorderRadius.circular(10),boxShadow:[BoxShadow(color:colors.shadow.withValues(alpha:.20),blurRadius:4,offset:const Offset(0,2))]),child:Icon(p.icon,size:21,color:selected?colors.onPrimary:colors.primary,shadows:[Shadow(color:colors.shadow.withValues(alpha:.16),offset:const Offset(0,1),blurRadius:2)])),
                  const SizedBox(height:3),_UiText(p.label,maxLines:1,style:TextStyle(fontSize:11,fontWeight:selected?FontWeight.w700:FontWeight.w500)),
                ]))));
          }))),
    ]);
  }
}

/// One option group at a time; used inside the bounded settings area.
/// [keepMounted] isn't needed: input values live in the parent state/map.
Widget _controlGroupV668(List<Widget> children)=>Column(
  mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:children);

Widget _horizontalV668(List<Widget> children)=>SingleChildScrollView(
  scrollDirection:Axis.horizontal,child:Row(mainAxisSize:MainAxisSize.min,
  children:[for(final child in children)Padding(padding:const EdgeInsets.only(right:8),child:child)]));

class _SizeAnalysisV668 extends StatelessWidget{
  final int before,after;
  final String Function(int?) format;
  const _SizeAnalysisV668({required this.before,required this.after,required this.format});
  @override Widget build(BuildContext context){
    final c=Theme.of(context).colorScheme;
    final maxSize=math.max(1,math.max(before,after));
    final percentage=before>0?(before-after)*100/before:0.0;
    Widget bar(String title,int size,Color color)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Row(children:[Expanded(child:_UiText(title)),Text(format(size),style:const TextStyle(fontWeight:FontWeight.w700))]),
      const SizedBox(height:5),ClipRRect(borderRadius:BorderRadius.circular(8),
        child:LinearProgressIndicator(value:size/maxSize,minHeight:9,color:color,backgroundColor:c.surfaceContainerHighest)),
    ]);
    return Card(color:c.surfaceContainerLow,child:Padding(padding:const EdgeInsets.all(14),child:Column(
      crossAxisAlignment:CrossAxisAlignment.start,mainAxisSize:MainAxisSize.min,children:[
        Row(children:[Icon(Icons.analytics_outlined,color:c.primary),const SizedBox(width:8),
          const Expanded(child:_UiText('Boyut analizi',style:TextStyle(fontWeight:FontWeight.w800,fontSize:17)))]),
        const SizedBox(height:12),bar('Özgün boyut',before,c.outline),const SizedBox(height:10),bar('Çıktı boyutu',after,c.primary),
        const SizedBox(height:10),
        if(before>0)_UiText(percentage>0?'%${percentage.toStringAsFixed(1)} • Tasarruf':percentage<0?'%${(-percentage).toStringAsFixed(1)} • Artış':'Boyut değişmedi',
          style:TextStyle(fontWeight:FontWeight.w700,color:percentage>=0?c.primary:c.error)),
      ])));
  }
}

/// Lightweight horizontal category selector for control groups contained in
/// the workbench's local settings viewport.
class _ControlGroupsV668 extends StatefulWidget {
  final List<_WorkbenchPanelV668> groups;
  final bool busy;
  const _ControlGroupsV668({super.key,required this.groups,this.busy=false});
  @override State<_ControlGroupsV668> createState()=>_ControlGroupsV668State();
}
class _ControlGroupsV668State extends State<_ControlGroupsV668>{
  int _index=0;
  @override Widget build(BuildContext context){
    if(widget.groups.isEmpty)return const SizedBox.shrink();
    final index=_index.clamp(0,widget.groups.length-1).toInt();
    return Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      if(widget.groups.length>1)_horizontalV668([for(var i=0;i<widget.groups.length;i++)
        ChoiceChip(avatar:Icon(widget.groups[i].icon,size:16),label:_UiText(widget.groups[i].label),
          selected:index==i,onSelected:widget.busy?null:(_){FocusManager.instance.primaryFocus?.unfocus();setState(()=>_index=i);})]),
      const SizedBox(height:6),
      KeyedSubtree(key:ValueKey(widget.groups[index].label),child:widget.groups[index].child),
    ]);
  }
}
