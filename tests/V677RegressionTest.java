import java.util.*;
import java.io.*;
import java.util.zip.*;
public class V677RegressionTest {
    static void require(boolean v,String m){if(!v)throw new AssertionError(m);}
    static String part(File file,String name)throws Exception{
        try(ZipFile zip=new ZipFile(file)){return new String(zip.getInputStream(zip.getEntry(name)).readAllBytes(),java.nio.charset.StandardCharsets.UTF_8);}
    }
    public static void main(String[] args)throws Exception{
        int w=600,h=800;
        int[] pixels=new int[w*h];Arrays.fill(pixels,0xffffffff);
        List<OfficeDocuments.PositionedText> words=new ArrayList<>();
        for(int i=0;i<5;i++){
            int y=100+70*i;
            words.add(new OfficeDocuments.PositionedText("Label "+i,40,y,70,18,16,"Arial",i==0,false));
            for(int x=180;x<520;x++)pixels[(y+20)*w+x]=0xffaaaaaa;
        }
        require(TableGridV674.detect(pixels,w,h,600,800,words)==null,"not a closed table");
        var form=TableGridV674.detectForm677(pixels,w,h,600,800,words);
        require(form!=null,"sparse form detected");
        require(form.cells.stream().filter(c->!c.text.isEmpty()).count()==5,"all labels retained");
        require(form.cells.stream().anyMatch(c->c.text.isEmpty()&&c.borders==8),"blank writable underline retained");
        require(form.cells.stream().anyMatch(c->c.borders==0),"no invented full grid");
        File path=File.createTempFile("form677-",".xlsx"),doc=File.createTempFile("form677-",".docx");doc.delete();
        try{
            OfficeDocuments.xlsxLayout(path,List.of(form),List.of(List.of()),false,false);
            String sheet=part(path,"xl/worksheets/sheet1.xml");
            require(sheet.contains("Label 4")&&sheet.contains("customHeight")&&sheet.contains("customWidth"),"spreadsheet geometry");
            require(part(path,"xl/styles.xml").contains("borderId=\"8\""),"underline style");
            OfficeDocuments.writePdfDocx(doc,1,true,(index,sink)->sink.table674(form));
            String xml=part(doc,"word/document.xml");
            require(xml.contains("Label 4")&&xml.contains("w:tcBorders")&&xml.contains("w:val=\"nil\""),"word sparse borders");
        }finally{path.delete();doc.delete();}
        Arrays.fill(pixels,0xffffffff);
        require(TableGridV674.detectForm677(pixels,w,h,600,800,words)==null,"no lines: ordinary text fallback");
        System.out.println("V677 sparse form regression PASS");
    }
}
