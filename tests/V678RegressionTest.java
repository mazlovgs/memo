import java.util.*;
import java.io.*;
import java.util.zip.*;

public class V678RegressionTest {
    static void require(boolean value,String label){if(!value)throw new AssertionError(label);}
    static String part(File file,String name)throws Exception{
        try(ZipFile zip=new ZipFile(file)){return new String(zip.getInputStream(zip.getEntry(name)).readAllBytes(),java.nio.charset.StandardCharsets.UTF_8);}
    }
    public static void main(String[] args)throws Exception{
        int w=600,h=800;
        int[] pixels=new int[w*h];Arrays.fill(pixels,0xffffffff);
        // Faint gray form lines and a light gray shaded header.
        for(int y=15;y<70;y++)Arrays.fill(pixels,y*w+20,y*w+580,0xffdddddd);
        List<OfficeDocuments.PositionedText> words=new ArrayList<>();
        for(int i=0;i<5;i++){
            int y=100+70*i;
            words.add(new OfficeDocuments.PositionedText("Label "+i,40,y,70,18,16,"Arial",i==0,false));
            for(int x=180;x<520;x++)pixels[(y+20)*w+x]=0xffd0d0d0;
        }
        require(TableGridV674.detectForm677(pixels,w,h,w,h,words)==null,"weak rules missed by old detector");
        var form=TableGridV674.detectForm678(pixels,w,h,w,h,words);
        require(form!=null,"contrast rules found");
        require(form.cells.stream().filter(c->!c.text.isEmpty()).count()==5,"all labels retained");
        require(form.cells.stream().anyMatch(c->c.text.isEmpty()&&c.borders==8),"blank writable underline retained");
        File path=File.createTempFile("form678-",".xlsx"),doc=File.createTempFile("form678-",".docx");doc.delete();
        try{
            OfficeDocuments.xlsxLayout(path,List.of(form),List.of(List.of()),false,false);
            require(part(path,"xl/worksheets/sheet1.xml").contains("Label 4"),"XLSX label");
            OfficeDocuments.writePdfDocx(doc,1,true,(index,sink)->sink.table674(form));
            require(part(doc,"word/document.xml").contains("Label 4"),"DOCX label");
        }finally{path.delete();doc.delete();}
        Arrays.fill(pixels,0xffffffff);
        require(TableGridV674.detectForm678(pixels,w,h,w,h,words)==null,"no invented lines");
        int[] faint=new int[10000];Arrays.fill(faint,0xffd8d8d8);
        Arrays.fill(faint,100,200,0xffa0a0a0);
        require(OcrContrastV678.enhance(faint),"faint image enhanced");
        require((faint[150]&255)==0&&(faint[400]&255)==255,"contrast mapped");
        Arrays.fill(faint,0xffcccccc);
        require(!OcrContrastV678.enhance(faint),"uniform image rejected");
        require(faint[0]==0xffcccccc,"blank image untouched");
        System.out.println("V678 pale forms, editable Office outputs and OCR contrast PASS");
    }
}
