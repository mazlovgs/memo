part of 'main.dart';

// Original, offline vector artwork. Each facet is individually represented.
class _LogoFacetV602 {
  final Path path;
  final double tone;
  const _LogoFacetV602(this.path,this.tone);
}
class _LogoPresetsV602 {
  static const _baseNames=['Şerit','Monogram','Zirve','Kraliyet','Mücevher','Kalkan','Tilki','Baykuş','Aslan','Yörünge','Şimşek','Gezegen','Yaprak','Kahve','Çatal kaşık','Ev','Ufuk','Köprü','Kamera','Diyafram','Nota','Kulaklık','Kitap','Kalem','Terazi','Sağlık','Alev','Damla','Güneş','Yelken','Balık','Kuş','Kelebek','Çiçek'];
  static const _baseColors=[Color(0xff167f72),Color(0xff304459),Color(0xff266b90),Color(0xffbd8b35),Color(0xff167d66),Color(0xffaf8539),Color(0xffd66b32),Color(0xff334f86),Color(0xffb37835),Color(0xff6655c9),Color(0xff16856b),Color(0xff3866ae)];
  static int get motifCount=>_baseNames.length;
  static const styles=['Özgün','Rozet','Kalkan','Elmas','Halka','Altıgen','Kemer','Çift şerit','Köşe'];
  static final names=List<String>.unmodifiable([for(final style in styles)for(final name in _baseNames)style=='Özgün'?name:'$name · $style']);
  static final colors=List<Color>.unmodifiable([for(var style=0;style<styles.length;style++)for(var i=0;i<_baseNames.length;i++)_baseColors[(i+style*3)%_baseColors.length]]);
  static Path _regular(int sides,double radius){
    return poly([for(var k=0;k<sides;k++)...[
      radius*math.cos(-math.pi/2+k*2*math.pi/sides),radius*math.sin(-math.pi/2+k*2*math.pi/sides)]]);
  }
  static Path _surround(int style){
    switch(style){
      case 1:return oval(-83,-83,166,166);
      case 2:return Path()..moveTo(-78,-73)..lineTo(78,-73)..lineTo(69,28)..quadraticBezierTo(50,65,0,85)..quadraticBezierTo(-50,65,-69,28)..close();
      case 3:return _regular(4,86);
      case 4:return Path.combine(PathOperation.difference,oval(-83,-83,166,166),oval(-72,-72,144,144));
      case 5:return _regular(6,87);
      case 6:return Path()..addRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-77,-83,154,166),const Radius.circular(59)));
      case 7:return poly([-82,-55,-64,-80,82,-55,64,-27,82,55,64,80,-82,55,-64,27]);
      default:return Path()..addRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-82,-82,164,164),const Radius.circular(17)));
    }
  }
  static List<_LogoFacetV602> layers(int index){
    final style=index~/_baseNames.length;
    final motif=_baseLayers(index%_baseNames.length);
    if(style==0)return motif;
    final outline=_surround(style);
    final matrix=Float64List.fromList([.70,0,0,0,0,.70,0,0,0,0,1,0,0,0,0,1]);
    final result=<_LogoFacetV602>[_LogoFacetV602(outline,-.50)];
    if(style!=4){
      final inner=outline.transform(Float64List.fromList([.91,0,0,0,0,.91,0,0,0,0,1,0,0,0,0,1]));
      result.add(_LogoFacetV602(inner,.63));
    }
    result.addAll(motif.map((f)=>_LogoFacetV602(f.path.transform(matrix),f.tone)));
    return result;
  }
  static Path poly(List<double> v){final p=Path()..moveTo(v[0],v[1]);for(var i=2;i<v.length;i+=2){p.lineTo(v[i],v[i+1]);}return p..close();}
  static Path oval(double x,double y,double w,double h)=>Path()..addOval(Rect.fromLTWH(x,y,w,h));
  static Path tile()=>Path()..addRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-72,-72,144,144),const Radius.circular(33)));
  static Color shade(Color c,double t)=>Color.lerp(c,t<0?Colors.black:Colors.white,t.abs())!;
  static List<_LogoFacetV602> _baseLayers(int i){
    final a=<_LogoFacetV602>[];
    void p(double t,List<double> v)=>a.add(_LogoFacetV602(poly(v),t));
    void f(double t,Path v)=>a.add(_LogoFacetV602(v,t));
    switch(i){
      case 0:
        p(.05,[-72,8,-24,-65,38,-65,8,-18,-22,-18,-48,24]);
        p(-.32,[-48,24,-22,-18,8,-18,43,35,20,69,-4,30]);
        p(.35,[8,-18,38,-65,72,-12,43,35]);p(.12,[-48,24,-4,30,20,69,-45,69,-72,27]);break;
      case 1:
        p(-.18,[-68,-57,-10,-57,29,-5,2,31,-16,8,-33,-17,-33,58,-68,58]);
        p(.08,[68,57,10,57,-29,5,-2,-31,16,-8,33,17,33,-58,68,-58]);
        p(.42,[-10,-57,2,-31,-29,5,-48,-20]);break;
      case 2:
        p(-.22,[-77,57,-18,-53,18,4,43,-35,77,57]);p(.4,[-18,-53,-6,-29,-18,-20,-28,-29]);
        p(.04,[-77,57,-18,-53,-36,53]);p(.18,[43,-35,77,57,25,57]);p(.7,[43,-35,56,-1,43,-5,34,-1]);break;
      case 3:
        p(-.42,[-72,-41,-26,-10,0,-68,26,-10,72,-41,52,43,-52,43]);
        p(.42,[-72,-41,-26,-10,-39,31,-52,43]);p(.12,[-26,-10,0,-68,0,31,-39,31]);p(.62,[0,-68,26,-10,39,31,0,31]);p(-.05,[26,-10,72,-41,52,43,39,31]);
        p(.45,[-52,49,52,49,47,63,-47,63]);p(.88,[-9,6,0,-6,9,6,0,20]);break;
      case 4:
        p(-.38,[-75,-18,-43,-58,43,-58,75,-18,0,75]);p(.45,[-75,-18,-43,-58,-20,-18]);p(.18,[-43,-58,0,-58,-20,-18]);p(.65,[0,-58,43,-58,20,-18]);p(.1,[43,-58,75,-18,20,-18]);p(-.12,[-75,-18,-20,-18,0,75]);p(.35,[-20,-18,20,-18,0,75]);p(-.30,[20,-18,75,-18,0,75]);break;
      case 5:
        f(-.38,Path()..moveTo(-64,-56)..lineTo(64,-56)..lineTo(60,12)..quadraticBezierTo(50,55,0,72)..quadraticBezierTo(-50,55,-60,12)..close());
        f(.35,Path()..moveTo(-52,-44)..lineTo(52,-44)..lineTo(48,9)..quadraticBezierTo(38,42,0,57)..quadraticBezierTo(-38,42,-48,9)..close());
        p(-.24,[-33,31,-14,-24,0,-5,14,-24,33,31,0,12]);p(.82,[-10,-32,0,-47,10,-32,0,-17]);break;
      case 6:
        p(-.35,[-70,-64,-27,-37,0,-45,27,-37,70,-64,58,8,43,40,0,70,-43,40,-58,8]);
        p(.05,[-70,-64,-27,-37,-43,4,-58,8]);p(.05,[70,-64,27,-37,43,4,58,8]);
        p(.52,[-60,-48,-33,-31,-48,-2]);p(.52,[60,-48,33,-31,48,-2]);
        p(.15,[-27,-37,0,-45,27,-37,43,4,0,36,-43,4]);
        p(.84,[-58,8,-26,13,0,36,26,13,58,8,43,40,0,70,-43,40]);
        p(-.78,[-42,-2,-14,8,-23,18,-36,12]);p(-.78,[42,-2,14,8,23,18,36,12]);p(-.85,[-13,36,13,36,0,52]);break;
      case 7:
        f(-.35,Path()..moveTo(-61,-62)..lineTo(-18,-45)..quadraticBezierTo(0,-55,18,-45)..lineTo(61,-62)..lineTo(66,15)..quadraticBezierTo(52,69,0,72)..quadraticBezierTo(-52,69,-66,15)..close());
        f(.65,oval(-57,-35,55,56));f(.65,oval(2,-35,55,56));f(-.65,oval(-40,-20,26,29));f(-.65,oval(14,-20,26,29));f(.95,oval(-34,-17,9,9));f(.95,oval(20,-17,9,9));
        p(.45,[-16,18,16,18,0,40]);p(.1,[-34,40,0,55,34,40,0,69]);break;
      case 8:
        p(-.38,[-70,-34,-48,-64,-14,-58,0,-74,14,-58,48,-64,70,-34,60,29,32,63,0,76,-32,63,-60,29]);
        p(.33,[-52,-37,-29,-50,0,-28,29,-50,52,-37,42,15,0,46,-42,15]);
        p(.72,[-42,15,-18,8,0,25,18,8,42,15,28,47,0,59,-28,47]);
        p(-.8,[-34,-19,-12,-12,-20,-3,-30,-7]);p(-.8,[34,-19,12,-12,20,-3,30,-7]);p(-.82,[-12,23,12,23,0,36]);p(-.5,[-17,44,0,39,17,44,0,50]);break;
      case 9:
        f(-.45,tile());f(.47,Path()..moveTo(-57,4)..cubicTo(-57,-65,38,-69,55,-14)..cubicTo(32,-40,-20,-44,-27,4)..cubicTo(-31,22,-14,41,9,43)..cubicTo(-28,64,-57,34,-57,4)..close());
        f(.85,Path()..moveTo(57,-4)..cubicTo(57,65,-38,69,-55,14)..cubicTo(-32,40,20,44,27,-4)..cubicTo(31,-22,14,-41,-9,-43)..cubicTo(28,-64,57,-34,57,-4)..close());break;
      case 10:
        f(-.38,tile());p(.82,[-13,-58,39,-58,13,-12,48,-12,-20,61,-4,9,-40,9]);p(.32,[-13,-58,13,-12,-4,9,-40,9]);break;
      case 11:
        f(-.38,tile());f(.28,oval(-38,-48,76,96));f(.75,Path()..moveTo(-62,18)..cubicTo(-41,-20,59,-49,66,-23)..cubicTo(72,3,-24,48,-56,39)..cubicTo(-24,37,48,1,48,-11)..cubicTo(33,-19,-37,12,-62,18)..close());f(.9,oval(34,-51,12,12));break;
      case 12: // leaf
        f(.28,Path()..moveTo(-67,66)..quadraticBezierTo(-85,-58,66,-67)..quadraticBezierTo(75,63,-67,66)..close());
        f(-.36,Path()..moveTo(-67,66)..quadraticBezierTo(-22,-7,66,-67)..quadraticBezierTo(20,5,-67,66)..close());
        p(.72,[-56,60,54,-58,60,-52,-45,66]);break;
      case 13: // coffee
        f(-.32,oval(24,-28,53,56));f(.85,oval(36,-16,28,32));
        f(.3,Path()..moveTo(-66,-36)..lineTo(42,-36)..lineTo(30,34)..quadraticBezierTo(-10,65,-54,34)..close());
        f(-.38,oval(-76,44,138,20));f(.6,Path()..moveTo(-33,-45)..cubicTo(-70,-75,10,-55,-28,-83)..cubicTo(32,-55,-26,-68,-14,-45)..close());break;
      case 14:
        p(-.25,[-60,-68,-50,-68,-50,-15,-40,-15,-40,-68,-30,-68,-30,-15,-20,-15,-20,-68,-10,-68,-10,-4,-27,10,-27,70,-43,70,-43,10,-60,-4]);
        f(.34,oval(15,-71,54,78));p(-.35,[34,-4,52,-4,52,70,34,70]);break;
      case 15:
        p(-.24,[-77,-8,0,-72,77,-8,62,7,0,-47,-62,7]);p(.35,[-55,0,0,-43,55,0,55,63,-55,63]);p(-.45,[-14,20,14,20,14,63,-14,63]);p(.8,[25,10,44,10,44,31,25,31]);break;
      case 16:
        p(-.38,[-75,68,-75,-12,-36,-12,-36,68]);p(.28,[-29,68,-29,-65,11,-65,11,68]);p(.62,[18,68,18,-38,55,-38,55,68]);p(.1,[58,68,58,8,75,8,75,68]);break;
      case 17:
        p(.5,[-75,25,-75,8,75,8,75,25]);p(-.45,[-57,-62,-41,-62,-41,68,-57,68]);p(-.45,[41,-62,57,-62,57,68,41,68]);
        f(.35,Path()..moveTo(-74,8)..quadraticBezierTo(-49,-65,0,6)..quadraticBezierTo(49,-65,74,8)..lineTo(61,5)..quadraticBezierTo(48,-45,0,20)..quadraticBezierTo(-48,-45,-61,5)..close());break;
      case 18:
        f(-.28,Path()..addRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-72,-44,144,103),const Radius.circular(15))));
        p(.45,[-38,-44,-25,-65,25,-65,38,-44]);f(.65,oval(-37,-31,75,75));f(-.55,oval(-26,-20,53,53));f(.85,oval(42,-31,15,12));break;
      case 19:
        for(var j=0;j<6;j++){final angle=j*math.pi/3;final path=poly([0,-73,63,-36,35,20,-11,6]);f(j.isEven ? .45 : -.25,path.transform(Float64List.fromList([math.cos(angle),math.sin(angle),0,0,-math.sin(angle),math.cos(angle),0,0,0,0,1,0,0,0,0,1]))));}break;
      case 20:
        p(.24,[-18,-65,63,-52,63,38,47,38,47,-22,-2,-32,-2,58,-18,58]);f(-.32,oval(-61,35,60,37));f(.55,oval(4,17,60,37));break;
      case 21:
        f(-.32,Path.combine(PathOperation.difference,oval(-72,-73,144,144),oval(-52,-53,104,104)));
        f(.48,Path()..addRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-74,-2,30,62),const Radius.circular(13))));
        f(.48,Path()..addRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(44,-2,30,62),const Radius.circular(13))));p(.3,[44,47,58,47,58,73,4,73,4,58,44,58]);break;
      case 22:
        f(.36,Path()..moveTo(-75,-51)..quadraticBezierTo(-30,-67,0,-36)..lineTo(0,66)..quadraticBezierTo(-30,36,-75,49)..close());
        f(-.25,Path()..moveTo(75,-51)..quadraticBezierTo(30,-67,0,-36)..lineTo(0,66)..quadraticBezierTo(30,36,75,49)..close());
        for(var j=0.0;j<3;j++){p(.73,[-62,-28+j*20,-15,-22+j*20,-15,-15+j*20,-62,-21+j*20]);p(.64,[15,-22+j*20,62,-28+j*20,62,-21+j*20,15,-15+j*20]);}break;
      case 23:
        p(-.32,[-55,20,28,-63,63,-28,-20,55]);p(.55,[-42,30,41,-53,49,-45,-34,38]);p(.24,[-55,20,-20,55,-72,72]);p(-.7,[-66,56,-56,66,-72,72]);break;
      case 24:
        p(-.25,[-8,-67,8,-67,8,50,45,50,45,65,-45,65,-45,50,-8,50]);p(.4,[-67,-41,67,-41,67,-28,-67,-28]);
        for(final x in [-42.0,42.0]){p(.2,[x,-28,x-25,17,x+25,17]);f(-.4,Path()..moveTo(x-31,20)..lineTo(x+31,20)..quadraticBezierTo(x,65,x-31,20)..close());}break;
      case 25:
        f(-.35,tile());p(.78,[-17,-56,17,-56,17,-17,56,-17,56,17,17,17,17,56,-17,56,-17,17,-56,17,-56,-17,-17,-17]);break;
      case 26:
        f(.2,Path()..moveTo(4,-76)..cubicTo(5,-40,79,-10,62,40)..cubicTo(42,91,-66,78,-63,20)..cubicTo(-70,-13,-20,-35,4,-76)..close());
        f(.8,Path()..moveTo(0,-9)..cubicTo(38,23,29,60,0,63)..cubicTo(-36,60,-35,28,0,-9)..close());break;
      case 27:
        f(-.14,Path()..moveTo(0,-78)..cubicTo(-40,-20,-67,9,-59,38)..cubicTo(-47,82,47,83,59,38)..cubicTo(67,9,40,-20,0,-78)..close());
        f(.65,Path()..moveTo(-25,-15)..quadraticBezierTo(-53,38,-15,56)..quadraticBezierTo(-28,12,-25,-15)..close());break;
      case 28:
        f(.45,oval(-43,-43,86,86));for(var j=0;j<12;j++){final angle=j*math.pi/6;f(-.25,poly([-6,-77,6,-77,9,-52,-9,-52]).transform(Float64List.fromList([math.cos(angle),math.sin(angle),0,0,-math.sin(angle),math.cos(angle),0,0,0,0,1,0,0,0,0,1]))));}break;
      case 29:
        p(.44,[-7,-77,-7,35,-66,35]);p(-.2,[5,-53,67,35,5,35]);p(-.45,[-77,45,77,45,44,68,-44,68]);break;
      case 30:
        f(.28,Path()..moveTo(-72,0)..quadraticBezierTo(-13,-70,43,-5)..lineTo(73,-38)..lineTo(73,38)..lineTo(43,5)..quadraticBezierTo(-13,70,-72,0)..close());f(-.74,oval(-44,-10,15,15));f(.6,Path()..moveTo(2,-37)..lineTo(14,-66)..lineTo(40,-5)..close());break;
      case 31:
        p(.4,[-77,-44,-4,-12,30,-61,27,6,75,-18,51,30,10,66,-34,42]);p(-.34,[-77,-44,-34,42,10,66,-4,-12]);p(.75,[30,-61,52,-49,48,-31,27,6]);break;
      case 32:
        for(final x in [-1.0,1.0]){f(x<0 ? .46 : -.2,Path()..moveTo(0,8)..cubicTo(x*85,-98,x*103,-6,x*30,14)..cubicTo(x*80,65,x*43,88,0,8)..close());}f(-.46,oval(-7,-33,14,89));break;
      case 33:
        for(var j=0;j<8;j++){final angle=j*math.pi/4;f(j.isEven ? .44 : -.12,oval(-22,-77,44,71).transform(Float64List.fromList([math.cos(angle),math.sin(angle),0,0,-math.sin(angle),math.cos(angle),0,0,0,0,1,0,0,0,0,1]))));}f(.78,oval(-23,-23,46,46));break;
      default: f(.2,tile());break;
    }
    return a;
  }
}


