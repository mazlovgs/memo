import java.io.*;
import java.util.*;
import java.util.zip.*;
import java.nio.charset.StandardCharsets;

public class V674RegressionTest {
    static void check(boolean yes,String message){if(!yes)throw new AssertionError(message);}
    static void horizontal(int[] p,int w,int y,int x1,int x2){for(int x=x1;x<=x2;x++)p[y*w+x]=0xff000000;}
    static void vertical(int[] p,int w,int x,int y1,int y2){for(int y=y1;y<=y2;y++)p[y*w+x]=0xff000000;}
    static OfficeDocuments.PositionedText f(String s,int x,int y,int w){return new OfficeDocuments.PositionedText(s,x,y,w,12,12,"Arial",true,false);}
    static String zip(File f,String part)throws Exception{try(ZipFile z=new ZipFile(f)){return new String(z.getInputStream(z.getEntry(part)).readAllBytes(),StandardCharsets.UTF_8);}}
    public static void main(String[] args)throws Exception{
        int w=360,h=260;int[] p=new int[w*h];Arrays.fill(p,0xffffffff);
        // Unequal columns, header merged horizontally, last body cell empty.
        for(int y=40;y<90;y++)for(int x=20;x<340;x++)p[y*w+x]=0xffdceee0;
        for(int y:new int[]{40,90,145,220})horizontal(p,w,y,20,340);
        vertical(p,w,20,40,220);vertical(p,w,340,40,220);
        vertical(p,w,125,90,220);vertical(p,w,240,90,220);
        List<OfficeDocuments.PositionedText> words=List.of(f("Inventory",140,55,72), f("Code",30,108,32),f("Name",140,108,40),f("Amount",250,108,52),f("00123",32,165,40),f("12.5",265,165,32));
        TableGridV674.Grid g=TableGridV674.detect(p,w,h,180,130,words);
        check(g!=null,"Grid not detected");
        check(g.cols()==3&&g.rows()==3,"Geometry");
        check(g.cells.size()==7,"Merge geometry");
        check(g.cells.get(0).cols==3&&g.cells.get(0).text.equals("Inventory"),"Header merge and native text");
        check(g.cells.get(0).fill.equals("DCEEE0"),"Fill");
        check(g.cells.stream().anyMatch(c->c.text.isEmpty()),"Empty cell kept");
        List<OfficeDocuments.PositionedText> outside=new ArrayList<>(words);outside.add(f("outside",10,8,50));
        check(TableGridV674.detect(p,w,h,180,130,outside)==null,"Outside text must trigger fallback");
        int[] blank=new int[w*h];Arrays.fill(blank,0xffffffff);
        check(TableGridV674.detect(blank,w,h,180,130,words)==null,"No invented grid");
        File dir=java.nio.file.Files.createTempDirectory("v674").toFile();
        File xlsx=new File(dir,"table.xlsx"),docx=new File(dir,"table.docx");
        OfficeDocuments.xlsxLayout(xlsx,Arrays.asList(g,null),List.of(List.of(),List.of(List.of("fallback"))),true,false);
        String sheet=zip(xlsx,"xl/worksheets/sheet1.xml");
        check(sheet.contains("A1:C1")&&sheet.contains("customHeight")&&sheet.contains("customWidth"),"XLSX layout");
        check(sheet.contains("00123")&&sheet.contains("t=\"inlineStr\""),"Leading zero");
        check(sheet.contains("<v>12.5</v>"),"Numeric value");
        check(zip(xlsx,"xl/styles.xml").contains("FFDCEEE0"),"XLSX styles");
        check(zip(xlsx,"xl/worksheets/sheet2.xml").contains("fallback"),"Fallback retained");
        OfficeDocuments.writePdfDocx(docx,1,true,(i,sink)->sink.table674(g));
        String doc=zip(docx,"word/document.xml");
        check(doc.contains("<w:tblGrid>")&&doc.contains("w:gridSpan w:val=\"3\"")&&doc.contains("Inventory"),"DOCX editable table");
        int[] board=new int[80*40];Arrays.fill(board,0xffeeeeee);
        for(int y=15;y<25;y++)for(int x=20;x<60;x++)board[y*80+x]=0xff1a60b0;
        ScanToneV49.enhance(80,40,"whiteboard",1,0,new ScanToneV49.Rows(){
            public void read(int y,int[] row){System.arraycopy(board,y*80,row,0,80);}
            public void write(int y,int[] row){System.arraycopy(row,0,board,y*80,80);}
        });
        int marker=board[20*80+40];check((marker&255)>((marker>>>16)&255)+30,"Whiteboard retains marker color");
        System.out.println("V674 grid, merged cells, fills, editable XLSX/DOCX and fallback PASS");
        if(args.length>0){
            java.nio.file.Files.copy(xlsx.toPath(),new File(args[0],"table.xlsx").toPath(),java.nio.file.StandardCopyOption.REPLACE_EXISTING);
            java.nio.file.Files.copy(docx.toPath(),new File(args[0],"table.docx").toPath(),java.nio.file.StandardCopyOption.REPLACE_EXISTING);
        }
        xlsx.delete();docx.delete();dir.delete();
    }
}
