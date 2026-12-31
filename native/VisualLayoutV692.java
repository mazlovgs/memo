import java.util.*;
/** General photo/text worksheet planner. Grid boundaries come from image
 * edges and grouped text starts, never every individual word's end.
 * A collision or excessive geometry complexity rejects the entire candidate. */
public final class VisualLayoutV692 {
    public static final class Placement {
        public final TospikDocumentV688.Box box; public final int row,endRow;
        Placement(TospikDocumentV688.Box box,int row,int endRow){this.box=box;this.row=row;this.endRow=endRow;}
    }
    public static final class Plan {
        public final TableGridV674.Grid grid; public final List<Placement> pictures;
        Plan(TableGridV674.Grid grid,List<Placement> pictures){this.grid=grid;this.pictures=pictures;}
    }
    private static int at(int[] a,double v){int i=Arrays.binarySearch(a,(int)Math.floor(v));return i<0?-i-2:Math.min(i,a.length-2);}
    private static final class Run {
        final List<OfficeDocuments.PositionedText> words=new ArrayList<>();double x,right,top,bottom;
        Run(OfficeDocuments.PositionedText t){x=t.x;right=t.x+t.w;top=t.y;bottom=t.y+t.h;words.add(t);}
        void add(OfficeDocuments.PositionedText t){words.add(t);right=Math.max(right,t.x+t.w);top=Math.min(top,t.y);bottom=Math.max(bottom,t.y+t.h);}
    }
    public static Plan detect(int[] pixels,int w,int h,double pw,double ph,List<OfficeDocuments.PositionedText> words){
        if(w<160||h<160||words.size()<4||words.size()>3000||pixels.length!=(long)w*h)return null;
        for(var t:words)if(t.text==null||t.text.isBlank()||!Double.isFinite(t.x+t.y+t.w+t.h)||t.x<0||t.y<0||t.w<=0||t.h<=0||t.x+t.w>w||t.y+t.h>h)return null;
        var model=TospikDocumentV688.page("layout",w,h,words,TospikDocumentV688.Source.LAYOUT_INPUT,"layout");
        var photos=new ArrayList<>(PhotoRegionsV688.detect(pixels,w,h,model.text));
        photos.removeIf(b->b.width*b.height<w*h*.018||b.width<w*.10||b.height<h*.045);
        if(photos.isEmpty()||photos.size()>8||photos.stream().mapToDouble(b->b.width*b.height).sum()<w*h*.075)return null;
        double[] heights=words.stream().mapToDouble(t->t.h).sorted().toArray();double median=heights[heights.length/2];
        var sorted=new ArrayList<>(words);sorted.sort(Comparator.comparingDouble(t->t.y+t.h/2));
        List<List<OfficeDocuments.PositionedText>> lines=new ArrayList<>();
        double center=-1;
        for(var t:sorted){double c=t.y+t.h/2;if(lines.isEmpty()||Math.abs(c-center)>Math.max(3,median*.55)){lines.add(new ArrayList<>());center=c;}lines.get(lines.size()-1).add(t);}
        List<Run> runs=new ArrayList<>();
        TreeSet<Integer> xs=new TreeSet<>(List.of(0,w)),ys=new TreeSet<>(List.of(0,h));
        for(var b:photos){xs.add((int)b.x);xs.add((int)(b.x+b.width));ys.add((int)b.y);ys.add((int)(b.y+b.height));}
        for(var line:lines){
            line.sort(Comparator.comparingDouble(t->t.x));Run run=null;
            for(var t:line){if(run==null||t.x-run.right>Math.max(6,median*1.6)){run=new Run(t);runs.add(run);}else run.add(t);}
            double top=line.stream().mapToDouble(t->t.y).min().orElse(0),bottom=line.stream().mapToDouble(t->t.y+t.h).max().orElse(h);
            ys.add(Math.max(0,(int)Math.floor(top-median*.22)));ys.add(Math.min(h,(int)Math.ceil(bottom+median*.22)));
        }
        // Cluster similar starts; an individual word endpoint is never a column.
        List<Double> starts=new ArrayList<>();for(var r:runs)starts.add(r.x);Collections.sort(starts);
        double prev=-10000;for(double start:starts)if(start-prev>Math.max(median*1.3,w*.045)){int x=(int)Math.floor(start);Integer near=xs.floor(x);if(near==null||x-near>median*.7)xs.add(x);prev=start;}
        if(xs.size()>13||ys.size()>240)return null;
        int[] x=xs.stream().mapToInt(Integer::intValue).toArray(),y=ys.stream().mapToInt(Integer::intValue).toArray();
        boolean[][] media=new boolean[y.length-1][x.length-1],used=new boolean[y.length-1][x.length-1];
        List<Placement> placements=new ArrayList<>();
        for(var b:photos){
            int r=Arrays.binarySearch(y,(int)b.y),end=Arrays.binarySearch(y,(int)(b.y+b.height)),l=Arrays.binarySearch(x,(int)b.x),right=Arrays.binarySearch(x,(int)(b.x+b.width));
            if(r<0||end<=r||l<0||right<=l)return null;
            for(int i=r;i<end;i++)for(int j=l;j<right;j++){if(media[i][j])return null;media[i][j]=true;}
            placements.add(new Placement(b,r,end));
        }
        List<TableGridV674.Cell> cells=new ArrayList<>();
        for(var run:runs){
            int r=at(y,(run.top+run.bottom)/2),c=at(x,run.x),end=at(x,Math.max(run.x,run.right-.01))+1;
            if(r<0||c<0||end<=c)return null;
            for(int j=c;j<end;j++)if(media[r][j]||used[r][j])return null;
            var cell=new TableGridV674.Cell(r,c,1,end-c);
            StringJoiner text=new StringJoiner(" ");for(var t:run.words)text.add(t.text);
            var first=run.words.get(0);cell.text=text.toString();cell.size=Math.max(4,Math.min(96,first.size*ph/h));cell.family=first.family;cell.bold=first.bold;cell.italic=first.italic;cell.borders=0;
            cells.add(cell);for(int j=c;j<end;j++)used[r][j]=true;
        }
        for(int r=0;r<used.length;r++)for(int c=0;c<used[r].length;c++)if(!used[r][c]){var cell=new TableGridV674.Cell(r,c,1,1);cell.borders=0;cells.add(cell);}
        var grid=new TableGridV674.Grid(x,y,pw/w,ph/h,cells,true);
        if(!DocumentEngineV685.preserves(grid,words))return null;
        return new Plan(grid,placements);
    }
}
