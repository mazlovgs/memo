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
        return analyze(p,w,h,pw,ph,words,nativeStrokes,nativeControls,nativeText,false);
    }
    /** Preserve the V697 form as the baseline. Try a coarser horizontal guide
     * grid only after the same label/control/rule evidence has been established. */
    public static Result detectCompactV698(int[] p,int w,int h,double pw,double ph,List<OfficeDocuments.PositionedText> words,List<int[]> nativeStrokes,List<int[]> nativeControls,boolean nativeText){
        return analyze(p,w,h,pw,ph,words,nativeStrokes,nativeControls,nativeText,true);
    }
    private static Result analyze(int[] p,int w,int h,double pw,double ph,List<OfficeDocuments.PositionedText> words,List<int[]> nativeStrokes,List<int[]> nativeControls,boolean nativeText,boolean compact){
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
        List<Box> boxes=new ArrayList<>();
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
        Bands bands=new Bands(p,w,h);
        Result baseline=buildV698(p,w,h,pw,ph,words,nativeText,boxes,rules,vertical,bands,fonts,medianInk,labels.size(),nativeMapped);
        if(!compact||baseline==null||baseline.grid.cols()<35)return baseline;
        Result best=baseline;
        // Compact the accepted grid itself. Its actual control/rule boundaries
        // are now authoritative; no second raster pass or shifted OCR boxes.
        for(double tolerance:new double[]{3.5,4.0,5.0,6.0}){
            Result candidate=compactGridV698(baseline,bands,words,tolerance);
            if(candidate!=null&&candidate.grid.cols()<best.grid.cols()&&compatibleV698(baseline,candidate,words))best=candidate;
        }
        return best;
    }
    /** Main spreadsheet for positively identified forms. The detailed form
     * remains a separate editable sheet when this view groups multiple labels
     * into a single cell. Use actual OCR positions, not template-specific words. */
    public static TableGridV674.Grid naturalSheet(TableGridV674.Grid physical,TableGridV674.Grid rows,List<OfficeDocuments.PositionedText> words){
        var baseline=naturalSheetCandidateV7195(physical,rows,words,false);
        var candidate=naturalSheetCandidateV7195(physical,rows,words,true);
        if(candidate==null)return baseline;
        if(baseline==null)return candidate;
        // Never trade local assignment quality or measured form rules for a
        // superficially prettier grid. The same source text must survive.
        if(candidate.rules.size()<baseline.rules.size()||EngineManagerV688.placement(candidate,words)+1e-9<EngineManagerV688.placement(baseline,words))return baseline;
        return candidate;
    }
    private static TableGridV674.Grid naturalSheetCandidateV7195(TableGridV674.Grid physical,TableGridV674.Grid rows,List<OfficeDocuments.PositionedText> words,boolean adaptive){
        if(physical==null||!physical.physicalFormV697||rows==null||rows.rows()<5||rows.rows()>100||!DocumentEngineV685.preserves(rows,words))return null;
        int w=physical.x[physical.cols()],h=physical.y[physical.rows()];
        if(w<100||h<100||rows.y[0]<0||rows.y[rows.rows()]>h)return null;
        // Header regions provide macro-column evidence. Do not hard-code A:C
        // for every form, or create columns for every glyph end / checkbox.
        List<Integer> starts=new ArrayList<>();
        for(var c:rows.cells)if(c.text.length()>2&&rows.y[c.row]<h*.20)starts.add(rows.x[c.col]);
        Collections.sort(starts);List<Integer> anchors=new ArrayList<>();
        for(int x:starts)if(anchors.isEmpty()||x-anchors.get(anchors.size()-1)>w*.13)anchors.add(x);
        if(anchors.size()<2)return null;int nc=Math.min(6,anchors.size());
        int[] xs=new int[nc+1];for(int c=0;c<=nc;c++)xs[c]=(int)Math.round(w*(double)c/nc);
        // Move macro boundaries only within a small neighborhood and only
        // when this reduces splitting of glyphs or nearby same-line words.
        if(adaptive&&words.size()<=12000)for(int c=1;c<nc;c++){
            int nominal=xs[c],radius=Math.max(1,w/20),best=nominal;
            double score=boundaryCostV7195(words,nominal,nominal,radius);
            for(int x=nominal-radius;x<=nominal+radius;x+=Math.max(1,radius/20)){
                if(x<=xs[c-1]+w/(nc*2)||x>=xs[c+1]-w/(nc*2))continue;
                double cost=boundaryCostV7195(words,x,nominal,radius);
                if(cost<score){score=cost;best=x;}
            }
            xs[c]=best;
        }
        // Keep measured rows and all recognized text. Insert explicit gap rows
        // rather than stretching text-containing rows over blank form regions.
        TreeSet<Integer> yset=new TreeSet<>();yset.add(0);yset.add(h);for(int y:rows.y)yset.add(y);
        for(int r=0;r<rows.rows();r++){
            final int rr=r;var ts=words.stream().filter(t->t.y+t.h/2>=rows.y[rr]&&t.y+t.h/2<rows.y[rr+1]).collect(java.util.stream.Collectors.toList());
            if(ts.isEmpty())continue;int top=Math.max(rows.y[r],(int)Math.floor(ts.stream().mapToDouble(t->t.y).min().orElse(rows.y[r]))-3),bottom=Math.min(rows.y[r+1],(int)Math.ceil(ts.stream().mapToDouble(t->t.y+t.h).max().orElse(rows.y[r+1]))+3);
            int span=rows.y[r+1]-rows.y[r];if(top-rows.y[r]>Math.max(28,span*.50))yset.add(top);if(rows.y[r+1]-bottom>Math.max(28,span*.50))yset.add(bottom);
        }
        // Remove unused outer paper margins, and combine adjacent empty
        // bands into one variable-height row (retain the gap itself).
        double first=words.stream().filter(t->!t.text.isBlank()).mapToDouble(t->t.y).min().orElse(0),lastY=words.stream().filter(t->!t.text.isBlank()).mapToDouble(t->t.y+t.h).max().orElse(h);
        // Ignore long outer frame strokes: they are page decoration, not form rows.
        for(var c:physical.cells)if(c.borders==8&&c.text.isEmpty()){
            int yy=physical.y[c.row+c.rows];int span=physical.x[c.col+c.cols]-physical.x[c.col];
            if(span>w*.75&&(yy<first||yy>lastY))continue;
            if(yy>=first-h*.025&&yy<=lastY+h*.025){first=Math.min(first,yy);lastY=Math.max(lastY,yy);}
        }
        int start=Math.max(0,(int)Math.floor(first)-8),stop=Math.min(h,(int)Math.ceil(lastY)+10);yset.removeIf(y->y<start||y>stop);yset.add(start);yset.add(stop);
        int[] preliminary=edges(yset);for(int i=1;i<preliminary.length-1;i++){int left=preliminary[i-1],right=preliminary[i+1];boolean empty=words.stream().noneMatch(t->!t.text.isBlank()&&t.y+t.h/2>=left&&t.y+t.h/2<right);if(empty)yset.remove(preliminary[i]);}
        int[] small=edges(yset);for(int i=0;i<small.length-1;i++){
            int l=small[i],r=small[i+1];boolean empty=words.stream().noneMatch(t->!t.text.isBlank()&&t.y+t.h/2>=l&&t.y+t.h/2<r);
            if(empty&&(r-l)*physical.sy<7){if(i==small.length-2&&i>0)yset.remove(l);else if(i<small.length-2)yset.remove(r);}
        }
        // A punctuation-only OCR band should not become a separate tiny row.
        // Attach it to the nearest neighboring row without losing its text.
        int[] bands=edges(yset);
        for(int i=1;i<bands.length-2;i++){
            final int lo=bands[i],hi=bands[i+1];
            if((hi-lo)*physical.sy>11)continue;
            var tiny=words.stream().filter(t->!t.text.isBlank()&&t.y+t.h/2>=lo&&t.y+t.h/2<hi).collect(java.util.stream.Collectors.toList());
            if(tiny.isEmpty()||tiny.stream().anyMatch(t->t.text.codePoints().anyMatch(Character::isLetterOrDigit)))continue;
            double center=tiny.stream().mapToDouble(t->t.y+t.h/2).average().orElse((lo+hi)/2.0);
            double prev=Double.POSITIVE_INFINITY,next=Double.POSITIVE_INFINITY;
            for(var t:words){double cy=t.y+t.h/2;if(t.text.isBlank()||!t.text.codePoints().anyMatch(Character::isLetterOrDigit))continue;
                if(cy>=bands[i-1]&&cy<lo)prev=Math.min(prev,center-cy);
                if(cy>=hi&&cy<bands[i+2])next=Math.min(next,cy-center);
            }
            if(Math.min(prev,next)*physical.sy>18)continue;
            final int nearLo=prev<=next?bands[i-1]:hi,nearHi=prev<=next?lo:bands[i+2];
            // Do not merge a band into an already occupied macro column.
            boolean collision=tiny.stream().anyMatch(a->words.stream().anyMatch(b->!b.text.isBlank()&&b.y+b.h/2>=nearLo&&b.y+b.h/2<nearHi&&binEdge(xs,(int)a.x)==binEdge(xs,(int)b.x)));
            if(!collision)yset.remove(prev<=next?lo:hi);
        }
        int[] ys=edges(yset);int nr=ys.length-1;if(nr>120)return null;
        List<TableGridV674.Cell> cells=new ArrayList<>();
        List<List<OfficeDocuments.PositionedText>> lines=new ArrayList<>();for(int i=0;i<nr;i++)lines.add(new ArrayList<>());
        for(var t:words){if(t.text.isBlank())continue;int r=binEdge(ys,(int)Math.floor(t.y+t.h/2));if(r<0||r>=nr)return null;lines.get(r).add(t);}
        for(int r=0;r<nr;r++){
            var line=lines.get(r);line.sort(Comparator.comparingDouble(t->t.x));
            List<List<OfficeDocuments.PositionedText>> groups=new ArrayList<>();for(int j=0;j<nc;j++)groups.add(new ArrayList<>());
            for(var t:line){int c=Math.max(0,Math.min(nc-1,binEdge(xs,(int)Math.floor(t.x))));groups.get(c).add(t);}
            // Avoid splitting a word across columns. A long header/footer may
            // span unused neighboring columns, but never covers another value.
            int c=0;while(c<nc){var group=groups.get(c);if(group.isEmpty()){var empty=new TableGridV674.Cell(r,c,1,1);empty.borders=0;empty.fill="FFFFFF";cells.add(empty);c++;continue;}
                int end=c+1;double right=group.stream().mapToDouble(t->t.x+t.w).max().orElse(xs[end]);while(end<nc&&groups.get(end).isEmpty()&&right>xs[end]-3)end++;
                double[] sizes=group.stream().mapToDouble(t->t.size*physical.sy).sorted().toArray();double size=Math.max(6,Math.min(20,sizes[sizes.length/2]*1.18));
                // OCR box heights can be exaggerated on noisy scans; retain
                // measured position but use a legible font within the row.
                size=Math.max(4,Math.min(size,(ys[r+1]-ys[r])*physical.sy*.88));
                StringBuilder value=new StringBuilder();double last=group.get(0).x;
                for(var t:group){double gap=Math.max(0,t.x-last)*physical.sx;int spaces=Math.min(60,(int)Math.round(gap/Math.max(1,size*.32)));if(value.length()>0&&gap>size*.10)spaces=Math.max(1,spaces); if(value.length()==0)spaces=0;value.append(" ".repeat(spaces));value.append(t.text);last=t.x+t.w;}
                var cell=new TableGridV674.Cell(r,c,1,end-c);cell.text=value.toString();cell.family=group.get(0).family;cell.color="000000";cell.fill="FFFFFF";cell.borders=0;cell.size=size;cell.bold=group.stream().allMatch(t->t.bold);cell.italic=group.stream().allMatch(t->t.italic);cell.wrap=false;
                cell.indent=Math.max(0,Math.min(30,(int)Math.round((group.get(0).x-xs[c])*physical.sx/Math.max(1,size*.9))));
                // The detailed form holds individual labels/fields. On the
                // compact sheet keep a single row of real editable text.
                double width=(xs[end]-xs[c])*physical.sx;double approx=0;for(int j=0;j<cell.text.length();j++)approx+=Character.isWhitespace(cell.text.charAt(j))?.28:.49;
                approx+=cell.indent*.9;
                if(approx*cell.size>width-3)cell.size=Math.max(4,Math.min(cell.size,(width-3)/Math.max(1,approx)));
                if(approx*cell.size>width+5)return null;
                cells.add(cell);c=end;
            }
        }
        List<TospikDocumentV688.Shape> rules=new ArrayList<>();
        // Draw measured underline geometry as real Excel drawing rectangles,
        // not underscores added to OCR text and not a page-image overlay.
        for(var c:physical.cells)if(c.borders==8&&c.text.isEmpty()){
            double x=physical.x[c.col]*physical.sx,y=physical.y[c.row+c.rows]*physical.sy,wid=(physical.x[c.col+c.cols]-physical.x[c.col])*physical.sx;
            if(wid>=8&&y>=ys[0]*physical.sy+.6&&y<=ys[nr]*physical.sy&&!(wid>w*physical.sx*.75&&(y<first*physical.sy||y>lastY*physical.sy)))rules.add(new TospikDocumentV688.Shape("rule-"+rules.size(),new TospikDocumentV688.Box(x,y-ys[0]*physical.sy-.55,wid,.55),"444444"));
        }
        if(rules.size()<5||rules.size()>200)return null;
        var result=new TableGridV674.Grid(xs,ys,physical.sx,physical.sy,cells,true,false,true,0,rules);
        return DocumentEngineV685.preserves(result,words)?result:null;
    }
    /** V7.1.9.6: a document row is one real merged Excel cell, not a row
     * of separately squeezed OCR fragments. Keep the prior compact form as
     * a fallback if the recognized content or any measured rule cannot fit.
     * Partial horizontal rules are intentionally printable underscore text.
     * The separate physical form remains available for independent fields. */
    public static TableGridV674.Grid mergedRowsV7196(TableGridV674.Grid base,List<OfficeDocuments.PositionedText> words){
        if(base==null||!base.naturalForm||base.cols()<2||base.cols()>6||base.rows()>120||base.rules.isEmpty()||words.size()>12000||!DocumentEngineV685.preserves(base,words))return null;
        int nr=base.rows(),nc=base.cols(),w=base.x[nc]-base.x[0];
        if(w<=0||!Double.isFinite(base.sx+base.sy)||base.sx<=0||base.sy<=0)return null;
        List<List<OfficeDocuments.PositionedText>> lines=new ArrayList<>();
        List<List<TospikDocumentV688.Shape>> rules=new ArrayList<>();
        for(int i=0;i<nr;i++){lines.add(new ArrayList<>());rules.add(new ArrayList<>());}
        for(var t:words){if(t.text.isBlank())continue;if(!Double.isFinite(t.x+t.y+t.w+t.h)||t.x<base.x[0]||t.x+t.w>base.x[nc]+2||t.h<=0||t.w<=0||t.text.contains("\n")||t.text.contains("\r"))return null;
            int r=binEdge(base.y,(int)Math.floor(t.y+t.h/2));if(r<0||r>=nr)return null;lines.get(r).add(t);}
        for(var a:base.rules){double y=a.box.y+a.box.height;int best=0;double err=Double.POSITIVE_INFINITY;
            for(int r=0;r<nr;r++){double d=Math.abs((base.y[r+1]-base.y[0])*base.sy-y);if(d<err){best=r;err=d;}}
            rules.get(best).add(a);}
        // Arial 11, proportional spacing. A narrow row is expanded, never
        // reduced to a 4-point font. Allow only a modest width expansion.
        double pageWidth=w*base.sx;
        for(double target:new double[]{Math.max(33*nc*5.25+nc*3.75,pageWidth*.88),Math.max(33*nc*5.25+nc*3.75,pageWidth),Math.max(33*nc*5.25+nc*3.75,pageWidth*1.12)}){
            if(!Double.isFinite(target)||target>nc*255*5.25)continue;
            var g=composeMergedV7196(base,lines,rules,words,target);
            if(g!=null)return g;
        }
        return null;
    }
    private static final class RowTokenV7196 {
        final double start,end; final String text; final boolean rule;
        RowTokenV7196(double start,double end,String text,boolean rule){this.start=start;this.end=end;this.text=text;this.rule=rule;}
    }
    // Approximate Arial advances in em units (the actual font is selected
    // by the external spreadsheet renderer). No desktop AWT dependency.
    private static double advanceV7196(String s,boolean bold){
        double n=0;for(int i=0;i<s.length();){int cp=s.codePointAt(i);i+=Character.charCount(cp);
            if(Character.getType(cp)==Character.NON_SPACING_MARK)continue;
            if(Character.isWhitespace(cp))n+=.278;
            else if(cp=='_')n+=.556;
            else if("ilI.,:;!'|`".indexOf(cp)>=0)n+=.25;
            else if("MW@%".indexOf(cp)>=0)n+=.90;
            else if("mw".indexOf(cp)>=0)n+=.78;
            else if(Character.isUpperCase(cp))n+=.67;
            else if(Character.isDigit(cp))n+=.556;
            else if(cp>=0x2e80)n+=1;
            else n+=.52;
        }return n*11*(bold?1.035:1);
    }
    private static TableGridV674.Grid composeMergedV7196(TableGridV674.Grid base,List<List<OfficeDocuments.PositionedText>> lines,List<List<TospikDocumentV688.Shape>> rules,List<OfficeDocuments.PositionedText> words,double target){
        int nr=base.rows(),nc=base.cols(),w=base.x[nc]-base.x[0];double scale=target/w;
        int[] xs=new int[nc+1],ys=new int[nr+1];for(int c=0;c<=nc;c++)xs[c]=(int)Math.round(target*4*c/nc);
        List<TableGridV674.Cell> cells=new ArrayList<>(),textOnly=new ArrayList<>();int rendered=0;
        double[] hs=words.stream().filter(t->!t.text.isBlank()).mapToDouble(t->t.h).sorted().toArray();
        for(int r=0;r<nr;r++){
            var line=new ArrayList<>(lines.get(r));line.sort(Comparator.comparingDouble(t->t.x));
            // Single heading lines can preserve whole-row weight. Mixed rows
            // retain normal weight rather than falsely bolding other labels.
            boolean bold=!line.isEmpty()&&line.stream().allMatch(t->t.bold);
            if(!bold&&!line.isEmpty()){
                String joined=line.stream().map(t->t.text).reduce("",(a,b)->a+" "+b).trim();
                double maxHeight=line.stream().mapToDouble(t->t.h).max().orElse(0);
                boolean upper=joined.codePoints().anyMatch(Character::isLetter)&&joined.equals(joined.toUpperCase(Locale.ROOT));
                // A long section label followed by one substantial rule is
                // a different visual role than the repeated short field labels.
                boolean section=joined.length()>=20&&rules.get(r).size()==1&&line.stream().mapToDouble(t->t.x+t.w).max().orElse(0)<base.x[0]+w*.60;
                bold=upper&&joined.length()<100&&(section||rules.get(r).isEmpty()&&hs.length>0&&maxHeight>hs[hs.length/2]*1.30);
            }
            List<RowTokenV7196> tokens=new ArrayList<>();
            for(var t:line)tokens.add(new RowTokenV7196((t.x-base.x[0])*scale,(t.x+t.w-base.x[0])*scale,t.text,false));
            for(var a:rules.get(r))tokens.add(new RowTokenV7196(a.box.x/base.sx*scale,(a.box.x+a.box.width)/base.sx*scale,"",true));
            tokens.sort(Comparator.comparingDouble((RowTokenV7196 t)->t.start).thenComparing(t->t.rule));
            StringBuilder result=new StringBuilder(),plain=new StringBuilder();double cursor=0;
            double sp=advanceV7196(" ",bold),us=advanceV7196("_",bold);
            for(int j=0;j<tokens.size();j++){
                var t=tokens.get(j);double begin=Math.max(0,t.start);int spaces=Math.max(0,(int)Math.round((begin-cursor)/sp));
                if(!t.rule&&result.length()>0){
                    var prev=j>0?tokens.get(j-1):null;
                    // PDFBox supplies single glyphs: never inject spaces
                    // between consecutive letters of the same native word.
                    boolean continuation=prev!=null&&!prev.rule&&prev.text.codePointCount(0,prev.text.length())==1&&t.text.codePointCount(0,t.text.length())==1&&t.start-prev.end<Math.max(1,sp*.65);
                    spaces=continuation?0:Math.max(1,spaces);
                }
                if(t.rule){
                    if(result.length()>0)spaces=Math.max(1,spaces);
                    double next=target-5;
                    for(int k=j+1;k<tokens.size();k++){if(!tokens.get(k).rule){next=Math.min(next,tokens.get(k).start-sp);break;}}
                    int count=(int)Math.floor((Math.min(t.end,next)-cursor-spaces*sp)/us);
                    if(count<1){if(t.end-begin<us*1.5)count=1;else return null;}
                    result.append(" ".repeat(spaces)).append("_".repeat(count));cursor+=spaces*sp+count*us;rendered++;
                }else{
                    result.append(" ".repeat(spaces)).append(t.text);cursor+=spaces*sp+advanceV7196(t.text,bold);plain.append(' ').append(t.text);
                }
            }
            if(result.length()>32767||cursor>target-1)return null;
            // Readable font floor and variable row heights; preserve large
            // intentional whitespace but avoid excessive empty paper margins.
            double ht=(base.y[r+1]-base.y[r])*base.sy;
            ht=result.length()==0?Math.max(12,Math.min(90,ht*.90)):Math.max(18,Math.min(90,ht*.84));
            ys[r+1]=ys[r]+(int)Math.round(ht*4);
            var cell=new TableGridV674.Cell(r,0,1,nc);cell.text=result.toString();cell.family="Arial";cell.size=11;cell.bold=bold;cell.borders=0;cell.rowGuideV7196=true;cell.wrap=true;cells.add(cell);
            var audit=new TableGridV674.Cell(r,0,1,nc);audit.text=plain.toString();textOnly.add(audit);
        }
        int count=rules.stream().mapToInt(List::size).sum();
        if(rendered!=count||!DocumentEngineV685.preserves(new TableGridV674.Grid(xs,ys,.25,.25,textOnly),words))return null;
        return new TableGridV674.Grid(xs,ys,.25,.25,cells,true,false,true,0,List.of());
    }
    private static double boundaryCostV7195(List<OfficeDocuments.PositionedText> words,int x,int nominal,int radius){
        double cost=Math.abs(x-nominal)/(double)Math.max(1,radius)*2;
        for(var t:words)if(!t.text.isBlank()&&t.x<x&&t.x+t.w>x)cost+=4;
        // Only examine nearby tokens; cap the search to avoid quadratic work.
        var left=new ArrayList<OfficeDocuments.PositionedText>();var right=new ArrayList<OfficeDocuments.PositionedText>();
        for(var t:words){if(t.text.isBlank())continue;if(t.x+t.w<=x&&x-t.x-t.w<=t.h*.8)left.add(t);if(t.x>=x&&t.x-x<=t.h*.8)right.add(t);}
        if(left.size()>200||right.size()>200)return cost+1000;
        for(var a:left)for(var b:right)if(Math.abs(a.y+a.h/2-b.y-b.h/2)<=Math.min(a.h,b.h)*.4&&b.x-a.x-a.w<=Math.min(a.h,b.h)*.75)cost+=3;
        return cost;
    }
    private static int binEdge(int[] edges,int value){int i=Arrays.binarySearch(edges,value);return i>=0?i:-i-2;}
    public static TableGridV674.Grid detailSheet(TableGridV674.Grid g,int page){return new TableGridV674.Grid(g.x,g.y,g.sx,g.sy,g.cells,g.pageLayout,g.physicalFormV697,false,page,List.of());}

    /** Rebuild a detected open form as real Word text and native drawing shapes.
     * The input is the already validated physical grid, not a raster background.
     * White paper is intentional for the editable Word route. */
    public static TospikDocumentV688.Page wordPage(String id,TableGridV674.Grid grid,boolean nativeText){
        if(grid==null||!grid.physicalFormV697||grid.x[0]!=0||grid.y[0]!=0)return null;
        double pw=grid.x[grid.cols()]*grid.sx,ph=grid.y[grid.rows()]*grid.sy;
        List<TospikDocumentV688.Text> texts=new ArrayList<>();List<TospikDocumentV688.Shape> shapes=new ArrayList<>();
        int n=0;double stroke=.55;
        for(var c:grid.cells){
            double x=grid.x[c.col]*grid.sx,y=grid.y[c.row]*grid.sy,w=(grid.x[c.col+c.cols]-grid.x[c.col])*grid.sx,h=(grid.y[c.row+c.rows]-grid.y[c.row])*grid.sy;
            if(w<=0||h<=0)continue;
            if(!c.text.isBlank()){
                double size=Math.max(3,Math.min(c.size,h*.96));
                // The text box writer may extend height into available space. Do not copy raster ink or a guessed pale color.
                texts.add(new TospikDocumentV688.Text(id+"-t"+(++n),c.text,new TospikDocumentV688.Box(x,y,w,h),c.family,size,"000000",c.bold,c.italic,false,c.align,-1,nativeText?TospikDocumentV688.Source.NATIVE_PDF:TospikDocumentV688.Source.OCR,"open-form",n));
            }
            // Preserve explicit control outlines and measured horizontal/vertical rules.
            if(c.borders==15&&c.text.isEmpty()&&!"FFFFFF".equals(c.fill)&&c.fill.matches("[0-9A-Fa-f]{6}"))addShape(shapes,id,x,y,w,h,c.fill);
            if((c.borders&1)!=0)addShape(shapes,id,x,y,Math.min(stroke,w),h,"555555");
            if((c.borders&2)!=0)addShape(shapes,id,x+w-Math.min(stroke,w),y,Math.min(stroke,w),h,"555555");
            if((c.borders&4)!=0)addShape(shapes,id,x,y,w,Math.min(stroke,h),"555555");
            if((c.borders&8)!=0)addShape(shapes,id,x,y+h-Math.min(stroke,h),w,Math.min(stroke,h),"555555");
        }
        if(texts.isEmpty()||shapes.isEmpty()||shapes.size()>2000)return null;
        return new TospikDocumentV688.Page(id,pw,ph,0,texts,List.of(),shapes);
    }
    private static void addShape(List<TospikDocumentV688.Shape> out,String id,double x,double y,double w,double h,String color){
        if(w>0&&h>0)out.add(new TospikDocumentV688.Shape(id+"-s"+(out.size()+1),new TospikDocumentV688.Box(x,y,w,h),color));
    }

    /** Controls are physical objects: keep their established x boundaries
     * exactly. Other guides may snap to a control edge, never the reverse. */
    private static Map<Integer,Integer> snapFixedV698(TreeSet<Integer> edges,int limit,int tolerance,List<Box> boxes,Map<Integer,Integer> fixed){
        Map<Integer,Integer> out=new HashMap<>();List<Integer> run=new ArrayList<>();Integer anchor=null;
        for(int v:edges){Integer target=fixed.get(v);boolean conflicts=false;
            for(var b:boxes)if(v==b.r&&run.contains(b.l)){conflicts=true;break;}
            if(!run.isEmpty()&&(v-run.get(0)>tolerance||conflicts||anchor!=null&&target!=null&&!anchor.equals(target))){mapFixedRunV698(out,run,limit,anchor);run.clear();anchor=null;}
            run.add(v);if(target!=null)anchor=target;
        }mapFixedRunV698(out,run,limit,anchor);return out;
    }
    private static void mapFixedRunV698(Map<Integer,Integer> out,List<Integer> run,int limit,Integer anchor){if(anchor==null||run.contains(0)||run.contains(limit))mapRun(out,run,limit);else for(int v:run)out.put(v,anchor);}
    private static Result compactGridV698(Result base,Bands bands,List<OfficeDocuments.PositionedText> words,double tolerance){
        var old=base.grid;int nr=old.rows();TreeSet<Integer> edges=new TreeSet<>();for(int x:old.x)edges.add(x);
        Map<Integer,Integer> fixed=new HashMap<>();fixed.put(old.x[0],old.x[0]);fixed.put(old.x[old.cols()],old.x[old.cols()]);
        List<Box> boxes=new ArrayList<>();var semantic=semanticV698(old);
        for(var c:semantic){int l=old.x[c.col],r=old.x[c.col+c.cols];boxes.add(new Box(l,old.y[c.row],r,old.y[c.row+c.rows],null,c.borders==15));
            if(c.borders==15){fixed.put(l,l);fixed.put(r,r);}}
        for(var c:old.cells)if(c.borders==2&&c.text.isEmpty()){int x=old.x[c.col+c.cols];fixed.put(x,x);}
        var snap=snapFixedV698(edges,old.x[old.cols()],Math.max(1,(int)Math.round(tolerance/old.sx)),boxes,fixed);
        int last=-1;for(int e:edges){int x=snap.get(e);if(x<last)return null;last=x;}
        int[] xs=edges(new TreeSet<>(snap.values()));int nc=xs.length-1;
        if(nc>=old.cols()||nc<2)return null;
        boolean[][] used=new boolean[nr][nc],vertical=new boolean[nr][nc];List<TableGridV674.Cell> cells=new ArrayList<>();
        for(var c:semantic){int l=ix(xs,snap.get(old.x[c.col])),r=ix(xs,snap.get(old.x[c.col+c.cols]));if(r<=l)return null;
            var v=new TableGridV674.Cell(c.row,l,c.rows,r-l);v.text=c.text;v.fill=c.fill;v.family=c.family;v.color=c.color;v.size=c.size;v.bold=c.bold;v.italic=c.italic;v.wrap=c.wrap;v.borders=c.borders;v.align=c.align;
            for(int y=v.row;y<v.row+v.rows;y++)for(int x=l;x<r;x++){if(used[y][x])return null;used[y][x]=true;}cells.add(v);
        }
        for(var c:old.cells)if(c.borders==2&&c.text.isEmpty()){
            int x=ix(xs,snap.get(old.x[c.col+c.cols]))-1;if(x<0)return null;
            for(int y=c.row;y<c.row+c.rows;y++){if(used[y][x])return null;vertical[y][x]=true;}
        }
        for(int y=0;y<nr;y++)for(int x=0;x<nc;x++)if(!used[y][x]){var c=new TableGridV674.Cell(y,x,1,1);c.borders=vertical[y][x]?2:0;c.fill=bands.at((old.y[y]+old.y[y+1])/2);cells.add(c);}
        var grid=new TableGridV674.Grid(xs,old.y.clone(),old.sx,old.sy,cells,true,true);
        if(!DocumentEngineV685.preserves(grid,words))return null;
        return new Result(grid,base.labels,base.controls,base.rules,base.verticalRules,base.nativeRules);
    }
    private static List<Rule> copyRulesV698(List<Rule> src){List<Rule> out=new ArrayList<>(src.size());for(var a:src)out.add(new Rule(a.l,a.r,a.y));return out;}
    private static Result buildV698(int[] p,int w,int h,double pw,double ph,List<OfficeDocuments.PositionedText> words,boolean nativeText,List<Box> originalBoxes,List<Rule> horizontal,List<Rule> vert,Bands bands,Map<Label,Double> fonts,double medianInk,int labelCount,int nativeMapped){
        List<Box> boxes=new ArrayList<>(originalBoxes.size());for(var b:originalBoxes)boxes.add(new Box(b.l,b.t,b.r,b.b,b.label,b.control));
        List<Rule> rules=copyRulesV698(horizontal),vertical=copyRulesV698(vert);
        TreeSet<Integer> xs=new TreeSet<>(List.of(0,w)),ys=new TreeSet<>(List.of(0,h));ys.addAll(bands.colors.keySet());
        for(var b:boxes){xs.add(b.l);xs.add(b.r);ys.add(b.t);ys.add(b.b);}
        for(var r:rules){xs.add(r.l);xs.add(r.r);ys.add(r.y);}
        for(var r:vertical){ys.add(r.l);ys.add(r.r);xs.add(r.y);}
        Map<Integer,Integer> sx=snap(xs,w,Math.max(3,(int)Math.round(3.2*w/pw)),boxes,true),sy=snap(ys,h,Math.max(3,(int)Math.round(2.0*h/ph)),boxes,false);
        int last=-1;for(int e:xs){int a=sx.get(e);if(a<last)return null;last=a;}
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
        return new Result(g,labelCount,mapped,mappedRules,mappedVertical,nativeMapped);
    }
    private static List<TableGridV674.Cell> semanticV698(TableGridV674.Grid g){
        // Boxes and rules are emitted in evidence order, before empty fillers.
        return g.cells.stream().filter(c->!c.text.isEmpty()||c.borders==15||c.borders==8).collect(java.util.stream.Collectors.toList());
    }
    private static boolean compatibleV698(Result baseline,Result candidate,List<OfficeDocuments.PositionedText> words){
        if(baseline.labels!=candidate.labels||baseline.controls!=candidate.controls||baseline.rules!=candidate.rules||baseline.verticalRules!=candidate.verticalRules||baseline.nativeRules!=candidate.nativeRules)return false;
        var a=baseline.grid;var b=candidate.grid;
        if(EngineManagerV688.placement(b,words)+.005<EngineManagerV688.placement(a,words)||TospikEngineManagerV686.ruleLength(b)<TospikEngineManagerV686.ruleLength(a)*.985)return false;
        var aa=semanticV698(a);var bb=semanticV698(b);if(aa.size()!=bb.size())return false;
        for(int i=0;i<aa.size();i++){
            var x=aa.get(i);var y=bb.get(i);
            if(!x.text.equals(y.text)||x.borders!=y.borders||!x.family.equals(y.family)||x.bold!=y.bold||x.italic!=y.italic||Math.abs(x.size-y.size)>.10||!x.fill.equals(y.fill))return false;
            // Horizontal displacement bounded in physical PDF points; vertical
            // geometry is unchanged. Retain the old candidate on any loss.
            if(Math.abs(a.x[x.col]*a.sx-b.x[y.col]*b.sx)>4.5||Math.abs(a.x[x.col+x.cols]*a.sx-b.x[y.col+y.cols]*b.sx)>4.5||a.y[x.row]!=b.y[y.row]||a.y[x.row+x.rows]!=b.y[y.row+y.rows])return false;
            double aw=(a.x[x.col+x.cols]-a.x[x.col])*a.sx,bw=(b.x[y.col+y.cols]-b.x[y.col])*b.sx;
            if(x.borders==15&&Math.abs(aw-bw)>.001)return false;
            if(!x.text.isEmpty()&&bw<aw*.90)return false;
        }
        return true;
    }
}
