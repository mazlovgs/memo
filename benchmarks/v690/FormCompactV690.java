import java.util.*;
/** Remove redundant open-form column seams only when every row can be
 * reconstructed without losing text, fill differences or existing edge rules.
 * Closed tables and vertical merged cells are deliberately excluded. */
public final class FormCompactV690 {
    private FormCompactV690(){}
    private static TableGridV674.Cell copy(TableGridV674.Cell c,int col,int span){
        var a=new TableGridV674.Cell(c.row,col,c.rows,span);a.text=c.text;a.fill=c.fill;a.family=c.family;a.size=c.size;a.bold=c.bold;a.italic=c.italic;a.align=c.align;a.borders=c.borders;return a;
    }
    private static TableGridV674.Grid one(TableGridV674.Grid g,int seam){
        for(var c:g.cells)if(c.rows!=1)return null;
        TableGridV674.Cell[][] matrix=new TableGridV674.Cell[g.rows()][g.cols()];
        for(var c:g.cells)for(int k=c.col;k<c.col+c.cols;k++)matrix[c.row][k]=c;
        List<TableGridV674.Cell> out=new ArrayList<>();
        for(int r=0;r<g.rows();r++){
            var a=matrix[r][seam-1];var b=matrix[r][seam];
            if(a==null||b==null)return null;
            if(a!=b){
                // No joining two values, no loss of a visible division or fill.
                if(!a.text.isEmpty()&&!b.text.isEmpty()||!a.fill.equals(b.fill)||(a.borders&2)!=0||(b.borders&1)!=0||(a.borders&12)!=(b.borders&12))return null;
            }
            for(int c=0;c<g.cols();){
                var old=matrix[r][c];if(old==null)return null;int end=c+old.cols;
                if(old==a&&a!=b){end=b.col+b.cols;var styled=a.text.isEmpty()?b:a;var merged=copy(styled,c,end-c-1);merged.borders=(a.borders&1)|(b.borders&2)|(a.borders&12);out.add(merged);}
                else if(old!=b||a==b){
                    int start=c-(c>=seam?1:0),span=old.cols-(c<seam&&end>seam?1:0);if(span<1)return null;out.add(copy(old,start,span));
                }
                c=end;
            }
        }
        int[] x=new int[g.x.length-1];System.arraycopy(g.x,0,x,0,seam);System.arraycopy(g.x,seam+1,x,seam,g.x.length-seam-1);
        return new TableGridV674.Grid(x,g.y,g.sx,g.sy,out);
    }
    public static TableGridV674.Grid reduce(TableGridV674.Grid grid,List<OfficeDocuments.PositionedText> words){
        if(grid==null||grid.cols()<2||grid.cols()>60||EngineManagerV688.closed(grid))return grid;
        double placement=EngineManagerV688.placement(grid,words),rules=TospikEngineManagerV686.ruleLength(grid);
        var best=grid;
        for(int i=1;i<best.cols();){
            var next=one(best,i);
            if(next!=null&&DocumentEngineV685.preserves(next,words)&&EngineManagerV688.placement(next,words)+.0001>=placement&&TospikEngineManagerV686.ruleLength(next)+.001>=rules){best=next;}
            else i++;
        }
        return best;
    }
}
