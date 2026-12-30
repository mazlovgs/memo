import java.nio.file.*;
import java.util.*;
public class V681RegressionTest {
    static void require(boolean v,String m){if(!v)throw new AssertionError(m);}
    static OfficeDocuments.PositionedText word(String s,double x,double y,double w,double h){return new OfficeDocuments.PositionedText(s,x,y,w,h,12,"Arial",false,false);}
    static LearnedGridV681.Box b(int k,double l,double t,double r,double bottom){return new LearnedGridV681.Box(k,.97,l,t,r,bottom);}
    public static void main(String[] args)throws Exception{
        int[] pixels=new int[800*400];Arrays.fill(pixels,0xffffffff);
        List<LearnedGridV681.Box> boxes=new ArrayList<>(Arrays.asList(b(0,20,20,780,380),b(1,20,20,270,380),b(1,270,20,520,380),b(1,520,20,780,380),
            b(2,20,20,780,100),b(2,20,100,780,180),b(2,20,180,780,280),b(2,20,280,780,380),b(5,20,20,520,100)));
        List<OfficeDocuments.PositionedText> words=new ArrayList<>(Arrays.asList(word("Merged",25,30,440,20),word("C",545,30,30,20),word("A2",30,120,40,20),word("B2",300,120,40,20),word("C2",550,120,40,20)));
        TableGridV674.Grid g=LearnedGridV681.build(pixels,800,400,800,400,boxes,words);
        require(g!=null&&g.rows()==4&&g.cols()==3,"learned axes");
        require(g.cells.get(0).cols==2&&g.cells.get(0).text.equals("Merged"),"learned spanning cell");
        require(g.cells.stream().allMatch(c->c.borders==0),"no invented borders");
        words.add(word("Outside",5,0,50,10));
        require(LearnedGridV681.build(pixels,800,400,800,400,boxes,words)==null,"no text dropped");
        words.remove(words.size()-1);
        boxes.add(b(0,22,22,300,380));
        require(LearnedGridV681.build(pixels,800,400,800,400,boxes,words)==null,"ambiguous multiple tables rejected");
        if(args.length>0){
            boxes.clear();words.clear();
            for(String line:Files.readAllLines(Path.of(args[0]))){
                String[] r=line.split("\\t");
                if(r[0].equals("B"))boxes.add(new LearnedGridV681.Box(Integer.parseInt(r[1]),Double.parseDouble(r[2]),Double.parseDouble(r[3]),Double.parseDouble(r[4]),Double.parseDouble(r[5]),Double.parseDouble(r[6])));
                else words.add(word(r[1],Double.parseDouble(r[2]),Double.parseDouble(r[3]),Double.parseDouble(r[4]),Double.parseDouble(r[5])));
            }
            g=LearnedGridV681.build(pixels,800,400,800,400,boxes,words);
            require(g!=null&&g.rows()==5&&g.cols()==3,"real ONNX output reconstructs borderless table");
            require(g.cells.stream().filter(c->!c.text.isEmpty()).count()==15,"all real fixture cells preserved");
            require(g.cells.get(0).text.equals("Product")&&g.cells.get(14).text.equals("4.90"),"real OCR-positioned cells correct");
            if(args.length>3){
                java.io.File docx=new java.io.File(args[3]);
                final TableGridV674.Grid actual=g;
                OfficeDocuments.writePdfDocx(docx,1,true,(index,sink)->sink.table674(actual));
                try(java.util.zip.ZipFile zip=new java.util.zip.ZipFile(docx)){
                    org.w3c.dom.Document document=OfficeDocuments.xml(zip,"word/document.xml");
                    require(document.getElementsByTagNameNS("http://schemas.openxmlformats.org/wordprocessingml/2006/main","tc").getLength()==15,"all native Word cells");
                }
            }
            if(args.length>2){
                java.io.File ppt=new java.io.File(args[2]);
                OfficeDocuments.pptxPositioned(ppt,Collections.singletonList(new OfficeDocuments.LayoutPage(800,400,words,g)),true);
                try(java.util.zip.ZipFile zip=new java.util.zip.ZipFile(ppt)){
                    org.w3c.dom.Document slide=OfficeDocuments.xml(zip,"ppt/slides/slide1.xml");
                    require(slide.getElementsByTagNameNS("http://schemas.openxmlformats.org/drawingml/2006/main","tbl").getLength()==1,"native PPT table");
                    require(slide.getElementsByTagNameNS("http://schemas.openxmlformats.org/drawingml/2006/main","tc").getLength()==15,"all native PPT cells");
                }
            }
            if(args.length>1){
                java.io.File out=new java.io.File(args[1]);
                OfficeDocuments.xlsxLayout(out,Collections.singletonList(g),Collections.singletonList(Collections.emptyList()),true,false);
                require(out.length()>100,"real XLSX produced");
                try(java.util.zip.ZipFile zip=new java.util.zip.ZipFile(out)){
                    String sheet=new String(zip.getInputStream(zip.getEntry("xl/worksheets/sheet1.xml")).readAllBytes(),java.nio.charset.StandardCharsets.UTF_8);
                    require(sheet.contains("Product")&&sheet.contains("4.9"),"XLSX cells present");
                }
            }
        }
        System.out.println("V681 learned table regression PASS");
    }
}
