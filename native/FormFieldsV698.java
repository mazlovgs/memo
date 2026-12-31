import java.util.*;
/** A navigation index over real existing editable cells, not Excel form widgets.
 * No document text is duplicated into metadata; labels are cell references. */
public final class FormFieldsV698 {
    private FormFieldsV698(){}
    public static final class Field { private final String ref,labelRef,kind; Field(String ref,String labelRef,String kind){this.ref=ref;this.labelRef=labelRef;this.kind=kind;} public String ref(){return ref;} public String labelRef(){return labelRef;} public String kind(){return kind;} }
    private static double left(TableGridV674.Grid g,TableGridV674.Cell c){return g.x[c.col]*g.sx;}
    private static double right(TableGridV674.Grid g,TableGridV674.Cell c){return g.x[c.col+c.cols]*g.sx;}
    private static double top(TableGridV674.Grid g,TableGridV674.Cell c){return g.y[c.row]*g.sy;}
    private static double bottom(TableGridV674.Grid g,TableGridV674.Cell c){return g.y[c.row+c.rows]*g.sy;}
    private static String ref(TableGridV674.Cell c){return OfficeDocuments.col(c.col)+(c.row+1);}
    private static double mid(double a,double b){return (a+b)/2;}
    public static List<Field> detect(TableGridV674.Grid grid){
        if(grid==null||!grid.physicalFormV697)return List.of();
        var labels=grid.cells.stream().filter(c->!c.text.isBlank()).collect(java.util.stream.Collectors.toList());
        var entries=new ArrayList<TableGridV674.Cell>();double pageWidth=grid.x[grid.cols()]*grid.sx;
        for(var c:grid.cells)if(c.text.isEmpty()&&(c.borders==15||c.borders==8)&&right(grid,c)>left(grid,c))entries.add(c);
        entries.sort(Comparator.comparingInt((TableGridV674.Cell c)->c.row).thenComparingInt(c->c.col));
        List<Field> out=new ArrayList<>();
        for(var c:entries){
            double l=left(grid,c),r=right(grid,c),t=top(grid,c),b=bottom(grid,c),w=r-l,h=b-t;
            if(c.borders==8&&(w<18||w>pageWidth*.72))continue; // page dividers are not input fields
            String kind=c.borders==8?"line":w>=4&&h>=4&&w<=18&&h<=18&&w/h>=.68&&w/h<=1.5?"check":"box";
            TableGridV674.Cell label=null;double best=Double.POSITIVE_INFINITY;
            for(var a:labels){
                double al=left(grid,a),ar=right(grid,a),at=top(grid,a),ab=bottom(grid,a),dy=Math.abs(mid(at,ab)-(kind.equals("line")?b:mid(t,b)));
                double score=Double.POSITIVE_INFINITY;
                if(kind.equals("line")){
                    if(ar<=l+4&&l-ar<pageWidth*.34&&dy<=14)score=dy*4+Math.max(0,l-ar)*.20;
                    // A small caption just above the field can label it.
                    if(ab<=t+2&&t-ab<=14&&Math.min(r,ar)>Math.max(l,al))score=Math.min(score,10+Math.abs(t-ab)*3+Math.abs(al-l)*.2);
                }else{
                    if(al>=r-2&&al-r<=30&&dy<=Math.max(5,h*.65))score=dy*3+Math.max(0,al-r)*.4;
                    if(ar<=l+2&&l-ar<=30&&dy<=Math.max(5,h*.65))score=Math.min(score,4+dy*3+Math.max(0,l-ar)*.4);
                }
                if(score<best){best=score;label=a;}
            }
            // Only confirmed geometry is indexed. A line without nearby text
            // remains editable on the page but is not advertised as a field.
            if(kind.equals("line")&&label==null)continue;
            out.add(new Field(ref(c),label==null?"":ref(label),kind));if(out.size()>=160)break;
        }
        return out;
    }
    public static String marker(TableGridV674.Grid grid){
        StringBuilder out=new StringBuilder("<form version=\"2\">");
        for(var f:detect(grid))out.append("<field ref=\"").append(f.ref()).append("\" label=\"").append(f.labelRef()).append("\" kind=\"").append(f.kind()).append("\"/>");
        return out.append("</form>").toString();
    }
}
