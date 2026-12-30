import java.util.*;
public class V686RegressionTest {
    static void check(boolean value){if(!value)throw new AssertionError();}
    static TableGridV674.Grid grid(int cols,int border,String value){
        int[] x=new int[cols+1];for(int i=0;i<=cols;i++)x[i]=i*100/cols;
        List<TableGridV674.Cell> cells=new ArrayList<>();
        for(int i=0;i<cols;i++){var c=new TableGridV674.Cell(0,i,1,1);c.text=i==0?value:"";c.borders=border;cells.add(c);}
        return new TableGridV674.Grid(x,new int[]{0,20},1,1,cells);
    }
    public static void main(String[] args){
        var text=new OfficeDocuments.PositionedText("Name",0,0,20,10,10,"Arial",false,false);
        var words=List.of(text);var detailed=grid(5,8,"Name");var compact=grid(2,8,"Name");
        check(TospikEngineManagerV686.chooseGrid(detailed,compact,words)==compact);
        check(TospikEngineManagerV686.chooseGrid(detailed,grid(2,0,"Name"),words)==detailed);
        check(TospikEngineManagerV686.chooseGrid(detailed,grid(2,8,"Wrong"),words)==detailed);
        check(TospikEngineManagerV686.chooseGrid(null,compact,words)==compact);
        check(TospikEngineManagerV686.needsAlternative(grid(13,0,"Name")));
        check(!TospikEngineManagerV686.needsAlternative(compact));
        check(TospikEngineManagerV686.chooseWords(List.of(new OcrFusionV679.Word(text,95)),List.of()).get(0)==text);
        System.out.println("V686: 7 checks PASS");
    }
}
