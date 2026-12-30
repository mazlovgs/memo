import java.util.*;

/** Evidence-based layout routing, with no recognition or content invention.
 * Closed ruled tables bypass this class. Compact mode is a spreadsheet view of
 * open forms; detailed physical geometry remains available in Classic mode. */
public final class DocumentEngineV685 {
    private DocumentEngineV685(){}
    private static final class Group {
        final int row; final OfficeDocuments.PositionedText first;
        double x,right,top,bottom,lastRight; StringBuilder value=new StringBuilder(); int col;
        Group(int row,OfficeDocuments.PositionedText t){this.row=row;first=t;x=t.x;right=t.x+t.w;top=t.y;bottom=t.y+t.h;lastRight=right;value.append(t.text);}
        void append(OfficeDocuments.PositionedText t){
            if(t.x-lastRight>Math.max(1,t.h*.19))value.append(' ');
            value.append(t.text);right=Math.max(right,t.x+t.w);lastRight=t.x+t.w;top=Math.min(top,t.y);bottom=Math.max(bottom,t.y+t.h);
        }
    }
    private static final class Anchor {
        double x; final List<Group> groups=new ArrayList<>();final Set<Integer> rows=new HashSet<>();
        Anchor(Group g){x=g.x;add(g);}
        void add(Group g){groups.add(g);rows.add(g.row);x+=(g.x-x)/groups.size();}
    }
    private static Map<Integer,Integer> letters(Collection<String> texts){
        Map<Integer,Integer> count=new HashMap<>();
        for(String t:texts)if(t!=null)t.codePoints().filter(c->!Character.isWhitespace(c)).forEach(c->count.merge(c,1,Integer::sum));
        return count;
    }
    public static boolean sameText(String source,List<String> output){return letters(Collections.singletonList(source)).equals(letters(output));}
    public static boolean preserves(TableGridV674.Grid grid,List<OfficeDocuments.PositionedText> words){
        if(grid==null||grid.rows()<1||grid.cols()<1)return false;
        List<String> src=new ArrayList<>(),out=new ArrayList<>();
        for(var t:words)src.add(t.text);
        boolean[][] used=new boolean[grid.rows()][grid.cols()];
        for(var c:grid.cells){
            if(c.row<0||c.col<0||c.rows<1||c.cols<1||c.row+c.rows>grid.rows()||c.col+c.cols>grid.cols())return false;
            for(int r=c.row;r<c.row+c.rows;r++)for(int k=c.col;k<c.col+c.cols;k++){if(used[r][k])return false;used[r][k]=true;}
            out.add(c.text);
        }
        for(boolean[] r:used)for(boolean b:r)if(!b)return false;
        return !letters(src).isEmpty()&&letters(src).equals(letters(out));
    }
    /** Never lose recognized content when no reliable grid exists. */
    public static List<List<String>> safeRows(List<OfficeDocuments.PositionedText> words){
        List<String> src=new ArrayList<>();
        List<ConversionRulesV46.Fragment> f=new ArrayList<>();
        for(var t:words){if(t.text==null||t.text.isBlank())continue;src.add(t.text);f.add(new ConversionRulesV46.Fragment(t.text,t.x,t.y+t.h,t.w,t.h));}
        List<List<String>> rows=ConversionRulesV46.table(f);
        List<String> values=new ArrayList<>();for(var r:rows)values.addAll(r);
        if(letters(src).equals(letters(values)))return rows;
        List<List<String>> safe=new ArrayList<>();
        for(String t:src)safe.add(Collections.singletonList(t));
        return safe;
    }
    private static int row(int[] y,double v){int p=Arrays.binarySearch(y,(int)Math.floor(v));if(p<0)p=-p-2;return p;}
    private static TableGridV674.Cell sourceCell(TableGridV674.Grid src,int row,double x){
        if(src==null)return null;
        for(var c:src.cells)if(c.row==row&&x>=src.x[c.col]-1&&x<src.x[c.col+c.cols]+1)return c;
        return null;
    }
    /** For partially ruled forms, take the proven row geometry. If no grid
     * is available, infer baseline rows only when repeated column evidence exists.
     * Text groups are assigned exactly once. No blank cells with fake content. */
    public static TableGridV674.Grid compact(TableGridV674.Grid source,int w,int h,double pw,double ph,List<OfficeDocuments.PositionedText> words){
        if(words.size()<6||words.size()>8000||w<40||h<40||pw<=0||ph<=0)return null;
        List<OfficeDocuments.PositionedText> ordered=new ArrayList<>();
        for(var t:words){if(t.text==null||t.text.isBlank())continue;if(!Double.isFinite(t.x+t.y+t.w+t.h)||t.x<0||t.y<0||t.w<=0||t.h<=0||t.x+t.w>w+2||t.y+t.h>h+2)return null;ordered.add(t);}
        if(ordered.size()<6)return null;
        double[] heights=ordered.stream().mapToDouble(t->t.h).sorted().toArray();
        double median=heights[heights.length/2];
        int[] y;
        if(source!=null)y=source.y;
        else{
            List<Double> centers=new ArrayList<>();
            ordered.sort(Comparator.comparingDouble(t->t.y+t.h/2));
            for(var t:ordered){double c=t.y+t.h/2;if(centers.isEmpty()||c-centers.get(centers.size()-1)>Math.max(3,median*.55))centers.add(c);}
            if(centers.size()<3||centers.size()>300)return null;
            y=new int[centers.size()+1];y[0]=Math.max(0,(int)Math.floor(centers.get(0)-median));
            for(int i=1;i<centers.size();i++)y[i]=(int)Math.round((centers.get(i-1)+centers.get(i))/2);
            y[y.length-1]=Math.min(h,(int)Math.ceil(centers.get(centers.size()-1)+median));
        }
        if(y.length<3||y.length>301)return null;
        List<List<OfficeDocuments.PositionedText>> lines=new ArrayList<>();for(int i=1;i<y.length;i++)lines.add(new ArrayList<>());
        for(var t:ordered){int r=row(y,t.y+t.h/2);if(r<0||r>=lines.size())return null;lines.get(r).add(t);}
        List<Group> groups=new ArrayList<>();
        for(int r=0;r<lines.size();r++){
            var line=lines.get(r);line.sort(Comparator.comparingDouble(t->t.x));
            Group g=null;
            for(var t:line){
                if(g==null||t.x-g.right>Math.max(5,Math.min(median,Math.max(t.h,g.first.h))*1.45)){
                    g=new Group(r,t);groups.add(g);
                }else g.append(t);
            }
        }
        if(groups.size()<4)return null;
        // An anchor is a repeated start position, not a word end or rule endpoint.
        // Never collapse two independent groups in the same row.
        groups.sort(Comparator.comparingDouble(g->g.x));
        List<Anchor> anchors=new ArrayList<>();
        double tol=Math.max(5,median*1.35);
        for(Group g:groups){
            Anchor best=null;double dist=tol;
            for(Anchor a:anchors){double d=Math.abs(a.x-g.x);if(!a.rows.contains(g.row)&&d<=dist){dist=d;best=a;}}
            if(best==null)anchors.add(new Anchor(g));else best.add(g);
        }
        anchors.sort(Comparator.comparingDouble(a->a.x));
        int nc=anchors.size(),nr=lines.size();
        if(nc<2||nc>60||nr*nc>12000)return null;
        if(source==null&&anchors.stream().filter(a->a.groups.size()>=2).count()<2)return null;
        int[] x=new int[nc+1];
        for(int c=0;c<nc;c++){
            x[c]=Math.max(0,(int)Math.floor(anchors.get(c).groups.stream().mapToDouble(g->g.x).min().orElse(0)));
            if(c>0&&x[c]<=x[c-1])return null;
            for(Group g:anchors.get(c).groups)g.col=c;
        }
        x[nc]=Math.min(w,Math.max(x[nc-1]+1,(int)Math.ceil(groups.stream().mapToDouble(g->g.right).max().orElse(w)+median)));
        if(x[nc]<=x[nc-1])return null;
        List<TableGridV674.Cell> cells=new ArrayList<>();
        for(int r=0;r<nr;r++){
            final int rr=r;
            List<Group> rowGroups=new ArrayList<>();for(Group g:groups)if(g.row==rr)rowGroups.add(g);
            rowGroups.sort(Comparator.comparingDouble(g->g.x));
            int last=-1;
            for(int j=0;j<rowGroups.size();j++){
                Group g=rowGroups.get(j);if(g.col<=last)return null;
                int next=j+1<rowGroups.size()?rowGroups.get(j+1).col:nc;
                int end=g.col+1;while(end<next&&x[end]<g.right-median*.20)end++;
                if(end>next)return null;
                var c=new TableGridV674.Cell(r,g.col,1,end-g.col);
                c.text=g.value.toString();c.family=g.first.family;c.size=Math.max(4,Math.min(72,g.first.size*ph/h));c.bold=g.first.bold;c.italic=g.first.italic;c.borders=0;
                var previous=sourceCell(source,r,g.x);
                if(previous!=null){c.fill=previous.fill;c.family=previous.family;c.bold=previous.bold;c.italic=previous.italic;c.size=previous.size;}
                cells.add(c);last=end-1;
            }
        }
        boolean[][] occupied=new boolean[nr][nc];
        for(var c:cells)for(int k=c.col;k<c.col+c.cols;k++)occupied[c.row][k]=true;
        for(int r=0;r<nr;r++)for(int c=0;c<nc;c++)if(!occupied[r][c]){
            var cell=new TableGridV674.Cell(r,c,1,1);cell.borders=0;
            var old=sourceCell(source,r,(x[c]+x[c+1])/2.0);
            if(old!=null){cell.fill=old.fill;}
            if(source!=null){
                double covered=0;
                for(var original:source.cells)if(original.row==r&&original.rows==1&&original.text.isEmpty()&&(original.borders&8)!=0)
                    covered+=Math.max(0,Math.min(x[c+1],source.x[original.col+original.cols])-Math.max(x[c],source.x[original.col]));
                if(covered>=.75*(x[c+1]-x[c]))cell.borders|=8;
            }
            cells.add(cell);
        }
        var grid=new TableGridV674.Grid(x,y,pw/w,ph/h,cells);
        if(!preserves(grid,words))return null;
        return grid;
    }
    /** Choose compact content only when it retains every recognised character
     * and offers genuinely fewer columns. Detailed form is a fallback. */
    public static TableGridV674.Grid choose(TableGridV674.Grid detailed,TableGridV674.Grid compact,List<OfficeDocuments.PositionedText> words){
        boolean d=preserves(detailed,words),c=preserves(compact,words);
        if(c&&(!d||compact.cols()<=detailed.cols()*.80))return compact;
        return d?detailed:c?compact:null;
    }
}
