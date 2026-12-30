import java.io.*;
import java.util.*;
import java.nio.file.*;
import java.util.zip.*;

public class V679RegressionTest {
    static void require(boolean ok,String msg){if(!ok)throw new AssertionError(msg);}
    static OfficeDocuments.PositionedText region(String text,double x,double y,double w){
        return new OfficeDocuments.PositionedText(text,x,y,w,12,10,"Arial",false,false);
    }
    static OcrFusionV679.Word word(String s,int x,int y,int w,int conf){return new OcrFusionV679.Word(region(s,x,y,w),conf);}
    static String xml(File f,String part)throws Exception{try(ZipFile zip=new ZipFile(f);InputStream in=zip.getInputStream(zip.getEntry(part))){return new String(in.readAllBytes(),java.nio.charset.StandardCharsets.UTF_8);}}
    public static void main(String[] args)throws Exception{
        List<OfficeDocuments.PositionedText> words=OcrFusionV679.merge(Arrays.asList(word("Lidi",10,10,35,45),word("TOTAL",10,50,45,97)),
            Arrays.asList(word("Lidl",10,10,35,96),word("TOTAL?",10,50,45,99),word("3,86",150,50,25,97),word("noise",180,95,20,50)));
        require(words.size()==3&&words.get(0).text.equals("Lidl")&&words.get(1).text.equals("TOTAL"),"OCR fusion");
        require(OcrFusionV679.layout(200,100,words).text.size()==3,"separate columns");
        int[] x={0,10,20,40,60,100},y={0,20,40};List<TableGridV674.Cell> cells=new ArrayList<>();
        for(int r=0;r<2;r++)for(int c=0;c<5;c++){
            if(r==0&&(c==2||c==3))continue;
            TableGridV674.Cell cell=new TableGridV674.Cell(r,c,1,r==0&&c==1?3:1);cell.borders=c==4?8:0;
            if(c==1)cell.text=r==0?"Name":"Address";if(c==3&&r==1)cell.text="City";cells.add(cell);
        }
        TableGridV674.Grid grid=new TableGridV674.Grid(x,y,1,1,cells),comp=FormGridV679.compact(grid);
        require(comp.cols()<grid.cols(),"fewer arbitrary columns");
        require(comp.cells.stream().filter(c->!c.text.isEmpty()).count()==3,"all text remains");
        require(comp.cells.stream().filter(c->(c.borders&8)!=0).count()==2,"field lines retained");
        File dir=Files.createTempDirectory("office679").toFile();
        File src=new File(dir,"sample.xlsx"),target=new File(dir,"edited.xlsx");
        OfficeDocuments.xlsxLayout(src,Collections.singletonList(comp),Collections.singletonList(Collections.emptyList()),false,false);
        List<Map<String,Object>> preview=OfficeEditorV679.preview(src);
        String p="xl/worksheets/sheet1.xml";
        require(preview.size()==1,"sheet available");
        OfficeEditorV679.save(src,target,Collections.singletonMap(p,Collections.singletonMap("B1","New & text")));
        require(xml(target,p).contains("New &amp; text")&&xml(src,p).contains("Name"),"editable copy preserves source");
        require(xml(target,"xl/styles.xml").equals(xml(src,"xl/styles.xml")),"styles unchanged");
        require(xml(target,p).contains("mergeCell"),"merges unchanged");
        File doc=new File(dir,"sample.docx"),out=new File(dir,"edited.docx");
        OfficeDocuments.docx(doc,"Original","Second");
        require(!OfficeEditorV679.preview(doc).isEmpty(),"document preview");
        OfficeEditorV679.save(doc,out,Collections.singletonMap("word/document.xml",Collections.singletonMap("T1","Changed")));
        require(xml(out,"word/document.xml").contains("Changed")&&xml(doc,"word/document.xml").contains("Original"),"docx copy");
        System.out.println("V679 Office grid, OCR and editing PASS");
    }
}
