import java.util.*;

/** Conservative reconstruction of an axis-aligned ruled table from the rendered
 * page. Coordinates are pixels; physical dimensions are supplied by the PDF.
 * Never interprets a missing line as a merge unless the component is rectangular. */
public final class TableGridV674 {
    private TableGridV674(){}
    public static final class Cell {
        public final int row,col,rows,cols;
        public String text="", fill="FFFFFF", family="Arial", color="000000";
        public double size=11;
        public boolean bold,italic;
        public boolean wrap=true; // single-line physical form labels opt out
        public boolean rowGuideV7196=false; // thin neutral worksheet separator, not a form line
        public int indent=0;
        public int borders=15; // left=1, right=2, top=4, bottom=8
        public String align="left";
        Cell(int r,int c,int rs,int cs){row=r;col=c;rows=rs;cols=cs;}
    }
    public static final class Grid {
        public final int[] x,y; public final double sx,sy;
        public final List<Cell> cells;
        public final boolean pageLayout,physicalFormV697,naturalForm,detailForm;
        public final List<TospikDocumentV688.Shape> rules;
        public final int detailOfPage;
        Grid(int[] x,int[] y,double sx,double sy,List<Cell> cells){this(x,y,sx,sy,cells,false);}
        Grid(int[] x,int[] y,double sx,double sy,List<Cell> cells,boolean pageLayout){this(x,y,sx,sy,cells,pageLayout,false);}
        Grid(int[] x,int[] y,double sx,double sy,List<Cell> cells,boolean pageLayout,boolean physicalFormV697){this(x,y,sx,sy,cells,pageLayout,physicalFormV697,false,0,List.of());}
        Grid(int[] x,int[] y,double sx,double sy,List<Cell> cells,boolean pageLayout,boolean physicalFormV697,boolean naturalForm,int detailOfPage,List<TospikDocumentV688.Shape> rules){this.x=x;this.y=y;this.sx=sx;this.sy=sy;this.cells=cells;this.pageLayout=pageLayout;this.physicalFormV697=physicalFormV697;this.naturalForm=naturalForm;this.detailOfPage=detailOfPage;this.detailForm=detailOfPage>0;this.rules=List.copyOf(rules);}
        public int rows(){return y.length-1;}
        public int cols(){return x.length-1;}
    }
    private static boolean dark(int p){
        int r=(p>>16)&255,g=(p>>8)&255,b=p&255;
        return (r*30+g*59+b*11)/100<155;
    }
    private static int pixel(int[] p,int w,int x,int y){return p[y*w+x];}
    private static boolean ink(int[] p,int w,int h,int x,int y,boolean horizontal){
        for(int d=-1;d<=1;d++){
            int xx=x+(horizontal?0:d),yy=y+(horizontal?d:0);
            if(xx>=0&&xx<w&&yy>=0&&yy<h&&dark(pixel(p,w,xx,yy)))return true;
        }
        return false;
    }
    private static double coverage(int[] p,int w,int h,int fixed,int lo,int hi,boolean horizontal){
        int hits=0,n=0;
        for(int i=lo+2;i<hi-1;i++){n++;if(ink(p,w,h,horizontal?i:fixed,horizontal?fixed:i,horizontal))hits++;}
        return n==0?0:(double)hits/n;
    }
    private static int[] lines(int[] p,int w,int h,boolean horizontal){
        int length=horizontal?w:h,count=horizontal?h:w;
        int min=Math.max(24,(int)(length*.12));
        List<Integer> positions=new ArrayList<>();
        int start=-1,last=-1;
        for(int k=2;k<count-2;k++){
            int run=0,miss=0,best=0;
            for(int j=2;j<length-2;j++){
                if(dark(pixel(p,w,horizontal?j:k,horizontal?k:j))){run+=miss+1;miss=0;best=Math.max(best,run);}
                else if(++miss>2){run=0;miss=0;}
            }
            if(best>=min){
                if(start<0)start=k;
                last=k;
            }else if(start>=0&&k-last>2){positions.add((start+last)/2);start=-1;}
        }
        if(start>=0)positions.add((start+last)/2);
        return positions.stream().mapToInt(Integer::intValue).toArray();
    }
    private static int find(int[] a,int i){while(a[i]!=i){a[i]=a[a[i]];i=a[i];}return i;}
    private static void join(int[] a,int i,int j){a[find(a,i)]=find(a,j);}
    private static int bin(int[] a,double v){int i=Arrays.binarySearch(a,(int)Math.floor(v));if(i<0)i=-i-2;return i>=0&&i<a.length-1?i:-1;}
    private static String fill(int[] p,int w,int x1,int y1,int x2,int y2){
        int[] rs=new int[25],gs=new int[25],bs=new int[25];int n=0;
        for(int j=1;j<=5;j++)for(int i=1;i<=5;i++){
            int c=pixel(p,w,x1+(x2-x1)*i/6,y1+(y2-y1)*j/6);
            rs[n]=(c>>16)&255;gs[n]=(c>>8)&255;bs[n++]=c&255;
        }
        Arrays.sort(rs);Arrays.sort(gs);Arrays.sort(bs);
        return String.format(Locale.ROOT,"%02X%02X%02X",rs[12],gs[12],bs[12]);
    }
    /** Returns null for uncertain, multiple, unruled or nonrectangular geometry.
     * Text coordinates use top-left pixel bounds, not baselines. */
    public static Grid detect(int[] p,int w,int h,double pageW,double pageH,List<OfficeDocuments.PositionedText> words){
        if(w<40||h<40||p.length!=(long)w*h||pageW<=0||pageH<=0)return null;
        int[] x=lines(p,w,h,false),y=lines(p,w,h,true);
        if(x.length<3||y.length<3||x.length>81||y.length>301)return null;
        int l=x[0],r=x[x.length-1],t=y[0],b=y[y.length-1];
        if(r-l<w*.15||b-t<h*.07)return null;
        if(coverage(p,w,h,t,l,r,true)<.8||coverage(p,w,h,b,l,r,true)<.8||
           coverage(p,w,h,l,t,b,false)<.8||coverage(p,w,h,r,t,b,false)<.8)return null;
        int nr=y.length-1,nc=x.length-1;
        for(int i=0;i<nr;i++)if(y[i+1]-y[i]<7)return null;
        for(int i=0;i<nc;i++)if(x[i+1]-x[i]<7)return null;
        int[] parent=new int[nr*nc];for(int i=0;i<parent.length;i++)parent[i]=i;
        for(int i=0;i<nr;i++)for(int j=0;j<nc;j++){
            if(j+1<nc){
                double v=coverage(p,w,h,x[j+1],y[i],y[i+1],false);
                if(v<.20)join(parent,i*nc+j,i*nc+j+1);else if(v<.72)return null;
            }
            if(i+1<nr){
                double v=coverage(p,w,h,y[i+1],x[j],x[j+1],true);
                if(v<.20)join(parent,i*nc+j,(i+1)*nc+j);else if(v<.72)return null;
            }
        }
        Map<Integer,int[]> bounds=new LinkedHashMap<>();
        for(int i=0;i<nr;i++)for(int j=0;j<nc;j++){
            int k=find(parent,i*nc+j);int[] a=bounds.get(k);
            if(a==null){a=new int[]{i,j,i,j,0};bounds.put(k,a);}
            a[0]=Math.min(a[0],i);a[1]=Math.min(a[1],j);a[2]=Math.max(a[2],i);a[3]=Math.max(a[3],j);a[4]++;
        }
        Map<Integer,Cell> map=new LinkedHashMap<>();Map<Integer,List<OfficeDocuments.PositionedText>> content=new HashMap<>();
        double sx=pageW/w,sy=pageH/h;
        for(Map.Entry<Integer,int[]> e:bounds.entrySet()){
            int[] a=e.getValue();int rs=a[2]-a[0]+1,cs=a[3]-a[1]+1;
            if(rs*cs!=a[4])return null;
            // Rectangular union alone is insufficient: an internal visible
            // divider would be lost if the region were exported as a merge.
            for(int rr=a[0];rr<=a[2];rr++)for(int cc=a[1];cc<=a[3];cc++){
                if(cc<a[3]&&coverage(p,w,h,x[cc+1],y[rr],y[rr+1],false)>=.20)return null;
                if(rr<a[2]&&coverage(p,w,h,y[rr+1],x[cc],x[cc+1],true)>=.20)return null;
            }
            Cell c=new Cell(a[0],a[1],rs,cs);c.fill=fill(p,w,x[c.col],y[c.row],x[c.col+cs],y[c.row+rs]);map.put(e.getKey(),c);
        }
        for(OfficeDocuments.PositionedText f:words){
            if(f.text==null||f.text.trim().isEmpty())continue;
            int col=bin(x,f.x+f.w/2),row=bin(y,f.y+f.h/2);
            // Do not discard text outside the table or spanning a real boundary.
            if(row<0||col<0)return null;
            int k=find(parent,row*nc+col);Cell c=map.get(k);
            if(f.x<x[c.col]-3||f.x+f.w>x[c.col+c.cols]+3||f.y<y[c.row]-3||f.y+f.h>y[c.row+c.rows]+3)return null;
            content.computeIfAbsent(k,z->new ArrayList<>()).add(f);
        }
        if(content.isEmpty())return null;
        for(Map.Entry<Integer,List<OfficeDocuments.PositionedText>> e:content.entrySet()){
            Cell c=map.get(e.getKey());List<OfficeDocuments.PositionedText> fs=e.getValue();
            fs.sort(Comparator.comparingDouble(f->f.y+f.h/2));
            List<List<OfficeDocuments.PositionedText>> rows=new ArrayList<>();
            for(OfficeDocuments.PositionedText f:fs){
                if(rows.isEmpty()||Math.abs(rows.get(rows.size()-1).get(0).y-f.y)>Math.max(3,f.h*.5))rows.add(new ArrayList<>());
                rows.get(rows.size()-1).add(f);
            }
            StringBuilder v=new StringBuilder();double left=Double.MAX_VALUE,right=0;
            for(List<OfficeDocuments.PositionedText> line:rows){
                line.sort(Comparator.comparingDouble(f->f.x));if(v.length()>0)v.append('\n');
                OfficeDocuments.PositionedText prev=null;
                for(OfficeDocuments.PositionedText f:line){
                    if(prev!=null&&f.x-prev.x-prev.w>Math.max(1,f.h*.19))v.append(' ');
                    v.append(f.text);prev=f;left=Math.min(left,f.x);right=Math.max(right,f.x+f.w);
                }
            }
            OfficeDocuments.PositionedText first=fs.get(0);
            c.text=v.toString();c.family=first.family;c.size=Math.max(6,Math.min(72,first.size*sy));c.bold=first.bold;c.italic=first.italic;
            double lm=left-x[c.col],rm=x[c.col+c.cols]-right;
            c.align=Math.abs(lm-rm)<Math.max(3,(x[c.col+c.cols]-x[c.col])*.08)?"center":rm<lm*.35?"right":"left";
        }
        return new Grid(x,y,sx,sy,new ArrayList<>(map.values()));
    }
    /** Sparse form reconstruction: unlike a closed table, labelled fields have
     * only underlines. Preserve their empty cells and original page spacing.
     * Reject ambiguous overlapping cells instead of dropping words. */
    public static Grid detectForm677(int[] p,int w,int h,double pw,double ph,List<OfficeDocuments.PositionedText> words){
        if(w<40||h<40||p.length!=(long)w*h||pw<=0||ph<=0||words.size()<4||words.size()>8000)return null;
        List<int[]> rules=new ArrayList<>();
        int minRun=Math.max(24,w/12);
        for(int y=2;y<h-2;y++){
            int start=-1,miss=0,last=-1;
            for(int x=2;x<w-1;x++){
                int c=p[y*w+x],lum=(((c>>16)&255)*30+((c>>8)&255)*59+(c&255)*11)/100;
                if(lum<195){if(start<0)start=x;last=x;miss=0;}
                else if(start>=0&&++miss>2){
                    if(last-start>=minRun)addRule677(rules,start,last,y,w,h);
                    start=-1;miss=0;
                }
            }
            if(start>=0&&last-start>=minRun)addRule677(rules,start,last,y,w,h);
            if(rules.size()>160)return null;
        }
        rules.removeIf(r->r[3]-r[4]>Math.max(4,h/180));
        return buildForm677(p,w,h,pw,ph,words,rules);
    }
    /** Second-pass horizontal rule discovery for lightly printed forms.
     * A line needs contrast against both adjacent bands, so broad header
     * shading and page borders do not qualify. Original pixels are still
     * used for cell fills. Call only when the original detectors fail. */
    public static Grid detectForm678(int[] p,int w,int h,double pw,double ph,List<OfficeDocuments.PositionedText> words){
        return detectForm683(p,w,h,pw,ph,words,false);
    }
    public static Grid detectForm683(int[] p,int w,int h,double pw,double ph,List<OfficeDocuments.PositionedText> words,boolean compactRows){
        return detectForm684(p,w,h,pw,ph,words,compactRows,false);
    }
    public static Grid detectForm684(int[] p,int w,int h,double pw,double ph,List<OfficeDocuments.PositionedText> words,boolean compactRows,boolean compactColumns){
        if(w<40||h<40||p.length!=(long)w*h||pw<=0||ph<=0||words.size()<4||words.size()>8000)return null;
        int offset=Math.max(3,Math.min(10,h/180));
        int minRun=Math.max(24,w/12);
        List<int[]> rules=new ArrayList<>();
        byte[] luma=new byte[p.length];
        for(int i=0;i<p.length;i++){
            int c=p[i];luma[i]=(byte)((((c>>16)&255)*30+((c>>8)&255)*59+(c&255)*11)/100);
        }
        for(int y=offset;y<h-offset;y++){
            int start=-1,last=-1,miss=0;
            for(int x=2;x<w-2;x++){
                int v=luma[y*w+x]&255,above=luma[(y-offset)*w+x]&255,below=luma[(y+offset)*w+x]&255;
                if(v<=235&&Math.min(above,below)-v>=16){
                    if(start<0)start=x;
                    last=x;miss=0;
                }else if(start>=0&&++miss>2){
                    if(last-start>=minRun)addRule677(rules,start,last,y,w,h);
                    start=-1;miss=0;
                }
            }
            if(start>=0&&last-start>=minRun)addRule677(rules,start,last,y,w,h);
            if(rules.size()>160)return null;
        }
        rules.removeIf(r->r[3]-r[4]>Math.max(4,h/180));
        return buildForm677(p,w,h,pw,ph,words,rules,compactRows,compactColumns);
    }
    /** Pale, filled rectangular form controls, not text or a large header.
     * Bounded low-resolution component scan; only controls beside a text label. */
    public static List<int[]> paleControlsV696(int[] pixels,int w,int h,List<OfficeDocuments.PositionedText> words){
        List<int[]> out=new ArrayList<>();
        if(w<100||h<100||pixels.length!=(long)w*h)return out;
        int step=Math.max(1,(Math.max(w,h)+1199)/1200),sw=w/step,sh=h/step;
        byte[] mask=new byte[sw*sh];int[] queue=new int[mask.length];
        for(int y=0;y<sh;y++)for(int x=0;x<sw;x++){
            int p=pixels[(y*step)*w+x*step],r=(p>>16)&255,g=(p>>8)&255,b=p&255;
            int l=(r*30+g*59+b*11)/100;
            if(l>=155&&l<=235&&Math.max(r,Math.max(g,b))-Math.min(r,Math.min(g,b))<=22)mask[y*sw+x]=1;
        }
        for(int z=0;z<mask.length;z++){
            if(mask[z]!=1)continue;
            int head=0,tail=1,l=z%sw,r=l,t=z/sw,b=t;queue[0]=z;mask[z]=2;
            while(head<tail){
                int k=queue[head++],x=k%sw,y=k/sw;l=Math.min(l,x);r=Math.max(r,x);t=Math.min(t,y);b=Math.max(b,y);
                if(x>0&&mask[k-1]==1){mask[k-1]=2;queue[tail++]=k-1;}
                if(x+1<sw&&mask[k+1]==1){mask[k+1]=2;queue[tail++]=k+1;}
                if(y>0&&mask[k-sw]==1){mask[k-sw]=2;queue[tail++]=k-sw;}
                if(y+1<sh&&mask[k+sw]==1){mask[k+sw]=2;queue[tail++]=k+sw;}
            }
            int rw=r-l+1,rh=b-t+1;
            if(rh<Math.max(4,sh*.006)||rh>sh*.028||rw<rh*.72||rw>rh*4.8||rw>sw*.12||tail<rw*rh*.82)continue;
            int left=l*step,top=t*step,right=Math.min(w,(r+1)*step),bottom=Math.min(h,(b+1)*step);
            boolean neighbor=false,overlap=false;
            for(var word:words){
                if(word.text==null||word.text.isBlank())continue;
                double iw=Math.min(right,word.x+word.w)-Math.max(left,word.x),ih=Math.min(bottom,word.y+word.h)-Math.max(top,word.y);
                if(iw>0&&ih>0&&iw*ih>Math.min((right-left)*(bottom-top),word.w*word.h)*.12){overlap=true;break;}
                double gap=Math.max(left-word.x-word.w,word.x-right);
                if(gap>=-step&&gap<Math.max(w*.04,(bottom-top)*2.5)&&Math.abs((top+bottom)/2.0-word.y-word.h/2)<=Math.max(bottom-top,word.h)*.7)neighbor=true;
            }
            if(neighbor&&!overlap){out.add(new int[]{left,top,right,bottom});if(out.size()>=80)break;}
        }
        return out;
    }
    /** Refine only blank, already-selected cells; unaffected cells become merges
     * so stored text and original border positions do not move. A component
     * crossing an occupied/uncertain cell boundary is intentionally skipped. */
    public static Grid refinePaleControlsV696(Grid grid,int[] pixels,int w,int h,List<OfficeDocuments.PositionedText> words){
        if(grid==null||grid.x[0]<0||grid.y[0]<0||grid.x[grid.cols()]>w||grid.y[grid.rows()]>h||grid.rows()>80||grid.cols()>30)return grid;
        Map<Cell,List<int[]>> accepted=new IdentityHashMap<>();
        TreeSet<Integer> xs=new TreeSet<>(),ys=new TreeSet<>();for(int x:grid.x)xs.add(x);for(int y:grid.y)ys.add(y);
        for(int[] rect:paleControlsV696(pixels,w,h,words))for(Cell cell:grid.cells){
            if(!cell.text.isBlank()||rect[0]<grid.x[cell.col]||rect[2]>grid.x[cell.col+cell.cols]||rect[1]<grid.y[cell.row]||rect[3]>grid.y[cell.row+cell.rows])continue;
            accepted.computeIfAbsent(cell,k->new ArrayList<>()).add(rect);
            xs.add(rect[0]);xs.add(rect[2]);ys.add(rect[1]);ys.add(rect[3]);break;
        }
        if(accepted.isEmpty()||xs.size()>81||ys.size()>151||(xs.size()-1)*(ys.size()-1)>16000)return grid;
        int[] x=xs.stream().mapToInt(Integer::intValue).toArray(),y=ys.stream().mapToInt(Integer::intValue).toArray();
        List<Cell> cells=new ArrayList<>();
        for(Cell old:grid.cells){
            int l=Arrays.binarySearch(x,grid.x[old.col]),r=Arrays.binarySearch(x,grid.x[old.col+old.cols]),t=Arrays.binarySearch(y,grid.y[old.row]),b=Arrays.binarySearch(y,grid.y[old.row+old.rows]);
            if(!accepted.containsKey(old)){Cell c=new Cell(t,l,b-t,r-l);c.text=old.text;c.fill=old.fill;c.family=old.family;c.color=old.color;c.size=old.size;c.bold=old.bold;c.italic=old.italic;c.align=old.align;c.borders=old.borders;cells.add(c);continue;}
            for(int j=t;j<b;j++)for(int k=l;k<r;k++){
                Cell c=new Cell(j,k,1,1);c.fill=old.fill;c.size=old.size;c.borders=(k==l?old.borders&1:0)|(k==r-1?old.borders&2:0)|(j==t?old.borders&4:0)|(j==b-1?old.borders&8:0);
                for(int[] rect:accepted.get(old))if(x[k]>=rect[0]&&x[k+1]<=rect[2]&&y[j]>=rect[1]&&y[j+1]<=rect[3]){c.fill=fill(pixels,w,rect[0],rect[1],rect[2],rect[3]);break;}
                cells.add(c);
            }
        }
        Grid refined=new Grid(x,y,grid.sx,grid.sy,cells,grid.pageLayout);
        return refined;
    }
    private static Grid buildForm677(int[] p,int w,int h,double pw,double ph,List<OfficeDocuments.PositionedText> words,List<int[]> rules){return buildForm677(p,w,h,pw,ph,words,rules,false,false);}
    private static Grid buildForm677(int[] p,int w,int h,double pw,double ph,List<OfficeDocuments.PositionedText> words,List<int[]> rules,boolean compactRows,boolean compactColumns){
        if(rules.size()<3)return null;
        List<OfficeDocuments.PositionedText> sorted=new ArrayList<>();
        for(OfficeDocuments.PositionedText t:words){
            if(t.text==null||t.text.trim().isEmpty())continue;
            if(!Double.isFinite(t.x+t.y+t.w+t.h)||t.x<0||t.y<0||t.w<=0||t.h<=0||t.x+t.w>w+2||t.y+t.h>h+2)return null;
            sorted.add(t);
        }
        sorted.sort(Comparator.comparingDouble(t->t.y+t.h/2));
        List<List<OfficeDocuments.PositionedText>> lines=new ArrayList<>();
        for(OfficeDocuments.PositionedText t:sorted){
            if(lines.isEmpty()||Math.abs(center677(lines.get(lines.size()-1).get(0))-center677(t))>Math.max(3,t.h*.6))
                lines.add(new ArrayList<>());
            lines.get(lines.size()-1).add(t);
        }
        if(lines.size()<4||lines.size()>140)return null;
        List<List<OfficeDocuments.PositionedText>> groups=new ArrayList<>();
        List<Integer> xx=new ArrayList<>(Arrays.asList(0,w)),yy=new ArrayList<>(Arrays.asList(0,h));
        for(List<OfficeDocuments.PositionedText> row:lines){
            row.sort(Comparator.comparingDouble(t->t.x));
            List<OfficeDocuments.PositionedText> group=new ArrayList<>();
            for(OfficeDocuments.PositionedText t:row){
                if(!group.isEmpty()){
                    OfficeDocuments.PositionedText prev=group.get(group.size()-1);
                    if(t.x-prev.x-prev.w>Math.max(4,Math.min(t.h,prev.h)*.85)){groups.add(group);group=new ArrayList<>();}
                }
                group.add(t);
            }
            if(!group.isEmpty())groups.add(group);
            double top=row.stream().mapToDouble(t->t.y).min().orElse(0);
            double bottom=row.stream().mapToDouble(t->t.y+t.h).max().orElse(h);
            if(!compactRows)yy.add((int)Math.floor(Math.max(0,top-2)));
            // include nearby field underlines in the same row
            double edge=bottom+2;
            for(int[] rule:rules)if(rule[2]>=bottom-2&&rule[2]<=bottom+Math.max(5,(bottom-top)*.7))edge=Math.max(edge,rule[2]+1);
            yy.add((int)Math.ceil(Math.min(h,edge)));
        }
        for(List<OfficeDocuments.PositionedText> group:groups){
            xx.add((int)Math.floor(group.get(0).x));
            if(!compactColumns)xx.add((int)Math.ceil(group.stream().mapToDouble(t->t.x+t.w).max().orElse(0)+2));
        }
        for(int[] rule:rules){xx.add(rule[0]);xx.add(rule[1]+1);yy.add(rule[2]+1);}
        if(compactRows){
            // Avoid an artificial empty row before each OCR line. Keep physical
            // height and underline positions; every text group still has its own row.
            List<Integer> rowEnds=new ArrayList<>(Arrays.asList(0,h));
            for(int i=0;i<lines.size();i++){
                final double center=center677(lines.get(i).get(0));
                final double next=i+1<lines.size()?center677(lines.get(i+1).get(0)):h;
                double bottom=lines.get(i).stream().mapToDouble(t->t.y+t.h).max().orElse(center);
                int boundary=(int)Math.round((center+next)/2);
                for(int[] rule:rules)if(rule[2]+1>center&&rule[2]+1<next&&Math.abs(rule[2]+1-bottom)<=Math.max(8,h/70)){boundary=rule[2]+1;break;}
                if(boundary>center&&boundary<next)rowEnds.add(boundary);
            }
            yy=rowEnds;
        }
        int[] x=axis677(xx,w,Math.max(3,w/160)),y=axis677(yy,h,Math.max(3,h/280));
        int nr=y.length-1,nc=x.length-1;
        if(nr<1||nc<1||nr>300||nc>100||nr*nc>16000)return null;
        Cell[][] matrix=new Cell[nr][nc];List<Cell> cells=new ArrayList<>();
        for(List<OfficeDocuments.PositionedText> group:groups){
            OfficeDocuments.PositionedText first=group.get(0);
            double right=group.stream().mapToDouble(t->t.x+t.w).max().orElse(first.x+first.w);
            int c0=Math.min(nc-1,nearest677(x,first.x)),c1=Math.max(c0+1,nearest677(x,right));
            if(compactColumns){
                // Text ends vary with word length; use existing field boundaries
                // instead of inventing a column after each word.
                while(c1<nc&&x[c1]<right-Math.max(2,w/300))c1++;
                if(c0>0&&x[c0]>first.x+Math.max(3,w/160))return null;
            }
            int r=bin(y,center677(first));if(r<0||c1>nc)return null;
            for(int c=c0;c<c1;c++)if(matrix[r][c]!=null)return null;
            Cell cell=new Cell(r,c0,1,c1-c0);cell.borders=0;
            cell.family=first.family;cell.bold=first.bold;cell.italic=first.italic;cell.size=Math.max(4,Math.min(72,first.size*ph/h));
            cell.fill=fill(p,w,x[c0],y[r],x[c1],y[r+1]);
            StringBuilder v=new StringBuilder();OfficeDocuments.PositionedText prev=null;
            for(OfficeDocuments.PositionedText t:group){
                if(prev!=null&&t.x-prev.x-prev.w>Math.max(1,t.h*.19))v.append(' ');
                v.append(t.text);prev=t;
            }
            cell.text=v.toString();cells.add(cell);
            for(int c=c0;c<c1;c++)matrix[r][c]=cell;
        }
        for(int r=0;r<nr;r++)for(int c=0;c<nc;c++)if(matrix[r][c]==null){
            Cell cell=new Cell(r,c,1,1);cell.size=4;cell.borders=0;
            cell.fill=fill(p,w,x[c],y[r],x[c+1],y[r+1]);
            cells.add(cell);matrix[r][c]=cell;
        }
        for(Cell cell:cells){
            int left=x[cell.col],right=x[cell.col+cell.cols],bottom=y[cell.row+1];
            for(int[] rule:rules)if(Math.abs(rule[2]+1-bottom)<=Math.max(3,h/280)&&rule[0]<=left+Math.max(3,w/160)&&rule[1]+1>=right-Math.max(3,w/160)){
                cell.borders|=8;break;
            }
        }
        return new Grid(x,y,pw/w,ph/h,cells);
    }
    /** Reuse Smart Form's printed empty-box detection on existing open-form
     * cells only when the physical geometry really matches. No added text,
     * no invented fields, and no modification of occupied label cells. */
    public static int preserveCheckboxesV695(Grid grid,int[] pixels,int w,int h){
        if(grid==null||grid.x[grid.x.length-1]!=w||grid.y[grid.y.length-1]!=h||grid.rows()>120||grid.cols()>60)return 0;
        int changed=0;
        for(var f:SmartRulesV669.boxFieldsV673(pixels,w,h,0)){
            if(!"checkCandidate".equals(f.get("kind")))continue;
            double left=(Double)f.get("x")*w,top=(Double)f.get("y")*h;
            double width=(Double)f.get("w")*w,height=(Double)f.get("h")*h;
            for(var c:grid.cells){
                if(!c.text.isBlank())continue;
                double l=grid.x[c.col],r=grid.x[c.col+c.cols],t=grid.y[c.row],b=grid.y[c.row+c.rows];
                if(Math.abs(l-left)>Math.max(3,width*.25)||Math.abs(r-left-width)>Math.max(3,width*.25)||Math.abs(t-top)>Math.max(3,height*.30)||Math.abs(b-top-height)>Math.max(3,height*.30))continue;
                if(c.borders!=15){c.borders=15;changed++;}
                break;
            }
        }
        return changed;
    }
    private static double center677(OfficeDocuments.PositionedText t){return t.y+t.h/2;}
    private static void addRule677(List<int[]> rules,int left,int right,int y,int w,int h){
        // collapse thickness; ignore broad filled regions masquerading as rules
        for(int i=rules.size()-1;i>=0;i--){
            int[] prior=rules.get(i);
            if(y-prior[3]>2)break;
            if(Math.abs(prior[0]-left)<Math.max(3,w/200)&&Math.abs(prior[1]-right)<Math.max(3,w/200)){
                prior[3]=y;prior[2]=(prior[4]+y)/2;return;
            }
        }
        rules.add(new int[]{left,right,y,y,y});
    }
    private static int[] axis677(List<Integer> vals,int max,int tolerance){
        Collections.sort(vals);List<Integer> a=new ArrayList<>();a.add(0);
        for(int v:vals)if(v>0&&v<max&&v-a.get(a.size()-1)>=tolerance&&max-v>=tolerance)a.add(v);
        a.add(max);return a.stream().mapToInt(Integer::intValue).toArray();
    }
    private static int nearest677(int[] a,double v){
        int best=0;for(int i=1;i<a.length;i++)if(Math.abs(a[i]-v)<Math.abs(a[best]-v))best=i;
        return best;
    }

}
