import java.util.*;

/** Form-first worksheet layout. Input coordinates are top-left raster pixels;
 * native glyphs or OCR words share the same contract. No OCR correction or
 * document-specific labels. A failed geometry check returns the old route. */
public final class OpenFormLayoutV697 {
    private OpenFormLayoutV697(){}
    static final class Rule { int l,r,y,top,bottom; Rule(int l,int r,int y){this.l=l;this.r=r;this.y=y;top=bottom=y;} }
    static final class Label {
        double l,t,r,b,size, minCenter,maxCenter; final String family; final boolean bold,italic; String text;
        Label(OfficeDocuments.PositionedText p){l=p.x;t=p.y;r=p.x+p.w;b=p.y+p.h;size=p.size;minCenter=maxCenter=p.y+p.h/2;family=p.family;bold=p.bold;italic=p.italic;text=p.text;}
        void add(OfficeDocuments.PositionedText p){if(p.x-r>Math.max(.7,p.h*.13))text+=" ";text+=p.text;l=Math.min(l,p.x);t=Math.min(t,p.y);r=Math.max(r,p.x+p.w);b=Math.max(b,p.y+p.h);size=Math.min(size,p.size);minCenter=Math.min(minCenter,p.y+p.h/2);maxCenter=Math.max(maxCenter,p.y+p.h/2);}
    }
    public static final class Result {
        public final TableGridV674.Grid grid; public final int labels,controls,rules,verticalRules,nativeRules;
        Result(TableGridV674.Grid g,int l,int c,int r,int v,int n){grid=g;labels=l;controls=c;rules=r;verticalRules=v;nativeRules=n;}
    }
    private static int lum(int p){return (((p>>16)&255)*30+((p>>8)&255)*59+(p&255)*11)/100;}
    private static boolean overlaps(double l,double t,double r,double b,double l2,double t2,double r2,double b2){return Math.min(r,r2)>Math.max(l,l2)&&Math.min(b,b2)>Math.max(t,t2);}
    private static List<Rule> rules(int[] p,int w,int h,List<OfficeDocuments.PositionedText> words){
        int off=Math.max(2,Math.min(8,h/200)),min=Math.max(30,w/14);byte[] gray=new byte[p.length];
        for(int i=0;i<p.length;i++)gray[i]=(byte)lum(p[i]);
        List<Rule> out=new ArrayList<>();
        for(int y=off;y<h-off;y++){
            int start=-1,last=-1;for(int x=1;x<w;x++){
                int v=gray[y*w+x]&255,a=gray[(y-off)*w+x]&255,b=gray[(y+off)*w+x]&255;
                boolean hit=v<=240&&Math.min(a,b)-v>=12;
                if(hit){if(start<0)start=x;last=x;}
                if(start>=0&&(!hit&&x-last>2||x==w-1)){
                    if(last-start+1>=min){
                        final int l=start,r=last+1,yy=y;
                        // A rule is not a glyph underline inside a recognized word.
                        boolean text=words.stream().anyMatch(q->overlaps(l,yy-.5,r,yy+.5,q.x,q.y,q.x+q.w,q.y+q.h)&&Math.min(r,q.x+q.w)-Math.max(l,q.x)>(r-l)*.18);
                        if(!text){Rule found=null;for(int k=out.size()-1;k>=0;k--){Rule z=out.get(k);if(y-z.bottom>off+2)break;if(Math.abs(z.l-l)<=off*2&&Math.abs(z.r-r)<=off*2){found=z;break;}}
                            if(found==null)out.add(new Rule(l,r,y));else{found.l=Math.min(found.l,l);found.r=Math.max(found.r,r);found.bottom=y;found.y=(found.top+y)/2;}}
                    }
                    start=last=-1;
                }
            }
            if(out.size()>180)return List.of();
        }
        out.removeIf(r->r.bottom-r.top>off*2);return out;
    }
    private static List<Rule> verticalRules(int[] p,int w,int h,List<OfficeDocuments.PositionedText> words){
        int[] q=new int[p.length];for(int y=0;y<h;y++)for(int x=0;x<w;x++)q[x*h+y]=p[y*w+x];
        List<OfficeDocuments.PositionedText> transposed=new ArrayList<>();for(var a:words)transposed.add(new OfficeDocuments.PositionedText(a.text,a.y,a.x,a.h,a.w,a.size,a.family,a.bold,a.italic));
        return rules(q,h,w,transposed);
    }
    private static boolean visibleRule(int[] p,int w,int h,int l,int r,int fixed,boolean horizontal){
        int length=horizontal?w:h,cross=horizontal?h:w,off=Math.max(2,Math.min(6,cross/200));
        if(l<0||r>length||r-l<Math.max(20,length/18)||fixed<off+2||fixed>=cross-off-2)return false;
        int hits=0,n=0;for(int v=l+2;v<r-2;v+=Math.max(1,(r-l)/100)){
            boolean hit=false;for(int d=-2;d<=2;d++){
                int a=fixed+d;int value=lum(p[horizontal?a*w+v:v*w+a]);
                int before=lum(p[horizontal?(a-off)*w+v:v*w+a-off]),after=lum(p[horizontal?(a+off)*w+v:v*w+a+off]);
                if(value<245&&Math.min(before,after)-value>=8){hit=true;break;}
            }if(hit)hits++;n++;
        }return n>0&&hits>=n*.65;
    }
    private static int mergeNativeRules(int[] p,int w,int h,List<Rule> horizontal,List<Rule> vertical,List<int[]> hints){
        int count=0;for(var a:hints){if(a==null||a.length!=4)continue;boolean hz=a[1]==a[3];if(!hz&&a[0]!=a[2])continue;
            int l=hz?a[0]:a[1],r=hz?a[2]:a[3],fixed=hz?a[1]:a[0];if(!visibleRule(p,w,h,l,r,fixed,hz))continue;
            List<Rule> target=hz?horizontal:vertical;int tol=Math.max(4,(hz?h:w)/200);
            target.removeIf(q->Math.abs(q.y-fixed)<=tol&&Math.min(q.r,r)-Math.max(q.l,l)>=.80*Math.min(q.r-q.l,r-l));
            if(target.size()<180){target.add(new Rule(l,r,fixed));count++;}
        }return count;
    }
    private static boolean safeControl(int[] c,int w,int h,List<OfficeDocuments.PositionedText> words){
        if(c==null||c.length!=4||c[0]<0||c[1]<0||c[2]>w||c[3]>h||c[2]-c[0]<4||c[3]-c[1]<4)return false;
        for(var a:words)if(overlaps(c[0],c[1],c[2],c[3],a.x,a.y,a.x+a.w,a.y+a.h))return false;
        return true;
    }
    private static double inkHeight(int[] p,int w,int h,Label z){
        int l=cap((int)Math.floor(z.l),w),r=cap((int)Math.ceil(z.r),w),t=cap((int)Math.floor(z.t),h),b=cap((int)Math.ceil(z.b),h);
        int best=0,run=0,gap=0;for(int y=t;y<b;y++){int hits=0;for(int x=l;x<r;x++)if(lum(p[y*w+x])<145)hits++;
            if(hits>=Math.max(1,(r-l)/40)){run+=gap+1;gap=0;best=Math.max(best,run);}else if(++gap>1){run=0;gap=0;}}
        return best>=3?best:Math.max(1,z.b-z.t);
    }
    private static List<Label> labels(List<OfficeDocuments.PositionedText> words,List<int[]> controls,List<Rule> rules){
        List<OfficeDocuments.PositionedText> ordered=new ArrayList<>(words);ordered.sort(Comparator.comparingDouble(t->t.y+t.h/2));
        List<List<OfficeDocuments.PositionedText>> lines=new ArrayList<>();
        for(var p:ordered){if(p.text==null||p.text.isBlank())continue;List<OfficeDocuments.PositionedText> best=null;double dist=Double.MAX_VALUE;
            for(int i=lines.size()-1;i>=Math.max(0,lines.size()-6);i--){var q=lines.get(i).get(0);double d=Math.abs(q.y+q.h*.5-p.y-p.h*.5);if(d<=Math.max(2,Math.min(q.h,p.h)*.48)&&d<dist){best=lines.get(i);dist=d;}}
            if(best==null){best=new ArrayList<>();lines.add(best);}best.add(p);
        }
        List<Label> labels=new ArrayList<>();
        for(var line:lines){line.sort(Comparator.comparingDouble(p->p.x));Label g=null;for(var p:line){
            boolean join=g!=null&&p.x-g.r<=Math.max(2,Math.min(g.b-g.t,p.h)*1.0)&&p.x>=g.l&&g.family.equals(p.family)&&g.bold==p.bold&&g.italic==p.italic&&Math.abs(p.size-g.size)<=Math.max(2,g.size*.22);
            if(join){for(var c:controls)if(overlaps(g.r-1,g.t,p.x+1,g.b,c[0],c[1],c[2],c[3])){join=false;break;}}
            if(join)g.add(p);else{g=new Label(p);labels.add(g);}
        }}return labels;
    }
    private static int[] edges(TreeSet<Integer> set){return set.stream().mapToInt(Integer::intValue).toArray();}
    private static int ix(int[] e,int x){return Arrays.binarySearch(e,x);}
    private static int cap(int v,int n){return Math.max(0,Math.min(n,v));}
    static final class Box {
        int l,t,r,b;Label label;boolean control;Box(int l,int t,int r,int b,Label label,boolean control){this.l=l;this.t=t;this.r=r;this.b=b;this.label=label;this.control=control;}
    }
    private static String hex(int p){return String.format(Locale.ROOT,"%06X",p&0xffffff);}
    private static String controlFill(int[] p,int w,int h,int l,int t,int r,int b){
        int[] values=new int[25];int k=0;
        for(int y=1;y<=5;y++)for(int x=1;x<=5;x++)values[k++]=p[Math.min(h-1,t+(b-t)*y/6)*w+Math.min(w-1,l+(r-l)*x/6)]&0xffffff;
        Arrays.sort(values);return hex(values[12]);
    }
    /** Broad background bands are estimated independently of text cells. Small
     * glyph patches or rules are not interpreted as cell background fills. */
    private static final class Bands {
        final TreeMap<Integer,String> colors=new TreeMap<>();
        Bands(int[] p,int w,int h){
            int step=Math.max(2,h/400),need=Math.max(3,h/(step*40));int old=sample(p,w,h,0),candidate=old,streak=0,start=0;colors.put(0,hex(old));
            for(int y=step;y<h;y+=step){int now=sample(p,w,h,y);
                if(Math.abs(lum(now)-lum(old))<9){streak=0;continue;}
                if(streak==0||Math.abs(lum(now)-lum(candidate))>7){candidate=now;streak=1;start=y;}else streak++;
                if(streak>=need){colors.put(start,hex(candidate));old=candidate;streak=0;}
            }
        }
        static int sample(int[] p,int w,int h,int y){int[] colors=new int[31];for(int i=0;i<31;i++)colors[i]=p[Math.min(h-1,y)*w+(i+1)*w/32]&0xffffff;Arrays.sort(colors);int c=colors[24];return lum(c)>=249?0xffffff:lum(c)<145?0xffffff:c;}
        String at(int y){return colors.floorEntry(y).getValue();}
    }
    /** Merge neighboring guide edges, preserving the page edges and bounding
     * cell count. Collision/word-placement checks run after snapping. */
    private static Map<Integer,Integer> snap(TreeSet<Integer> edges,int limit,int tolerance,List<Box> boxes,boolean horizontal){
        Map<Integer,Integer> result=new HashMap<>();List<Integer> run=new ArrayList<>();
        for(int v:edges){boolean conflicts=false;for(var b:boxes)if(v==(horizontal?b.r:b.b)&&run.contains(horizontal?b.l:b.t)){conflicts=true;break;}if(!run.isEmpty()&&(v-run.get(0)>tolerance||conflicts)){mapRun(result,run,limit);run.clear();}run.add(v);}mapRun(result,run,limit);return result;
    }
    private static void mapRun(Map<Integer,Integer> out,List<Integer> run,int limit){if(run.isEmpty())return;int v=run.contains(0)?0:run.contains(limit)?limit:run.get(run.size()/2);for(int e:run)out.put(e,v);}
    public static Result detect(int[] p,int w,int h,double pw,double ph,List<OfficeDocuments.PositionedText> words){return detect(p,w,h,pw,ph,words,List.of(),List.of(),false);}
    public static Result detect(int[] p,int w,int h,double pw,double ph,List<OfficeDocuments.PositionedText> words,List<int[]> nativeStrokes,List<int[]> nativeControls,boolean nativeText){
        if(w<100||h<100||p.length!=(long)w*h||p.length>8_000_000||pw<=0||ph<=0||words.size()<8||words.size()>8000)return null;
        for(var q:words)if(!Double.isFinite(q.x+q.y+q.w+q.h+q.size)||q.x<0||q.y<0||q.x+q.w>w+2||q.y+q.h>h+2||q.w<=0||q.h<=0)return null;
        var exact=TableGridV674.detect(p,w,h,pw,ph,words);
        if(DocumentLayoutV689.classify(p,w,h,words,exact)!=DocumentLayoutV689.Kind.OPEN_FORM_OR_TABLE)return null;
        var controls=TableGridV674.paleControlsV696(p,w,h,words);var rules=rules(p,w,h,words);
        for(var c:nativeControls)if(controls.size()<80&&safeControl(c,w,h,words)){
            controls.removeIf(a->overlaps(a[0],a[1],a[2],a[3],c[0],c[1],c[2],c[3]));controls.add(c.clone());
        }
        // Multiple underlines plus controls are positive evidence of an open form.
        if(controls.size()<2||rules.size()<3&&nativeStrokes.size()<5)return null;
        var vertical=verticalRules(p,w,h,words);int nativeMapped=mergeNativeRules(p,w,h,rules,vertical,nativeStrokes);
        if(rules.size()<5)return null;
        var labels=labels(words,controls,rules);if(labels.size()<5||labels.size()>250)return null;
        Map<Label,Double> fonts=new IdentityHashMap<>();double[] inkSizes=new double[labels.size()];int fi=0;
        for(var a:labels){double ih=inkHeight(p,w,h,a);inkSizes[fi++]=ih;fonts.put(a,nativeText?a.size:Math.min(Math.max(a.size*.65,ih*1.14),Math.max(a.size*1.4,ih)));}
        Arrays.sort(inkSizes);double medianInk=inkSizes[inkSizes.length/2];
        List<Box> boxes=new ArrayList<>();TreeSet<Integer> xs=new TreeSet<>(List.of(0,w)),ys=new TreeSet<>(List.of(0,h));
        for(var c:controls){if(c[2]<=c[0]||c[3]<=c[1])continue;boxes.add(new Box(c[0],c[1],c[2],c[3],null,true));}
        for(var z:labels){
            int l=cap((int)Math.floor(z.l),w),t=cap((int)Math.floor(z.t),h),r=cap((int)Math.ceil(z.r),w),b=cap((int)Math.ceil(z.b),h);
            // OCR word boxes sometimes include a neighboring row's ink. Split
            // slight vertical overlaps at a boundary between actual word centers.
            for(var a:labels)if(a!=z&&a.l<z.r&&a.r>z.l&&a.t<z.b&&a.b>z.t){
                if(a.maxCenter<z.minCenter)t=Math.max(t,(int)Math.ceil((a.maxCenter+z.minCenter)/2));
                else if(a.minCenter>z.maxCenter)b=Math.min(b,(int)Math.ceil((z.maxCenter+a.minCenter)/2));
            }
            // Physical font size is kept; a slightly wider cell prevents artificial wrapping.
            int ideal=cap((int)Math.ceil(Math.max(z.r+Math.max(4,(z.b-z.t)*.65),z.l+z.text.length()*Math.min(fonts.get(z),(b-t)*.94)*.59+8)),w);
            int bottom=cap((int)Math.ceil(b+Math.max(2,(b-t)*.25)),h);
            for(var a:labels)if(a!=z){if(a.l>=z.r&&a.t<bottom&&a.b>t)ideal=Math.min(ideal,(int)Math.floor(a.l));if(a.l<ideal&&a.r>l&&a.minCenter>z.maxCenter)bottom=Math.min(bottom,a.t>=b?(int)Math.floor(a.t):(int)Math.ceil((z.maxCenter+a.minCenter)/2));}
            for(var c:controls){if(c[0]>=r&&c[1]<bottom&&c[3]>t)ideal=Math.min(ideal,c[0]);if(c[1]>=b&&c[0]<ideal&&c[2]>l)bottom=Math.min(bottom,c[1]);}
            for(var rule:rules){if(rule.y>=b&&rule.l<ideal&&rule.r>l)bottom=Math.min(bottom,rule.y);if(rule.l>=r&&rule.y>=t&&rule.y<=bottom+(b-t)*.35)ideal=Math.min(ideal,rule.l);}
            // If unpadded glyph boxes overlap, retain the established safe fallback.
            Box box=new Box(l,t,Math.max(r,ideal),Math.max(b,bottom),z,false);
            if(box.r<=l||box.b<=t)return null;
            for(var old:boxes)if(overlaps(box.l,box.t,box.r,box.b,old.l,old.t,old.r,old.b))return null;
            boxes.add(box);
        }
        Bands bands=new Bands(p,w,h);ys.addAll(bands.colors.keySet());
        for(var b:boxes){xs.add(b.l);xs.add(b.r);ys.add(b.t);ys.add(b.b);}
        for(var r:rules){xs.add(r.l);xs.add(r.r);ys.add(r.y);}
        for(var r:vertical){ys.add(r.l);ys.add(r.r);xs.add(r.y);}
        Map<Integer,Integer> sx=snap(xs,w,Math.max(3,(int)Math.round(3.2*w/pw)),boxes,true),sy=snap(ys,h,Math.max(3,(int)Math.round(2.0*h/ph)),boxes,false);
        for(var b:boxes){b.l=sx.get(b.l);b.r=sx.get(b.r);b.t=sy.get(b.t);b.b=sy.get(b.b);if(b.l>=b.r||b.t>=b.b)return null;}
        for(var r:rules){r.l=sx.get(r.l);r.r=sx.get(r.r);r.y=sy.get(r.y);}
        for(var r:vertical){r.l=sy.get(r.l);r.r=sy.get(r.r);r.y=sx.get(r.y);}
        int[] x=edges(new TreeSet<>(sx.values())),y=edges(new TreeSet<>(sy.values()));int nr=y.length-1,nc=x.length-1;
        if(nc>140||nr>180||(long)nc*nr>12000)return null;
        boolean[][] used=new boolean[nr][nc];List<TableGridV674.Cell> cells=new ArrayList<>();int mapped=0;
        for(var b:boxes){int l=ix(x,b.l),r=ix(x,b.r),t=ix(y,b.t),end=ix(y,b.b);var c=new TableGridV674.Cell(t,l,end-t,r-l);c.borders=0;c.fill=b.control?controlFill(p,w,h,b.l,b.t,b.r,b.b):bands.at((b.t+b.b)/2);
            if(b.control){c.borders=15;mapped++;}else{var z=b.label;c.text=z.text;c.family=z.family;c.size=Math.max(3,Math.min(144,Math.min(fonts.get(z),(b.b-b.t)*.94)*ph/h));c.bold=z.bold||!nativeText&&inkHeight(p,w,h,z)>medianInk*1.55&&z.text.length()>=4;c.italic=z.italic;c.wrap=false;}
            for(int j=t;j<end;j++)for(int k=l;k<r;k++){if(used[j][k])return null;used[j][k]=true;}cells.add(c);
        }
        int mappedRules=0;
        for(var r:rules){int j=ix(y,r.y)-1,l=ix(x,r.l),end=ix(x,r.r);if(j<0||l<0||end<=l)continue;
            boolean clear=true;for(int k=l;k<end;k++)if(used[j][k]){clear=false;break;}if(!clear)continue;
            var c=new TableGridV674.Cell(j,l,1,end-l);c.borders=8;c.fill=bands.at((y[j]+y[j+1])/2);cells.add(c);for(int k=l;k<end;k++)used[j][k]=true;mappedRules++;
        }
        if(mappedRules<5)return null;
        boolean[][] verticalBorders=new boolean[nr][nc];int mappedVertical=0;
        for(var r:vertical){int col=ix(x,r.y)-1,t=ix(y,r.l),end=ix(y,r.r),mappedCells=0;if(col<0||t<0||end<=t)continue;
            for(int j=t;j<end;j++)if(!used[j][col]){verticalBorders[j][col]=true;mappedCells++;}
            if(mappedCells>0)mappedVertical++;
        }
        for(int j=0;j<nr;j++)for(int k=0;k<nc;k++)if(!used[j][k]){
            var c=new TableGridV674.Cell(j,k,1,1);c.borders=verticalBorders[j][k]?2:0;c.fill=bands.at((y[j]+y[j+1])/2);cells.add(c);
        }
        var g=new TableGridV674.Grid(x,y,pw/w,ph/h,cells,true,true);
        if(!DocumentEngineV685.preserves(g,words)||EngineManagerV688.placement(g,words)<.94)return null;
        return new Result(g,labels.size(),mapped,mappedRules,mappedVertical,nativeMapped);
    }
}
