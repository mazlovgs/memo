import java.util.*;

/** Converts learned table boundaries to editable cells. No OCR generation: every
 * original glyph/word must be assigned, otherwise return null to the old path. */
public final class LearnedGridV681 {
    private LearnedGridV681(){}
    public static final class Box {
        public final int kind; public final double score,l,t,r,b;
        public Box(int kind,double score,double l,double t,double r,double b){
            this.kind=kind;this.score=score;this.l=l;this.t=t;this.r=r;this.b=b;
        }
    }
    private static double overlap(double a,double b,double c,double d){return Math.max(0,Math.min(b,d)-Math.max(a,c));}
    private static double lo(Box b,boolean x){return x?b.l:b.t;}
    private static double hi(Box b,boolean x){return x?b.r:b.b;}
    private static int[] axis(List<Box> boxes,Box table,boolean x,int max){
        List<Box> chosen=new ArrayList<>();
        boxes.sort(Comparator.comparingDouble((Box b)->b.score).reversed());
        for(Box b:boxes){
            double s=lo(b,x),e=hi(b,x);
            if(s<lo(table,x)-12||e>hi(table,x)+12||e-s<5)continue;
            if(overlap(lo(b,!x),hi(b,!x),lo(table,!x),hi(table,!x))<.55*(hi(table,!x)-lo(table,!x)))continue;
            if(chosen.stream().anyMatch(c->overlap(s,e,lo(c,x),hi(c,x))>.65*Math.min(e-s,hi(c,x)-lo(c,x))))continue;
            chosen.add(b);
        }
        chosen.sort(Comparator.comparingDouble(b->(lo(b,x)+hi(b,x))/2));
        if(chosen.size()<2||chosen.size()>max)return null;
        double start=Math.min(lo(table,x),lo(chosen.get(0),x)),end=Math.max(hi(table,x),hi(chosen.get(chosen.size()-1),x));
        int[] a=new int[chosen.size()+1];a[0]=(int)Math.floor(start);a[a.length-1]=(int)Math.ceil(end);
        for(int i=1;i<chosen.size();i++){
            Box p=chosen.get(i-1),q=chosen.get(i);
            double ps=hi(p,x)-lo(p,x),qs=hi(q,x)-lo(q,x);
            if(Math.abs(hi(p,x)-lo(q,x))>Math.max(12,.6*Math.min(ps,qs)))return null;
            a[i]=(int)Math.round((hi(p,x)+lo(q,x))/2);
        }
        for(int i=1;i<a.length;i++)if(a[i]-a[i-1]<5)return null;
        return a;
    }
    private static int bin(int[] a,double v){for(int i=0;i<a.length-1;i++)if(v>=a[i]&&v<a[i+1])return i;return -1;}
    private static int first(int[] a,double lo,double hi){for(int i=0;i<a.length-1;i++)if(overlap(a[i],a[i+1],lo,hi)>=.65*(a[i+1]-a[i]))return i;return -1;}
    private static int last(int[] a,double lo,double hi){for(int i=a.length-2;i>=0;i--)if(overlap(a[i],a[i+1],lo,hi)>=.65*(a[i+1]-a[i]))return i;return -1;}
    private static boolean valid(Box b,int w,int h){return Double.isFinite(b.score)&&Double.isFinite(b.l)&&Double.isFinite(b.t)&&Double.isFinite(b.r)&&Double.isFinite(b.b)&&b.l>=0&&b.t>=0&&b.r<=w&&b.b<=h&&b.r>b.l&&b.b>b.t;}
    public static TableGridV674.Grid build(int[] pixels,int w,int h,double pw,double ph,List<Box> detections,List<OfficeDocuments.PositionedText> words){
        if(w<40||h<40||pixels.length!=(long)w*h||words.isEmpty()||words.size()>60000||pw<=0||ph<=0)return null;
        List<Box> tables=new ArrayList<>(),cols=new ArrayList<>(),rows=new ArrayList<>(),spans=new ArrayList<>();
        for(Box b:detections)if(valid(b,w,h)&&b.score>=.70){
            if(b.kind==0&&b.score>=.85)tables.add(b);else if(b.kind==1&&b.score>=.85)cols.add(b);else if(b.kind==2)rows.add(b);else if(b.kind==5&&b.score>=.90)spans.add(b);
        }
        if(tables.size()!=1)return null;
        Box table=tables.get(0);
        int[] x=axis(cols,table,true,80),y=axis(rows,table,false,300);
        if(x==null||y==null||x[0]<0||y[0]<0||x[x.length-1]>w||y[y.length-1]>h)return null;
        int nr=y.length-1,nc=x.length-1;
        if(nr*nc>5000)return null;
        TableGridV674.Cell[][] owner=new TableGridV674.Cell[nr][nc];
        List<TableGridV674.Cell> cells=new ArrayList<>();
        for(Box b:spans){
            int c=first(x,b.l,b.r),ce=last(x,b.l,b.r),r=first(y,b.t,b.b),re=last(y,b.t,b.b);
            if(c<0||r<0||ce<c||re<r||(ce==c&&re==r))continue;
            if(Math.abs(b.l-x[c])>Math.max(8,(x[c+1]-x[c])*.35)||Math.abs(b.r-x[ce+1])>Math.max(8,(x[ce+1]-x[ce])*.35)||
               Math.abs(b.t-y[r])>Math.max(8,(y[r+1]-y[r])*.35)||Math.abs(b.b-y[re+1])>Math.max(8,(y[re+1]-y[re])*.35))continue;
            for(int j=r;j<=re;j++)for(int i=c;i<=ce;i++)if(owner[j][i]!=null)return null;
            TableGridV674.Cell cell=new TableGridV674.Cell(r,c,re-r+1,ce-c+1);
            for(int j=r;j<=re;j++)for(int i=c;i<=ce;i++)owner[j][i]=cell;
            cells.add(cell);
        }
        for(int r=0;r<nr;r++)for(int c=0;c<nc;c++)if(owner[r][c]==null){TableGridV674.Cell cell=new TableGridV674.Cell(r,c,1,1);owner[r][c]=cell;cells.add(cell);}
        Map<TableGridV674.Cell,List<OfficeDocuments.PositionedText>> assigned=new IdentityHashMap<>();
        for(OfficeDocuments.PositionedText f:words){
            if(f.text==null||f.text.trim().isEmpty())continue;
            if(!Double.isFinite(f.x)||!Double.isFinite(f.y)||!Double.isFinite(f.w)||!Double.isFinite(f.h)||f.w<=0||f.h<=0)return null;
            int c=bin(x,f.x+f.w/2),r=bin(y,f.y+f.h/2);if(c<0||r<0)return null;
            TableGridV674.Cell cell=owner[r][c];
            double tolerance=Math.max(3,Math.min(10,f.h*.25));
            if(f.x<x[cell.col]-tolerance||f.x+f.w>x[cell.col+cell.cols]+tolerance||f.y<y[cell.row]-tolerance||f.y+f.h>y[cell.row+cell.rows]+tolerance)return null;
            assigned.computeIfAbsent(cell,k->new ArrayList<>()).add(f);
        }
        if(assigned.size()<3)return null;
        double sx=pw/w,sy=ph/h;
        for(TableGridV674.Cell cell:cells){
            int l=x[cell.col],t=y[cell.row],r=x[cell.col+cell.cols],b=y[cell.row+cell.rows];
            cell.borders=0; // learned axes are not printed lines
            cell.fill=background(pixels,w,l,t,r,b);
            List<OfficeDocuments.PositionedText> fs=assigned.get(cell);if(fs==null)continue;
            fs.sort(Comparator.comparingDouble(f->f.y+f.h/2));
            List<List<OfficeDocuments.PositionedText>> lines=new ArrayList<>();
            for(OfficeDocuments.PositionedText f:fs){
                if(lines.isEmpty()||Math.abs(lines.get(lines.size()-1).get(0).y-f.y)>Math.max(3,f.h*.5))lines.add(new ArrayList<>());
                lines.get(lines.size()-1).add(f);
            }
            StringBuilder v=new StringBuilder();double left=Double.MAX_VALUE,right=0;
            for(List<OfficeDocuments.PositionedText> line:lines){
                line.sort(Comparator.comparingDouble(f->f.x));if(v.length()>0)v.append('\n');
                OfficeDocuments.PositionedText prev=null;
                for(OfficeDocuments.PositionedText f:line){if(prev!=null&&f.x-prev.x-prev.w>Math.max(1,f.h*.19))v.append(' ');v.append(f.text);prev=f;left=Math.min(left,f.x);right=Math.max(right,f.x+f.w);}
            }
            OfficeDocuments.PositionedText f=fs.get(0);cell.text=v.toString();cell.family=f.family;cell.size=Math.max(6,Math.min(72,f.size*sy));cell.bold=f.bold;cell.italic=f.italic;
            double lm=left-l,rm=r-right;cell.align=Math.abs(lm-rm)<Math.max(3,(r-l)*.08)?"center":rm<lm*.35?"right":"left";
        }
        cells.sort(Comparator.comparingInt((TableGridV674.Cell c)->c.row).thenComparingInt(c->c.col));
        return new TableGridV674.Grid(x,y,sx,sy,cells);
    }
    private static String background(int[] p,int w,int l,int t,int r,int b){
        int[] rr=new int[25],gg=new int[25],bb=new int[25];int k=0;
        for(int j=1;j<=5;j++)for(int i=1;i<=5;i++){int v=p[(t+(b-t)*j/6)*w+l+(r-l)*i/6];rr[k]=(v>>16)&255;gg[k]=(v>>8)&255;bb[k++]=v&255;}
        Arrays.sort(rr);Arrays.sort(gg);Arrays.sort(bb);return String.format(Locale.ROOT,"%02X%02X%02X",rr[12],gg[12],bb[12]);
    }
}
