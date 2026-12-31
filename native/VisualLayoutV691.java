import java.util.*;

/** Conservative visual worksheet candidate for a text–wide picture–text page.
 * Recurring lower-page gutters determine semantic columns; a wide photo gets
 * an independent reserved row, rather than a column for every word end.
 * A rejected candidate never replaces the existing table/form route. */
public final class VisualLayoutV691 {
    private VisualLayoutV691(){}
    public static final class Plan {
        public final TableGridV674.Grid grid;
        public final TospikDocumentV688.Box picture;
        public final int pictureRow;
        Plan(TableGridV674.Grid grid,TospikDocumentV688.Box picture,int row){this.grid=grid;this.picture=picture;pictureRow=row;}
    }
    private static final class Band {
        double top,bottom,center;boolean image;
        final List<OfficeDocuments.PositionedText> words=new ArrayList<>();
        Band(OfficeDocuments.PositionedText a){top=a.y;bottom=a.y+a.h;center=a.y+a.h/2;words.add(a);}
        Band(TospikDocumentV688.Box photo){top=photo.y;bottom=photo.y+photo.height;center=(top+bottom)/2;image=true;}
        void add(OfficeDocuments.PositionedText a){top=Math.min(top,a.y);bottom=Math.max(bottom,a.y+a.h);center+=(a.y+a.h/2-center)/(words.size()+1);words.add(a);}
    }
    private static int lum(int p){return (30*((p>>>16)&255)+59*((p>>>8)&255)+11*(p&255))/100;}
    private static double median(List<OfficeDocuments.PositionedText> a){double[] heights=a.stream().mapToDouble(t->t.h).sorted().toArray();return heights[heights.length/2];}
    private static TospikDocumentV688.Box pictureInGap(int[] p,int w,int h,int top,int bottom){
        if(bottom-top<h*.13||top<h*.10||bottom>h*.87)return null;
        int l=Math.max(2,(int)(w*.035)),r=w-l,step=Math.max(1,Math.min(w,h)/320);long sum=0,sq=0,n=0,dark=0;boolean[] tones=new boolean[16];
        int first=-1,last=-1,active=0;
        for(int x=l;x<r;x+=step){int count=0,ink=0;for(int y=top;y<bottom;y+=step){int v=lum(p[y*w+x]);sum+=v;sq+=(long)v*v;n++;tones[v/16]=true;if(v<210){dark++;ink++;}count++;}
            if(ink>=count*.12){if(first<0)first=x;last=x;active++;}}
        if(n==0||first<0||last-first<w*.43||active*step<w*.30||dark<n*.10||dark>n*.92)return null;
        int distinct=0;for(boolean v:tones)if(v)distinct++;
        double sd=Math.sqrt(Math.max(0,(double)sq/n-Math.pow((double)sum/n,2)));
        if(sd<24||distinct<9)return null;
        // A wide, textured, text-free band is required. Include a small margin
        // to retain bright sky/edges; never include a recognised text line.
        int x0=Math.max(l,first-w/40),x1=Math.min(r,last+step+w/40);
        return new TospikDocumentV688.Box(x0,top,x1-x0,bottom-top);
    }
    private static TospikDocumentV688.Box findPicture(int[] p,int w,int h,List<OfficeDocuments.PositionedText> words){
        var sorted=new ArrayList<>(words);sorted.sort(Comparator.comparingDouble(a->a.y));double end=sorted.get(0).y+sorted.get(0).h;TospikDocumentV688.Box best=null;
        for(int i=1;i<sorted.size();i++){
            var a=sorted.get(i);if(a.y-end>=h*.13){
                int pad=Math.max(2,h/250);int t=(int)Math.ceil(end)+pad,b=(int)Math.floor(a.y)-pad;
                if(i>=4&&sorted.size()-i>=12&&b>t){var candidate=pictureInGap(p,w,h,t,b);if(candidate!=null&&(best==null||candidate.width*candidate.height>best.width*best.height))best=candidate;}
            }end=Math.max(end,a.y+a.h);
        }return best;
    }
    private static int[] gutters(int w,List<OfficeDocuments.PositionedText> words){
        if(words.size()<12)return new int[]{0,w};
        int[] diff=new int[w+2];for(var t:words){int l=Math.max(0,(int)Math.floor(t.x)),r=Math.min(w,(int)Math.ceil(t.x+t.w));if(r>l){diff[l]++;diff[r]--;}}
        int[] cover=new int[w];int current=0,peak=0;for(int i=0;i<w;i++){current+=diff[i];cover[i]=current;peak=Math.max(peak,current);}
        if(peak<3)return new int[]{0,w};
        int threshold=0,minGap=Math.max(Math.max(5,(int)(median(words)*.55)),w/90);List<Integer> edges=new ArrayList<>();edges.add(0);
        for(int i=(int)(w*.10);i<w*.90;){if(cover[i]>threshold){i++;continue;}int l=i;while(i<w*.90&&cover[i]<=threshold)i++;if(i-l<minGap)continue;int x=(l+i)/2;
            if(x-edges.get(edges.size()-1)<w*.13||w-x<w*.13)continue;
            long left=words.stream().filter(a->a.x+a.w<=x&&a.x>=edges.get(edges.size()-1)).count(),right=words.stream().filter(a->a.x>=x).count();if(left>=6&&right>=6)edges.add(x);
        }
        if(edges.size()>6)return new int[]{0,w};edges.add(w);return edges.stream().mapToInt(Integer::intValue).toArray();
    }
    private static List<Band> lines(List<OfficeDocuments.PositionedText> text){
        List<Band> bands=new ArrayList<>();var sorted=new ArrayList<>(text);sorted.sort(Comparator.comparingDouble(a->a.y+a.h/2));
        double typical=median(text);
        for(var a:sorted){Band last=bands.isEmpty()?null:bands.get(bands.size()-1);double c=a.y+a.h/2;
            if(last==null||Math.abs(c-last.center)>Math.max(2,Math.max(typical,Math.min(a.h,last.bottom-last.top))*.62))bands.add(new Band(a));else last.add(a);
        }return bands;
    }
    private static String text(List<OfficeDocuments.PositionedText> line){
        line.sort(Comparator.comparingDouble(a->a.x));StringBuilder out=new StringBuilder();OfficeDocuments.PositionedText prev=null;
        for(var t:line){if(prev!=null&&(prev.text.length()>1||t.text.length()>1||t.x-prev.x-prev.w>Math.max(1,t.h*.19)))out.append(' ');out.append(t.text);prev=t;}return out.toString();
    }
    private static TableGridV674.Cell cell(int row,int col,int span,List<OfficeDocuments.PositionedText> words,double sy,boolean center){
        var c=new TableGridV674.Cell(row,col,1,span);c.borders=0;
        if(!words.isEmpty()){
            c.text=text(words);var a=words.stream().max(Comparator.comparingDouble(t->t.h)).orElseThrow();
            c.size=Math.max(4,Math.min(96,a.size*sy));c.family=a.family;c.bold=a.bold;c.italic=a.italic;c.align=center?"center":"left";
        }return c;
    }
    public static Plan detect(int[] p,int w,int h,double pw,double ph,List<OfficeDocuments.PositionedText> input){
        if(w<160||h<160||p.length!=(long)w*h||input.size()<20||input.size()>5000||pw<=0||ph<=0)return null;
        var words=new ArrayList<OfficeDocuments.PositionedText>();
        for(var a:input){if(a.text==null||a.text.isBlank())continue;if(!Double.isFinite(a.x+a.y+a.w+a.h)||a.w<=0||a.h<=0||a.x<0||a.y<0||a.x+a.w>w+1||a.y+a.h>h+1)return null;words.add(a);}
        if(words.size()<20)return null;
        var photo=findPicture(p,w,h,words);if(photo==null)return null;
        List<OfficeDocuments.PositionedText> header=new ArrayList<>(),body=new ArrayList<>();
        for(var a:words){if(a.y+a.h<=photo.y)header.add(a);else if(a.y>=photo.y+photo.height)body.add(a);else return null;}
        if(header.size()<4||body.size()<12)return null;
        List<OfficeDocuments.PositionedText> gutterEvidence=new ArrayList<>();
        for(var a:body)if(a.y<h*.94&&a.w<w*.65)gutterEvidence.add(a);
        int[] x=gutters(w,gutterEvidence);int cols=x.length-1;
        List<Band> bands=lines(header);int imageRow=bands.size();bands.add(new Band(photo));bands.addAll(lines(body));
        if(bands.size()>150||ph*photo.height/h>405)return null;
        int[] y=new int[bands.size()+1];y[0]=0;y[y.length-1]=h;
        for(int i=1;i<bands.size();i++){
            Band prev=bands.get(i-1),next=bands.get(i);double boundary=next.image?next.top:prev.image?prev.bottom:(prev.center+next.center)/2;
            y[i]=(int)Math.round(boundary);if(y[i]<=y[i-1]||y[i]>=h)return null;
        }
        List<TableGridV674.Cell> cells=new ArrayList<>();double sx=pw/w,sy=ph/h;
        for(int r=0;r<bands.size();r++){
            Band b=bands.get(r);if(r<=imageRow){
                boolean center=!b.image&&!b.words.isEmpty()&&Math.abs((b.words.stream().mapToDouble(t->t.x).min().orElse(0)+b.words.stream().mapToDouble(t->t.x+t.w).max().orElse(0))/2-w/2.0)<w*.18;
                cells.add(cell(r,0,cols,b.words,sy,center));continue;
            }
            List<List<OfficeDocuments.PositionedText>> groups=new ArrayList<>();for(int k=0;k<cols;k++)groups.add(new ArrayList<>());
            boolean crosses=false;
            for(var t:b.words){int c=0;while(c+1<cols&&t.x+t.w/2>=x[c+1])c++;if(t.x<x[c]-1||t.x+t.w>x[c+1]+1){crosses=true;break;}groups.get(c).add(t);}
            if(crosses){if(b.top<h*.92)return null;cells.add(cell(r,0,cols,b.words,sy,false));}
            else for(int c=0;c<cols;c++)cells.add(cell(r,c,1,groups.get(c),sy,false));
        }
        var grid=new TableGridV674.Grid(x,y,sx,sy,cells,true);
        if(!DocumentEngineV685.preserves(grid,input))return null;
        return new Plan(grid,photo,imageRow);
    }
}
