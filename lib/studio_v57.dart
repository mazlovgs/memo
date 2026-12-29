part of 'main.dart';

String compactFileNameV57(String name,{int limit=18}){
  if(name.runes.length<=limit||limit<10)return name;
  final dot=name.lastIndexOf('.');
  final ext=dot>0&&name.length-dot<=8?name.substring(dot):'';
  final stem=(ext.isEmpty?name:name.substring(0,dot)).runes.toList();
  final space=limit-ext.runes.length-1,tail=math.min(4,space~/2);
  return String.fromCharCodes(stem.take(space-tail))+'…'+String.fromCharCodes(stem.skip(stem.length-tail))+ext;
}
const _templateNamesV57=<String,List<String>>{
 'blank':['Boş','Blank','Leer'],'ruled':['Çizgili','Ruled','Liniert'],'grid':['Kareli','Grid','Kariert'],
 'dots':['Noktalı','Dotted','Punkte'],'notebook':['Defter','Notebook','Notizbuch'],'meeting':['Toplantı','Meeting','Besprechung'],
 'checklist':['Kontrol listesi','Checklist','Checkliste'],'music':['Nota defteri','Music staff','Notenblatt'],
 'labels':['Etiketler','Labels','Etiketten'],'invoice':['Fatura','Invoice','Rechnung'],
 'cv':['Özgeçmiş','Resume','Lebenslauf'],'weekly':['Haftalık plan','Weekly planner','Wochenplan'],
 'daily':['Günlük plan', 'Daily planner', 'Tagesplan'],
 'budget':['Bütçe', 'Budget', 'Budget'],
 'expenses':['Masraf listesi', 'Expense log', 'Ausgabenliste'],
 'shopping':['Alışveriş listesi', 'Shopping list', 'Einkaufsliste'],
 'attendance':['Katılım çizelgesi', 'Attendance', 'Anwesenheitsliste'],
 'schedule':['Ders programı', 'Class schedule', 'Stundenplan'],
 'project':['Proje planı', 'Project plan', 'Projektplan'],
 'contact':['İletişim listesi', 'Contact list', 'Kontaktliste'],
 'inventory':['Envanter', 'Inventory', 'Inventarliste'],
 'order':['Sipariş formu', 'Order form', 'Bestellformular'],
 'minutes':['Görüşme kaydı', 'Meeting record', 'Gesprächsprotokoll'],
 'letter':['Mektup', 'Letter', 'Brief'],
 'certificate':['Sertifika','Certificate','Zertifikat'],
 'contract':['Sözleşme','Agreement','Vereinbarung'],
 'petition':['Dilekçe','Application','Antrag'],
 'calendar':['Aylık takvim','Monthly calendar','Monatskalender'],

};
String _studioLangV57(BuildContext ctx,List<String> t)=>t[switch(Localizations.localeOf(ctx).languageCode){'de'=>2,'en'=>1,_=>0}];
/// Normalized drawing instructions shared by preview and PDF export.
List<Map<String,dynamic>> templateCommandsV57(String kind,int accent,String lang,{int variant=0}){
  final result=<Map<String,dynamic>>[];
  final ix=lang=='en'?1:lang=='de'?2:0;
  String tr(List<String> labels)=>labels[ix];
  const muted=0x9aaca7,ink=0x203e39;
  void line(double x,double y,double x2,double y2,[int color=muted])=>result.add({'type':'line','x':x,'y':y,'x2':x2,'y2':y2,'color':color});
  void rect(double x,double y,double w,double h,int color,{bool fill=false})=>result.add({'type':'rect','x':x,'y':y,'w':w,'h':h,'color':color,'fill':fill});
  void label(double x,double y,String text,{double size=.025,int color=ink})=>result.add({'type':'text','x':x,'y':y,'text':text,'size':size,'color':color});
  void header(String text){rect(.06,.06,.88,.075,accent,fill:true);label(.085,.108,text,size:.035,color:0xffffff);}
  void rows(double start,double end,[double step=.05]){for(double y=start;y<=end+.0001;y+=step){line(.08,y,.92,y);}}
  switch(kind){
    case 'daily':
      header(tr(['GÜNLÜK PLAN','DAILY PLAN','TAGESPLAN']));
      label(.08,.18,tr(['Tarih','Date','Datum']));line(.08,.22,.92,.22);
      for(int i=0;i<14;i++){final y=.27+i*.046;label(.09,y+.027,'${i+7}:00',size:.018);line(.08,y,.92,y);line(.25,y,.25,y+.046);}line(.08,.914,.92,.914);break;
    case 'budget':
      header(tr(['BÜTÇE','BUDGET','BUDGET']));
      label(.09,.19,tr(['Gelir','Income','Einnahmen']));rows(.23,.36,.065);
      label(.09,.43,tr(['Gider','Expenses','Ausgaben']));rows(.47,.80,.055);
      line(.66,.22,.66,.80);label(.09,.87,tr(['Kalan','Balance','Saldo']));line(.65,.9,.92,.9);break;
    case 'expenses':
    case 'shopping':
    case 'attendance':
    case 'contact':
    case 'inventory':
    case 'order':
      header(tr(_templateNamesV57[kind]!));
      final cols=switch(kind){
        'expenses'=>[tr(['Tarih','Date','Datum']),tr(['Açıklama','Description','Beschreibung']),tr(['Tutar','Amount','Betrag'])],
        'shopping'=>[tr(['Ürün','Item','Artikel']),tr(['Adet','Qty','Menge']),tr(['Alındı','Done','Erledigt'])],
        'attendance'=>[tr(['Ad soyad','Name','Name']),tr(['Tarih','Date','Datum']),tr(['İmza','Signature','Unterschrift'])],
        'contact'=>[tr(['Ad soyad','Name','Name']),tr(['Telefon','Phone','Telefon']),tr(['E-posta','Email','E-Mail'])],
        'inventory'=>[tr(['Ürün','Item','Artikel']),tr(['Kod','Code','Code']),tr(['Adet','Qty','Menge'])],
        _=>[tr(['Ürün','Item','Artikel']),tr(['Adet','Qty','Menge']),tr(['Fiyat','Price','Preis'])],
      };
      rect(.08,.19,.84,.71,muted);rect(.08,.19,.84,.065,accent,fill:true);
      label(.095,.23,cols[0],size:.020,color:0xffffff);label(.48,.23,cols[1],size:.020,color:0xffffff);label(.72,.23,cols[2],size:.020,color:0xffffff);
      for(double y=.255;y<.9;y+=.052){line(.08,y,.92,y);}line(.46,.19,.46,.9);line(.70,.19,.70,.9);break;
    case 'schedule':
      header(tr(['DERS PROGRAMI','CLASS SCHEDULE','STUNDENPLAN']));
      final days=[['Pzt','Mon','Mo'],['Sal','Tue','Di'],['Çar','Wed','Mi'],['Per','Thu','Do'],['Cum','Fri','Fr']];
      for(int i=0;i<5;i++){final x=.08+i*.168;rect(x,.18,.168,.72,muted);label(x+.025,.22,tr(days[i]),size:.021);}
      rows(.25,.88,.09);break;
    case 'project':
      header(tr(['PROJE PLANI','PROJECT PLAN','PROJEKTPLAN']));
      label(.08,.20,tr(['Amaç','Goal','Ziel']));rows(.25,.40,.05);
      label(.08,.47,tr(['Görevler','Tasks','Aufgaben']));rows(.52,.86,.057);line(.64,.51,.64,.86);line(.80,.51,.80,.86);break;
    case 'minutes':
      header(tr(['GÖRÜŞME KAYDI','MEETING RECORD','GESPRÄCHSPROTOKOLL']));
      label(.08,.20,tr(['Katılımcılar','Participants','Teilnehmer']));rows(.25,.35,.05);
      label(.08,.43,tr(['Notlar','Notes','Notizen']));rows(.48,.72,.05);
      label(.08,.79,tr(['Sonraki adımlar','Next steps','Nächste Schritte']));rows(.84,.94,.05);break;
    case 'letter':
      label(.63,.12,tr(['Tarih','Date','Datum']));line(.63,.15,.92,.15);
      label(.08,.18,tr(['Alıcı','Recipient','Empfänger']));rows(.22,.32,.05);
      label(.08,.39,tr(['Konu','Subject','Betreff']));rows(.43,.78,.05);
      label(.60,.88,tr(['İmza','Signature','Unterschrift']));line(.60,.92,.92,.92);break;
    case 'blank':break;
    case 'ruled':rows(.1,.94,.045);break;
    case 'grid':rows(.08,.92,.035);for(double x=.08;x<=.92;x+=.05){line(x,.08,x,.92);}break;
    case 'dots':for(double y=.08;y<.94;y+=.035){for(double x=.08;x<.94;x+=.05){rect(x,y,.0028,.0028,muted,fill:true);}}break;
    case 'notebook':header(tr(['NOTLAR','NOTES','NOTIZEN']));rows(.22,.94,.047);line(.17,.18,.17,.94,accent);break;
    case 'meeting':
      header(tr(['TOPLANTI NOTLARI','MEETING NOTES','BESPRECHUNGSNOTIZEN']));
      label(.08,.19,tr(['Tarih / Katılımcılar','Date / Participants','Datum / Teilnehmer']));line(.08,.23,.92,.23);
      label(.08,.29,tr(['Gündem','Agenda','Agenda']));rows(.34,.55);
      label(.08,.62,tr(['Kararlar ve görevler','Decisions and tasks','Beschlüsse und Aufgaben']));rows(.68,.94);break;
    case 'checklist':header(tr(['KONTROL LİSTESİ','CHECKLIST','CHECKLISTE']));for(double y=.20;y<.94;y+=.065){rect(.08,y,.035,.025,accent);line(.15,y+.027,.92,y+.027);}break;
    case 'music':
      label(.08,.063,tr(['Nota çalışması','Music practice','Notenübung']));
      for(double y=.10;y<.89;y+=.15){for(int i=0;i<5;i++){line(.08,y+i*.013,.92,y+i*.013,ink);}
        line(.08,y,.08,y+.052,ink);line(.92,y,.92,y+.052,ink);
        // A vector treble-clef guide, not a prewritten musical passage.
        final clef=[Offset(.119,y+.055),Offset(.135,y+.042),Offset(.137,y+.021),Offset(.125,y+.005),Offset(.117,y-.012),Offset(.123,y-.022),Offset(.137,y-.016),Offset(.133,y+.045),Offset(.119,y+.037),Offset(.111,y+.025),Offset(.123,y+.020),Offset(.137,y+.031),Offset(.148,y+.045),Offset(.138,y+.064),Offset(.121,y+.066)];
        for(int i=1;i<clef.length;i++){line(clef[i-1].dx,clef[i-1].dy,clef[i].dx,clef[i].dy,ink);}
      }
      // Isolated quarter-note example on the first staff, remaining staves blank.
      final note=Offset(.22,.139);
      final oval=List.generate(25,(i)=>note+Offset(.011*math.cos(i*math.pi/12),.005*math.sin(i*math.pi/12)));
      for(int i=1;i<oval.length;i++){line(oval[i-1].dx,oval[i-1].dy,oval[i].dx,oval[i].dy,ink);}
      for(int i=0;i<5;i++){final y=note.dy-.003+i*.0015;line(note.dx-.008,y,note.dx+.008,y,ink);}
      line(note.dx+.010,note.dy,note.dx+.010,note.dy-.039,ink);break;
    case 'labels':for(int row=0;row<5;row++){for(int col=0;col<2;col++){rect(.07+col*.45,.09+row*.17,.40,.145,accent);}}break;
    case 'invoice':
      header(tr(['FATURA','INVOICE','RECHNUNG']));label(.08,.20,tr(['Gönderen','From','Absender']));label(.55,.20,tr(['Alıcı','Bill to','Empfänger']));
      for(double y=.24;y<=.35;y+=.045){line(.08,y,.45,y);line(.55,y,.92,y);}
      label(.08,.43,tr(['Açıklama','Description','Beschreibung']));label(.70,.43,tr(['Tutar','Amount','Betrag']));
      rect(.08,.455,.84,.34,muted);line(.65,.455,.65,.795);rows(.51,.78,.055);
      label(.64,.86,tr(['Toplam','Total','Gesamt']));line(.64,.90,.92,.90);break;
    case 'cv':
      rect(.0,.0,.32,1,accent,fill:true);rect(.39,.075,.53,.003,accent,fill:true);
      label(.39,.14,tr(['AD SOYAD','FULL NAME','VOR- UND NACHNAME']),size:.045);
      label(.39,.18,tr(['Mesleki unvan','Professional title','Berufsbezeichnung']),color:accent,size:.025);
      label(.045,.15,tr(['İLETİŞİM','CONTACT','KONTAKT']),color:0xffffff);
      label(.045,.19,'email@example.com',color:0xffffff,size:.017);
      label(.045,.23,'+00 000 000',color:0xffffff,size:.019);
      label(.045,.34,tr(['BECERİLER','SKILLS','KENNTNISSE']),color:0xffffff);
      label(.045,.39,tr(['İletişim','Communication','Kommunikation']),color:0xffffff,size:.018);
      label(.045,.43,tr(['Takım çalışması','Teamwork','Teamarbeit']),color:0xffffff,size:.018);
      label(.39,.28,tr(['PROFİL','PROFILE','PROFIL']),color:accent,size:.027);
      label(.39,.33,tr(['Kısa mesleki özet','Professional summary','Berufliches Profil']),size:.019);
      label(.39,.43,tr(['DENEYİM','EXPERIENCE','ERFAHRUNG']),color:accent,size:.027);
      label(.39,.48,tr(['Pozisyon • Şirket','Role • Company','Position • Firma']),size:.023);
      label(.39,.52,'2023 – 2026',size:.018,color:muted);
      label(.39,.56,tr(['Görev ve başarılar','Responsibilities and achievements','Aufgaben und Erfolge']),size:.017);
      label(.39,.68,tr(['EĞİTİM','EDUCATION','AUSBILDUNG']),color:accent,size:.027);
      label(.39,.73,tr(['Okul / Üniversite','School / University','Schule / Universität']),size:.023);
      label(.39,.77,'2019 – 2023',size:.018,color:muted);break;
    case 'certificate':
      rect(.035,.035,.93,.93,accent);rect(.055,.055,.89,.89,0xb89c62);
      label(.18,.22,tr(['BAŞARI SERTİFİKASI','CERTIFICATE OF ACHIEVEMENT','ERFOLGSZERTIFIKAT']),size:.037,color:accent);
      label(.18,.36,tr(['Bu belge','This certifies that','Hiermit wird bestätigt']),size:.026);
      label(.18,.49,tr(['AD SOYAD','FULL NAME','VOR- UND NACHNAME']),size:.055);
      line(.18,.51,.82,.51,accent);label(.18,.60,tr(['Başarıyla tamamlamıştır.','has successfully completed the program.','hat das Programm erfolgreich abgeschlossen.']),size:.024);
      line(.16,.83,.40,.83,accent);line(.60,.83,.84,.83,accent);
      label(.16,.87,tr(['Tarih','Date','Datum']),size:.021);label(.60,.87,tr(['İmza','Signature','Unterschrift']),size:.021);break;
    case 'contract':
      header(tr(['SÖZLEŞME','AGREEMENT','VEREINBARUNG']));
      label(.08,.19,tr(['Taraflar','Parties','Vertragsparteien']));rows(.23,.32);
      label(.08,.39,tr(['Kapsam ve koşullar','Scope and terms','Umfang und Bedingungen']));rows(.44,.72);
      label(.08,.80,tr(['Tarih ve imzalar','Date and signatures','Datum und Unterschriften']));line(.08,.90,.44,.90);line(.56,.90,.92,.90);break;
    case 'petition':
      label(.08,.12,tr(['İLGİLİ MAKAMA','TO WHOM IT MAY CONCERN','AN DIE ZUSTÄNDIGE STELLE']),size:.030,color:accent);
      label(.08,.22,tr(['Konu','Subject','Betreff']));line(.08,.255,.92,.255);
      label(.08,.32,tr(['Sayın yetkili,','Dear Sir or Madam,','Sehr geehrte Damen und Herren,']));rows(.37,.73,.053);
      label(.62,.84,tr(['Ad soyad / imza','Name / signature','Name / Unterschrift']));line(.62,.90,.92,.90);break;
    case 'calendar':
      header(tr(['AYLIK TAKVİM','MONTHLY CALENDAR','MONATSKALENDER']));
      label(.08,.18,tr(['Ay / Yıl','Month / year','Monat / Jahr']));line(.32,.185,.92,.185);
      final days=[['Pzt','Mon','Mo'],['Sal','Tue','Di'],['Çar','Wed','Mi'],['Per','Thu','Do'],['Cum','Fri','Fr'],['Cmt','Sat','Sa'],['Paz','Sun','So']];
      for(int i=0;i<7;i++){final x=.08+i*.12;label(x+.01,.23,tr(days[i]),size:.020);rect(x,.25,.12,.60,muted);}
      for(int i=1;i<6;i++)line(.08,.25+i*.10,.92,.25+i*.10);
      label(.08,.90,tr(['Notlar','Notes','Notizen']));line(.22,.91,.92,.91);break;
    case 'weekly':
      header(tr(['HAFTALIK PLAN','WEEKLY PLAN','WOCHENPLAN']));
      final days=[['Pzt','Mon','Mo'],['Sal','Tue','Di'],['Çar','Wed','Mi'],['Per','Thu','Do'],['Cum','Fri','Fr'],['Cmt','Sat','Sa'],['Paz','Sun','So']];
      for(int i=0;i<7;i++){final y=.17+i*.109;rect(.08,y,.84,.10,muted);rect(.08,y,.16,.10,accent,fill:true);label(.10,y+.06,tr(days[i]),color:0xffffff);}break;
  }
  if(variant>0&&variant<5){
    // Four practical layout variants share the same vector command stream
    // with export, including the allocated notes/filing space.
    final (sx,sy,dx,dy)=switch(variant){
      1=>(.88,1.0,.11,0.0), // binding margin
      2=>(.77,1.0,.02,0.0), // notes column
      3=>(1.0,.82,0.0,.02), // notes at bottom
      _=>(1.0,.84,0.0,.14), // document metadata at top
    };
    for(final cmd in result){
      for(final k in ['x','x2']){if(cmd.containsKey(k))cmd[k]=(cmd[k] as num)*sx+dx;}
      for(final k in ['y','y2']){if(cmd.containsKey(k))cmd[k]=(cmd[k] as num)*sy+dy;}
      if(cmd.containsKey('w'))cmd['w']=(cmd['w'] as num)*sx;
      if(cmd.containsKey('h'))cmd['h']=(cmd['h'] as num)*sy;
      if(cmd.containsKey('size'))cmd['size']=(cmd['size'] as num)*math.min(sx,sy);
    }
    if(variant==1){line(.08,.06,.08,.94,accent);}
    if(variant==2){
      line(.79,.07,.79,.94,accent);label(.81,.09,tr(['Not','Notes','Notiz']),size:.022);
      for(double y=.14;y<.95;y+=.045){line(.81,y,.95,y);}
    }
    if(variant==3){
      line(.06,.84,.94,.84,accent);label(.08,.87,tr(['Notlar','Notes','Notizen']),size:.022);line(.08,.91,.92,.91);line(.08,.95,.92,.95);
    }
    if(variant==4){
      label(.08,.065,tr(['Belge / konu','Document / subject','Dokument / Thema']),size:.023);line(.08,.10,.55,.10,accent);
      label(.68,.065,tr(['Tarih','Date','Datum']),size:.022);line(.68,.10,.92,.10,accent);
    }
  }
  return result;
}
class _TemplatePainterV57 extends CustomPainter{
  final List<Map<String,dynamic>> commands;final int background;final int? selected;final bool showRegions;
  _TemplatePainterV57(this.commands,this.background,{this.selected,this.showRegions=false});
  @override void paint(Canvas canvas,Size size){
    canvas.drawRect(Offset.zero & size,Paint()..color=Color(0xff000000|background));
    for(final cmd in commands){
      double n(String k)=>(cmd[k] as num).toDouble();
      final color=Color(0xff000000|(cmd['color'] as int));
      final p=Paint()..color=color..strokeWidth=math.max(.55,size.width*.0012);
      final x=n('x')*size.width,y=n('y')*size.height;
      if(cmd['type']=='line')canvas.drawLine(Offset(x,y),Offset(n('x2')*size.width,n('y2')*size.height),p);
      if(cmd['type']=='rect'){p.style=cmd['fill']==true?PaintingStyle.fill:PaintingStyle.stroke;canvas.drawRect(Rect.fromLTWH(x,y,n('w')*size.width,n('h')*size.height),p);}
      if(cmd['type']=='text'){
        final tp=TextPainter(text:TextSpan(text:cmd['text'] as String,style:TextStyle(fontSize:n('size')*size.width,color:color,height:1,fontFamily:_canvasFontV669(cmd['font']),fontWeight:cmd['bold']==true?FontWeight.bold:FontWeight.normal,fontStyle:cmd['italic']==true?FontStyle.italic:FontStyle.normal)),textDirection:TextDirection.ltr,maxLines:1)..layout();
        final available=math.max(1.0,size.width-x-size.width*.013);
        final scale=tp.width>available?available/tp.width:1.0;
        canvas.save();canvas.translate(x,y);canvas.scale(scale);tp.paint(canvas,Offset(0,-tp.height));canvas.restore();
        if(showRegions||(selected!=null&&selected!<commands.length&&identical(commands[selected!],cmd)))canvas.drawRect(Rect.fromLTWH(x,y-tp.height*scale,tp.width*scale,tp.height*scale).inflate(2),Paint()..color=Colors.blueAccent..style=PaintingStyle.stroke..strokeWidth=1.5);tp.dispose();
      }
    }
  }
  @override bool shouldRepaint(covariant _TemplatePainterV57 old)=>true;
}
class TemplateStudioV57 extends StatefulWidget{
  const TemplateStudioV57({super.key,required this.onCreate,required this.onClassic,required this.busy,this.initial});
  final Map<String,dynamic>? initial;
  final Future<void> Function(Map<String,dynamic>) onCreate;
  final VoidCallback onClassic;final bool busy;
  @override State<TemplateStudioV57> createState()=>_TemplateStudioV57State();
}
class _TemplateStudioV57State extends State<TemplateStudioV57>{
  String kind='blank',paper='A4';bool landscape=false;
  int count=1,accent=0x12695e,background=0xffffff,variant=0;
  final name=TextEditingController();
  final edits=<String,Map<String,dynamic>>{};
  String editKey(int index)=>'$kind/$variant/$index';
  int? selected;
  final textField=TextEditingController();
  List<Map<String,dynamic>>? restored;
  final extra=<Map<String,dynamic>>[];
  @override void initState(){
    super.initState();
    final initial=widget.initial;
    if(initial!=null){
      paper=initial['paper'] as String? ?? 'A4';landscape=initial['landscape']==true;
      count=(initial['count'] as num? ?? 1).toInt().clamp(1,50).toInt();
      background=(initial['background'] as num? ?? 0xffffff).toInt();
      name.text=initial['name'] as String? ?? '';
      restored=(initial['commands'] as List? ?? []).whereType<Map>().map((e)=>Map<String,dynamic>.from(e)).toList();
    }
  }
  void editText(int index,Map<String,dynamic> command){
    textField.text=command['text'] as String;
    setState(()=>selected=index);
  }
  void changeSelected(String field,dynamic value){
    final i=selected;if(i==null)return;
    setState(()=>edits.putIfAbsent(editKey(i),()=>{})[field]=value);
  }
  void hitText(Offset local,Size size,List<Map<String,dynamic>> commands){
    for(var i=commands.length-1;i>=0;i--){
      final cmd=commands[i];if(cmd['type']!='text')continue;
      final x=(cmd['x'] as num).toDouble()*size.width,y=(cmd['y'] as num).toDouble()*size.height,font=(cmd['size'] as num).toDouble()*size.width;
      final p=TextPainter(text:TextSpan(text:cmd['text'] as String,style:TextStyle(fontSize:font,height:1,fontFamily:_canvasFontV669(cmd['font']),fontWeight:cmd['bold']==true?FontWeight.bold:FontWeight.normal,fontStyle:cmd['italic']==true?FontStyle.italic:FontStyle.normal)),textDirection:TextDirection.ltr,maxLines:1)..layout();
      final available=math.max(1.0,size.width-x-size.width*.013);final scale=p.width>available?available/p.width:1.0;
      final rect=Rect.fromLTWH(x,y-p.height*scale,p.width*scale,p.height*scale).inflate(5);p.dispose();
      if(rect.contains(local)){editText(i,cmd);return;}
    }
  }
  @override void dispose(){name.dispose();textField.dispose();super.dispose();}
  @override Widget build(BuildContext context){
    String tr(List<String> t)=>_studioLangV57(context,t);
    final lang=Localizations.localeOf(context).languageCode;
    final ratio=switch(paper){'A5'=>148/210,'Letter'=>612/792,'Legal'=>612/1008,_=>210/297};
    final aspect=landscape?1/ratio:ratio;
    final keyboard=MediaQuery.viewInsetsOf(context).bottom>0;
    final base=[...(restored??templateCommandsV57(kind,accent,lang,variant:variant)),...extra];
    final commands=[for(var i=0;i<base.length;i++) <String,dynamic>{...base[i],...?edits[editKey(i)]}];
    return Column(children:[
      Padding(padding:const EdgeInsets.symmetric(horizontal:16),child:Row(children:[
        SceneV597(asset:toolVisualV597('PDF Oluştur',operation:true),height:48,width:60),const SizedBox(width:8),
        Expanded(child:Text(tr(['Belge tasarla','Design document','Dokument gestalten']),style:Theme.of(context).textTheme.titleMedium)),
        TextButton(onPressed:widget.busy?null:widget.onClassic,child:Text(widget.initial!=null?_ui('Geri'):tr(['Metin / fotoğraf','Text / photos','Text / Fotos']))),
      ])),
      Expanded(child:ColoredBox(color:Theme.of(context).colorScheme.surfaceContainerHighest,child:Center(child:Padding(padding:const EdgeInsets.all(14),child:AspectRatio(aspectRatio:aspect,child:DecoratedBox(decoration:const BoxDecoration(boxShadow:[BoxShadow(color:Colors.black26,blurRadius:6)]),child:LayoutBuilder(builder:(_,box)=>GestureDetector(onTapUp:widget.busy?null:(d)=>hitText(d.localPosition,box.biggest,commands),onPanUpdate:widget.busy||selected==null||selected!>=commands.length?null:(d){
        final cmd=commands[selected!];
        changeSelected('x',((cmd['x'] as num)+d.delta.dx/box.maxWidth).clamp(.015,.94).toDouble());
        changeSelected('y',((cmd['y'] as num)+d.delta.dy/box.maxHeight).clamp(.04,.97).toDouble());
      },child:CustomPaint(painter:_TemplatePainterV57(commands,background,selected:selected,showRegions:true)))))))))),
      if(selected!=null&&selected!<commands.length) ...[
        Padding(padding:const EdgeInsets.fromLTRB(12,5,12,0),child:Row(children:[
          Expanded(child:TextField(controller:textField,maxLines:1,maxLength:150,decoration:InputDecoration(labelText:_v670('Metin','Text','Text'),counterText:''),onChanged:(v)=>changeSelected('text',v))),
          IconButton(tooltip:_ui('Tamam'),onPressed:(){FocusManager.instance.primaryFocus?.unfocus();setState(()=>selected=null);},icon:const Icon(Icons.check_circle,color:Color(0xff12695e))),
        ])),
        if(!keyboard)SizedBox(height:50,child:_horizontalV668([
          SizedBox(width:145,child:DropdownButton<String>(isExpanded:true,value:_canvasFontV669(commands[selected!]['font']),items:[for(final f in fontFamiliesV669)DropdownMenuItem(value:f,child:Text(f,overflow:TextOverflow.ellipsis,style:TextStyle(fontFamily:f)))],onChanged:(v)=>changeSelected('font',v))),
          IconButton(isSelected:commands[selected!]['bold']==true,onPressed:()=>changeSelected('bold',commands[selected!]['bold']!=true),icon:const Icon(Icons.format_bold)),
          IconButton(isSelected:commands[selected!]['italic']==true,onPressed:()=>changeSelected('italic',commands[selected!]['italic']!=true),icon:const Icon(Icons.format_italic)),
          for(final color in [0x111111,0xffffff,0x12695e,0x1565c0,0xc62828])IconButton(onPressed:()=>changeSelected('color',color),icon:Icon(Icons.circle,color:Color(0xff000000|color))),
        ])),
        if(!keyboard)Slider(min:.012,max:.075,value:(commands[selected!]['size'] as num).toDouble().clamp(.012,.075).toDouble(),onChanged:(v)=>changeSelected('size',v)),
      ] else ...[
      TextButton.icon(onPressed:widget.busy||base.length>=1500?null:(){
        final index=base.length;
        final command=<String,dynamic>{'type':'text','x':.12,'y':.30+(extra.length%12)*.045,'size':.03,'text':_v670('Yeni metin','New text','Neuer Text'),'color':0x111111};
        setState(()=>extra.add(command));editText(index,command);
      },icon:const Icon(Icons.add),label:const _UiText('Metin ekle')),
      SizedBox(height:100,child:ListView.separated(scrollDirection:Axis.horizontal,padding:const EdgeInsets.all(8),itemCount:_templateNamesV57.length,separatorBuilder:(_,__)=>const SizedBox(width:8),itemBuilder:(_,i){
        final entry=_templateNamesV57.entries.elementAt(i);
        return InkWell(onTap:widget.busy?null:()=>setState((){kind=entry.key;restored=null;extra.clear();edits.clear();selected=null;}),child:Container(width:86,padding:const EdgeInsets.all(5),decoration:BoxDecoration(borderRadius:BorderRadius.circular(9),border:Border.all(color:kind==entry.key?Theme.of(context).colorScheme.primary:Theme.of(context).colorScheme.outlineVariant,width:kind==entry.key?2:1)),child:Column(children:[
          Expanded(child:AspectRatio(aspectRatio:.71,child:CustomPaint(painter:_TemplatePainterV57(templateCommandsV57(entry.key,accent,lang),background)))),
          Text(tr(entry.value),maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:11)),
        ])));
      })),
      SizedBox(height:42,child:_horizontalV668([
        for(final v in [(0,['Klasik','Classic','Klassisch']),(1,['Cilt payı','Binding','Bindung']),(2,['Yan notlar','Side notes','Randnotizen']),(3,['Alt notlar','Bottom notes','Fußnotizen']),(4,['Başlık alanı','Header fields','Kopffelder'])])
          ChoiceChip(label:Text(tr(v.$2)),selected:variant==v.$1,onSelected:widget.busy?null:(_)=>setState((){variant=v.$1;restored=null;extra.clear();edits.clear();selected=null;})),
      ])),
      Padding(padding:const EdgeInsets.symmetric(horizontal:12),child:Row(children:[
        Expanded(child:DropdownButton<String>(isExpanded:true,value:paper,items:['A4','A5','Letter','Legal'].map((v)=>DropdownMenuItem(value:v,child:Text(v))).toList(),onChanged:widget.busy?null:(v)=>setState(()=>paper=v!))),
        IconButton(tooltip:tr(['Yön','Orientation','Ausrichtung']),onPressed:widget.busy?null:()=>setState(()=>landscape=!landscape),icon:Icon(landscape?Icons.stay_current_landscape:Icons.stay_current_portrait)),
        IconButton(onPressed:widget.busy||count<=1?null:()=>setState(()=>count--),icon:const Icon(Icons.remove_circle_outline)),
        Text(count.toString()+' '+tr(['sayfa','pages','Seiten'])),
        IconButton(onPressed:widget.busy||count>=50?null:()=>setState(()=>count++),icon:const Icon(Icons.add_circle_outline)),
      ])),
      Padding(padding:const EdgeInsets.symmetric(horizontal:12),child:Row(children:[
        Text(tr(['Zemin','Paper','Papier'])),
        for(final v in [0xffffff,0xfff3dd,0xeaf4f1,0xe9efff]) Padding(padding:const EdgeInsets.all(3),child:InkWell(onTap:widget.busy?null:()=>setState(()=>background=v),child:CircleAvatar(radius:12,backgroundColor:Color(0xff000000|v),child:Icon(background==v?Icons.check:Icons.circle_outlined,size:16,color:Colors.black54)))),
        const Spacer(),
        PopupMenuButton<int>(tooltip:tr(['Şablon rengi','Template color','Vorlagenfarbe']),icon:Icon(Icons.palette,color:Color(0xff000000|accent)),onSelected:(v)=>setState(()=>accent=v),enabled:!widget.busy,itemBuilder:(_)=>[for(final v in [0x12695e,0xc62828,0x1565c0,0x555555,0xa56b29]) PopupMenuItem(value:v,child:Icon(Icons.circle,color:Color(0xff000000|v)))]),
      ])),
      TextButton.icon(onPressed:widget.busy?null:()async{
        final result=await showDialog<String>(context:context,builder:(ctx)=>AlertDialog(title:Text(tr(['Dosya adı','File name','Dateiname'])),content:TextField(controller:name,maxLength:60),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,name.text),child:const _UiText('Tamam'))]));
        if(mounted&&result!=null)setState((){});
      },icon:const Icon(Icons.drive_file_rename_outline),label:Text(name.text.trim().isEmpty?tr(['Dosya adı (isteğe bağlı)','File name (optional)','Dateiname (optional)']):compactFileNameV57(name.text,limit:28))),
      ],
      SafeArea(top:false,child:Padding(padding:const EdgeInsets.all(12),child:SizedBox(width:double.infinity,child:FilledButton.icon(onPressed:widget.busy?null:()=>widget.onCreate({'commands':commands,'paper':paper,'landscape':landscape,'count':count,'background':background,'name':name.text.trim().isEmpty?tr(_templateNamesV57[kind]!):name.text.trim()}),icon:const Icon(Icons.note_add_outlined),label:Text(tr(['Oluştur ve düzenle','Create and edit','Erstellen und bearbeiten'])))))) ,
    ]);
  }
}
