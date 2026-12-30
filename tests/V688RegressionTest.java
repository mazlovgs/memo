import java.io.*;
import java.util.*;
import java.util.zip.*;
import javax.imageio.ImageIO;
import java.awt.image.BufferedImage;

public class V688RegressionTest {
    static void require(boolean b,String m){if(!b)throw new AssertionError(m);}
    static List<OfficeDocuments.PositionedText> words(File tsv)throws Exception{
        List<OfficeDocuments.PositionedText> words=new ArrayList<>();try(BufferedReader br=new BufferedReader(new FileReader(tsv))){br.readLine();String line;while((line=br.readLine())!=null){String[] s=line.split("\\t",12);if(s.length<12||!s[0].equals("5")||s[11].isBlank())continue;double x=Double.parseDouble(s[6]),y=Double.parseDouble(s[7]),w=Double.parseDouble(s[8]),h=Double.parseDouble(s[9]);words.add(new OfficeDocuments.PositionedText(s[11],x,y,w,h,h*.88,"Arial",false,false));}}return words;
    }
    static void regression(File root,File destination)throws Exception{
        var image=ImageIO.read(new File(root,"registration.png"));int w=image.getWidth(),h=image.getHeight();int[] p=image.getRGB(0,0,w,h,null,0,w);
        for(int psm:new int[]{3,11}){
            var words=words(new File(root,"form-"+psm+".tsv"));var exact=TableGridV674.detect(p,w,h,595,842,words);var base=FormGridV679.compact(TableGridV674.detectForm677(p,w,h,595,842,words));if(base==null)base=FormGridV679.compact(TableGridV674.detectForm678(p,w,h,595,842,words));
            var detail=FormGridV679.compact(TableGridV674.detectForm684(p,w,h,595,842,words,true,true));if(detail==null)detail=FormGridV679.compact(TableGridV674.detectForm683(p,w,h,595,842,words,true));if(detail==null)detail=base;
            var compact=DocumentEngineV685.compact(detail,w,h,595,842,words);var textOnly=DocumentEngineV685.compact(null,w,h,595,842,words);var model=TospikDocumentV688.page("form",w,h,words,TospikDocumentV688.Source.OCR,"fixture");
            var decision=EngineManagerV688.choose(model,exact,base,detail,compact,textOnly);
            require(decision.grid!=null&&decision.grid.cols()<=12&&decision.grid.rows()<=35,"registration form compact grid");
            require(decision.placement>=.97&&DocumentEngineV685.preserves(decision.grid,words),"recognised content and spatial order");
            require(TospikEngineManagerV686.ruleLength(decision.grid)>0,"measured form rules retained");
            File out=new File(destination,"registration-"+psm+".xlsx");OfficeDocuments.xlsxLayout(out,Arrays.asList(decision.grid),Arrays.asList(Collections.emptyList()),false,false);
            require(OfficeDocuments.readXlsx(out).size()==1,"XLSX independent package reopens");
            System.out.printf(Locale.ROOT,"Registration PSM%d: %d x %d; placement %.3f; original recognized text preserved%n",psm,decision.grid.rows(),decision.grid.cols(),decision.placement);
        }
        // Controlled synthetic structural regression, not an OCR accuracy reference.
        var words=Arrays.asList(new OfficeDocuments.PositionedText("A",2,2,7,7,7,"Arial",false,false),new OfficeDocuments.PositionedText("B",62,2,7,7,7,"Arial",false,false),new OfficeDocuments.PositionedText("C",2,22,7,7,7,"Arial",false,false),new OfficeDocuments.PositionedText("D",62,22,7,7,7,"Arial",false,false));
        var cells=new ArrayList<TableGridV674.Cell>();for(int r=0;r<2;r++)for(int c=0;c<2;c++){var v=new TableGridV674.Cell(r,c,1,1);v.text=words.get(r*2+c).text;cells.add(v);}
        var grid=new TableGridV674.Grid(new int[]{0,50,100},new int[]{0,20,40},1,1,cells);var page=TospikDocumentV688.page("closed",100,40,words,TospikDocumentV688.Source.NATIVE_PDF,"PDFBox");
        require(EngineManagerV688.choose(page,grid,null,null,null,null).grid==grid,"closed table unchanged");
        Collections.swap(cells,0,1);String a=cells.get(0).text;cells.get(0).text=cells.get(1).text;cells.get(1).text=a;
        require(DocumentEngineV685.preserves(grid,words)&&EngineManagerV688.placement(grid,words)<1,"wrong cell assignment detected despite identical character frequency");
    }
    static String part(File file,String name)throws Exception{try(ZipFile zip=new ZipFile(file)){var e=zip.getEntry(name);require(e!=null,"missing "+name);try(InputStream in=zip.getInputStream(e)){return new String(in.readAllBytes(),java.nio.charset.StandardCharsets.UTF_8);}}}
    static void rich(File dest)throws Exception{
        var photo=new BufferedImage(120,100,BufferedImage.TYPE_INT_RGB);for(int y=0;y<100;y++)for(int x=0;x<120;x++)photo.setRGB(x,y,0x227763+(x<<8)+y);ImageIO.write(photo,"jpg",new File(dest,"photo.jpg"));
        var t=new TospikDocumentV688.Text("p1-t1","Tospik editable text",new TospikDocumentV688.Box(40,40,300,32),"Arial",20,"145A40",true,false,false,"left",.95,TospikDocumentV688.Source.OCR,"fixture",1);
        var img=new TospikDocumentV688.Media("p1-m1",new TospikDocumentV688.Box(50,130,120,100),"photo.jpg");
        var page=new TospikDocumentV688.Page("p1",595,842,0,Arrays.asList(t),Arrays.asList(img));
        var t2=new TospikDocumentV688.Text("p2-t1","Second page",new TospikDocumentV688.Box(30,40,300,40),"Arial",16,"224466",false,true,false,"left",-1,TospikDocumentV688.Source.NATIVE_PDF,"fixture",1);
        var second=new TospikDocumentV688.Page("p2",842,595,0,Arrays.asList(t2),Collections.emptyList());
        File output=new File(dest,"rich.docx");RichDocxV688.write(output,Arrays.asList(page,second),dest);
        require(part(output,"word/document.xml").contains("<wps:txbx>"),"real editable Word text box");require(part(output,"word/document.xml").contains("<pic:pic>"),"separate photo object");
        var part=OfficeEditorV679.preview(output).get(0);List<?> rich=(List<?>)part.get("richPages");require(rich.size()==2,"actual Word visual model");
        var first=(Map<?,?>)rich.get(0);require(((List<?>)first.get("objects")).size()==2,"actual text / photo objects");
        File modified=new File(dest,"rich-edited.docx");OfficeEditorV679.save(output,modified,Map.of("word/document.xml",Map.of("T1","ChatGPT test – Türkçe ÄÖÜ")));
        require(part(modified,"word/document.xml").contains("ChatGPT test")&&part(modified,RichDocxV688.MODEL).contains("ChatGPT test"),"edit updates actual file and persisted JSON");
        require(!part(output,"word/document.xml").contains("ChatGPT test"),"source unchanged");
        require(OfficeEditorV679.preview(modified).size()==1,"edited preview can reopen");
        // Sparse sheet: write a previously absent cell; reject formulas as edits.
        File sparse=new File(dest,"sparse.xlsx");OfficeDocuments.xlsx(sparse,Arrays.asList(Arrays.asList(Arrays.asList("left"),Arrays.asList("x","y"))),false);
        File filled=new File(dest,"sparse-filled.xlsx");OfficeEditorV679.save(sparse,filled,Map.of("xl/worksheets/sheet1.xml",Map.of("B1","added")));
        require(part(filled,"xl/worksheets/sheet1.xml").contains("added"),"empty cell is truly written");
        // Pixel-based heuristic must not return media proposals overlapping text.
        int[] pixels=new int[400*400];Arrays.fill(pixels,0xffffffff);for(int y=80;y<280;y++)for(int x=80;x<280;x++)pixels[y*400+x]=0xff24765f;
        var regions=PhotoRegionsV688.detect(pixels,400,400,Collections.emptyList());require(!regions.isEmpty(),"independent photo candidate");
        var masked=PhotoRegionsV688.detect(pixels,400,400,Arrays.asList(new TospikDocumentV688.Text("t","label",new TospikDocumentV688.Box(120,130,80,40),"Arial",12,"000000",false,false,false,"left",-1,TospikDocumentV688.Source.OCR,"fixture",1)));
        for(var box:masked)require(!PhotoRegionsV688.overlaps(box,new TospikDocumentV688.Box(120,130,80,40)),"no duplicate text overlay");
    }
    public static void main(String[] args)throws Exception{File dest=new File(args[0]);require(dest.isDirectory()||dest.mkdirs(),"output directory");regression(new File("benchmarks/v688"),dest);rich(dest);System.out.println("V6.8.8 real registration routing, DOCX objects, persisted edit and sparse XLSX PASS");}
}