class _LogoBackgroundV603 {
  static const names=['Gece mavisi','Zümrüt','Şampanya','Gün batımı','Arktik','Grafit','Lavanta','Okyanus','Bakır','Krem','Orman','Gül','İnci','Safir','Obsidyen','Kehribar','Zeytin','Mercan','Buz','Platin'];
  static const palettes=[
    [Color(0xff081425),Color(0xff334f76)],
    [Color(0xff05372d),Color(0xff198e73)],
    [Color(0xffeee0c2),Color(0xffc7a674)],
    [Color(0xff58284c),Color(0xffef915e)],
    [Color(0xffeff8ff),Color(0xffacdce3)],
    [Color(0xff17191f),Color(0xff484c56)],
    [Color(0xffe6dcfc),Color(0xffa999e4)],
    [Color(0xff12345c),Color(0xff2a829b)],
    [Color(0xff45231f),Color(0xffb76b48)],
    [Color(0xfffff9ea),Color(0xffe8dbc4)],
    [Color(0xff193728),Color(0xff64855d)],
    [Color(0xffffe8ed),Color(0xffdba5b6)],
    [Color(0xfff8f6f1),Color(0xffb5c3c4)],
    [Color(0xff0a1947),Color(0xff285ec5)],
    [Color(0xff0a0a0c),Color(0xff303641)],
    [Color(0xff4a2503),Color(0xffdc9e30)],
    [Color(0xff222e0c),Color(0xff9aa351)],
    [Color(0xff972e3c),Color(0xffffb39a)],
    [Color(0xffebfbff),Color(0xff729fbf)],
    [Color(0xffeceff1),Color(0xff818e9b)],
  ];
}
