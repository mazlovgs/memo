import java.util.*;

/** Reduce accidental OCR word-end columns, without deleting content, form
 * rules or styled boundaries. Closed tables never pass through this method. */
public final class FormGridV679 {
    private FormGridV679(){}
    public static TableGridV674.Grid compact(TableGridV674.Grid g){
        if(g==null)return null;
        final int nr=g.rows(),nc=g.cols();
        if(nr<1||nc<2||nr*nc>16000)return g;
        TableGridV674.Cell[][] map=new TableGridV674.Cell[nr][nc];
        for(TableGridV674.Cell c:g.cells){
            if(c.rows!=1||c.row<0||c.col<0||c.row>=nr||c.col+c.cols>nc)return g;
            for(int j=c.col;j<c.col+c.cols;j++){if(map[c.row][j]!=null)return g;map[c.row][j]=c;}
        }
        boolean[] keep=new boolean[nc+1];keep[0]=keep[nc]=true;
        for(int r=0;r<nr;r++)for(int j=0;j<nc;j++)if(map[r][j]==null)return g;
        for(int j=1;j<nc;j++)for(int r=0;r<nr;r++){
            TableGridV674.Cell a=map[r][j-1],b=map[r][j];
            if(a==b)continue;
            // Keep every real text origin and every visible change of style.
            if(!b.text.isEmpty()||!a.fill.equals(b.fill)||(a.borders&2)!=0||(b.borders&1)!=0||
                (a.borders&12)!=(b.borders&12)){keep[j]=true;break;}
        }
        List<Integer> indices=new ArrayList<>();
        for(int j=0;j<=nc;j++)if(keep[j])indices.add(j);
        int[] x=indices.stream().mapToInt(j->g.x[j]).toArray();
        List<TableGridV674.Cell> result=new ArrayList<>();
        for(int r=0;r<nr;r++){
            int j=0;
            while(j<x.length-1){
                int old=indices.get(j);
                TableGridV674.Cell a=map[r][old];
                int end=j+1;
                // Preserve text spans across retained axes (other rows may need
                // them); combine blank field segments only if equally styled.
                if(!a.text.isEmpty()){
                    if(old!=a.col)return g;
                    while(end<x.length-1&&indices.get(end)<a.col+a.cols)end++;
                }else{
                    while(end<x.length-1){
                        TableGridV674.Cell b=map[r][indices.get(end)];
                        if(!b.text.isEmpty()||!a.fill.equals(b.fill)||(a.borders&12)!=(b.borders&12)||
                            (a.borders&2)!=0||(b.borders&1)!=0)break;
                        end++;
                    }
                }
                int last=indices.get(end)-1;
                for(int k=old;k<=last;k++){
                    TableGridV674.Cell b=map[r][k];
                    if(b!=a&&!b.text.isEmpty())return g;
                    if(!a.fill.equals(b.fill)||(a.borders&12)!=(b.borders&12))return g;
                }
                TableGridV674.Cell c=new TableGridV674.Cell(r,j,1,end-j);
                c.text=a.text;c.family=a.family;c.size=a.size;c.bold=a.bold;c.italic=a.italic;c.align=a.align;
                c.fill=a.fill;c.borders=(a.borders&13)|(map[r][last].borders&2);
                result.add(c);j=end;
            }
        }
        return new TableGridV674.Grid(x,g.y,g.sx,g.sy,result);
    }
}
