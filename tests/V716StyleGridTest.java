import java.util.*;
import java.io.*;
public class V716StyleGridTest {
    static void req(boolean b,String m){if(!b)throw new AssertionError(m);}
    static OfficeDocuments.PositionedText word(String s,int x,int y){return new OfficeDocuments.PositionedText(s,x,y,60,24,20,"Arial",false,false);}
    public static void main(String[] args)throws Exception{
        var a=new TableGridV674.Cell(0,0,1,1);a.text="Heading";a.fill="ABCDEF";a.color="123456";a.size=17;a.borders=5;
        var b=new TableGridV674.Cell(1,0,1,1);b.text="Repeat";var c=new TableGridV674.Cell(2,0,1,1);c.text="Repeat";
        var d=new TableGridV674.Cell(3,0,1,1);d.text="Joined words";
        var grid=new TableGridV674.Grid(new int[]{0,100},new int[]{0,30,60,90,120},1,1,List.of(a,b,c,d));
        var words=List.of(word("Heading",5,2),word("Repeat",5,32),word("Repeat",5,62),word("Joined",5,92),word("words",65,92));
        var matches=OfficeStyleGridV716.matches(grid,words,150,130);req(matches.size()==1,"unique exact word only");
        var m=matches.get(0);var t=m.sample;
        m.apply(new TospikDocumentV688.Text(t.id,t.value,t.box,"Times New Roman",t.size,t.color,true,true,false,t.alignment,t.confidence,t.source,t.engine,t.order));
        req(a.family.equals("Times New Roman")&&a.bold&&a.italic&&a.text.equals("Heading")&&a.size==17&&a.fill.equals("ABCDEF")&&a.color.equals("123456")&&a.borders==5,"style only");
        req(!b.bold&&!c.bold&&!d.bold,"ambiguous unchanged");
        req(OfficeStyleGridV716.matches(new TableGridV674.Grid(grid.x,grid.y,1,1,grid.cells,true,true),words,150,130).isEmpty(),"physical form excluded");
        File output=File.createTempFile("style716-",".xlsx");try{OfficeDocuments.xlsxLayout(output,List.of(grid),List.of(Collections.emptyList()),false,false);String styles=V688RegressionTest.part(output,"xl/styles.xml");req(styles.contains("Times New Roman")&&styles.contains("<b/>")&&styles.contains("<i/>"),"OOXML style");req(OfficeDocuments.readXlsx(output).size()==1,"reopen");}finally{output.delete();}
        // Natural sheets may have a multiword OCR label, but only style it
        // when all words match the same cell in the same line.
        var nc=new TableGridV674.Cell(0,0,1,1);nc.text="Joined   words";nc.size=9;nc.indent=2;
        var bad=new TableGridV674.Cell(0,1,1,1);bad.text="Far apart";
        var ng=new TableGridV674.Grid(new int[]{0,150,350},new int[]{0,40},1,1,List.of(nc,bad),true,false,true,0,List.of());
        var nw=List.of(word("Joined",5,2),word("words",65,2),word("Far",155,2),word("apart",280,2));
        var nm=OfficeStyleGridV716.matches(ng,nw,350,40);req(nm.size()==1&&nm.get(0).cell==nc,"natural exact local grouping, distant labels excluded");
        var nt=nm.get(0).sample;nm.get(0).apply(new TospikDocumentV688.Text(nt.id,nt.value,nt.box,"Arial",nt.size,nt.color,true,false,false,nt.alignment,nt.confidence,nt.source,nt.engine,nt.order));
        req(nc.bold&&nc.size==9&&nc.indent==2&&nc.text.equals("Joined   words")&&!bad.bold,"natural style preserves text and geometry");
        System.out.println("V716 style-only grid mapping / ambiguous fallback / physical form / XLSX serialization PASS");
    }
}
