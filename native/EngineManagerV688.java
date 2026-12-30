import java.util.*;
/** Evidence-gated selection for Office layout. No document text logged.
 * A compact candidate must preserve recognised text and cell assignment. */
public final class EngineManagerV688 {
    private EngineManagerV688(){}
    public enum Kind { CLOSED_TABLE, OPEN_FORM, UNRULED }
    public static final class Decision {public final TableGridV674.Grid grid;public final Kind kind;public final String engine;public final double placement;Decision(TableGridV674.Grid grid,Kind kind,String engine,double placement){this.grid=grid;this.kind=kind;this.engine=engine;this.placement=placement;}}
    private static String norm(String text){return text.replaceAll("\\s+","");}
    /** Verify local text, not just character frequency. Center points are checked
     * against cell spans. Native PDF glyphs can be joined without whitespace. */
    public static double placement(TableGridV674.Grid g,List<OfficeDocuments.PositionedText> words){
        if(!DocumentEngineV685.preserves(g,words))return 0;
        TableGridV674.Cell[][] cells=new TableGridV674.Cell[g.rows()][g.cols()];
        for(var c:g.cells)for(int r=c.row;r<c.row+c.rows;r++)for(int k=c.col;k<c.col+c.cols;k++)cells[r][k]=c;
        Map<TableGridV674.Cell,List<OfficeDocuments.PositionedText>> assigned=new IdentityHashMap<>();int count=0;
        for(var w:words){int r=bin(g.y,w.y+w.h*.5),c=bin(g.x,w.x+w.w*.5);if(r>=0&&c>=0&&cells[r][c]!=null){assigned.computeIfAbsent(cells[r][c],k->new ArrayList<>()).add(w);count++;}}
        if(count==0)return 0;
        int matched=0;
        for(var e:assigned.entrySet()){
            var list=e.getValue();list.sort(Comparator.comparingDouble(t->t.y+t.h/2));
            List<List<OfficeDocuments.PositionedText>> lines=new ArrayList<>();
            for(var t:list){if(lines.isEmpty()||Math.abs(lines.get(lines.size()-1).get(0).y+lines.get(lines.size()-1).get(0).h/2-t.y-t.h/2)>Math.max(3,t.h*.55))lines.add(new ArrayList<>());lines.get(lines.size()-1).add(t);}
            StringBuilder expected=new StringBuilder();for(var line:lines){line.sort(Comparator.comparingDouble(t->t.x));for(var t:line)expected.append(norm(t.text));}
            if(expected.toString().equals(norm(e.getKey().text)))matched+=list.size();
        }
        return (double)matched/Math.max(1,words.size());
    }
    private static int bin(int[] edges,double value){int i=Arrays.binarySearch(edges,(int)Math.floor(value));if(i<0)i=-i-2;return i>=0&&i<edges.length-1?i:-1;}
    public static boolean closed(TableGridV674.Grid g){
        if(g==null||g.rows()<2||g.cols()<2)return false;
        int dense=0,vertical=0;for(var c:g.cells){if(Integer.bitCount(c.borders&15)>=3)dense++;if((c.borders&3)==3)vertical++;}
        return dense>=g.cells.size()*.72&&vertical>=g.cells.size()*.65;
    }
    public static boolean acceptClosed(TableGridV674.Grid g,List<OfficeDocuments.PositionedText> words){return valid(g,words)&&closed(g)&&placement(g,words)>=.88;}
    private static boolean valid(TableGridV674.Grid g,List<OfficeDocuments.PositionedText> words){return DocumentEngineV685.preserves(g,words);}
    public static Decision choose(TospikDocumentV688.Page page, TableGridV674.Grid exact,TableGridV674.Grid classic,TableGridV674.Grid detailed,TableGridV674.Grid compact,TableGridV674.Grid textOnly){
        var words=page.positioned();
        if(acceptClosed(exact,words))return new Decision(exact,Kind.CLOSED_TABLE,"ruled",placement(exact,words));
        Kind kind=detailed!=null||classic!=null||exact!=null?Kind.OPEN_FORM:Kind.UNRULED;
        TableGridV674.Grid baseline=valid(detailed,words)?detailed:valid(classic,words)?classic:valid(exact,words)?exact:null;
        List<TableGridV674.Grid> candidates=Arrays.asList(exact,classic,detailed,compact,textOnly);
        String[] engines={"ruled","classic","detailed","compact","text"};
        double best=Double.NEGATIVE_INFINITY; Decision decision=null;
        double border=baseline==null?0:TospikEngineManagerV686.ruleLength(baseline);
        double baselinePlacement=baseline==null?0:placement(baseline,words);
        for(int i=0;i<candidates.size();i++){
            var g=candidates.get(i);if(!valid(g,words))continue;
            double local=placement(g,words),rules=TospikEngineManagerV686.ruleLength(g);
            // Do not discard most measured form lines, or materially downgrade
            // local word order/assignment. Compact must be based on actual geometry.
            if(i>=3&&baseline!=null&&(rules<border*.40||local+0.12<baselinePlacement))continue;
            double ratio=border>0?Math.min(1,rules/border):1;
            double score=local*5+ratio*1.1-Math.log1p(g.cols())*2-Math.log1p(g.rows())*.35;
            if(score>best){best=score;decision=new Decision(g,kind,engines[i],local);}
        }
        return decision==null?new Decision(null,kind,"safe-rows",0):decision;
    }
}
