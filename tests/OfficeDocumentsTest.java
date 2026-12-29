import java.io.*;
import java.util.*;
import java.util.zip.*;
import javax.imageio.ImageIO;
import java.awt.image.BufferedImage;

public class OfficeDocumentsTest {
    static void check(boolean ok,String msg) { if(!ok)throw new AssertionError(msg); }
    public static void main(String[] args)throws Exception{
        File out=new File(args.length==0?"/tmp/tospik-office-output":args[0]);out.mkdirs();
        String title="Türkçe belge: çığ, öşü, İ & < >";
        String body="Birinci satır\n\nİkinci satır\tÖzel & <karakter>\nSon satır";
        File docx=new File(out,"sample.docx");
        OfficeDocuments.docx(docx,title,body);
        try(ZipFile zip=new ZipFile(docx)){
            check(OfficeDocuments.elements(OfficeDocuments.xml(zip,"word/document.xml"),"p").size()==5,"DOCX paragraph count");
            check(OfficeDocuments.allText(OfficeDocuments.xml(zip,"word/document.xml"),"t").contains("Özel & <karakter>"),"DOCX unicode/text");
        }
        List<List<List<String>>> sheets=new ArrayList<>();
        sheets.add(Arrays.asList(Arrays.asList("Ad","Miktar"),Arrays.asList("Çilek","10"),Arrays.asList("İncir","=2+2")));
        sheets.add(Arrays.asList(Arrays.asList("Özet")));
        File xlsx=new File(out,"sample.xlsx");OfficeDocuments.xlsx(xlsx,sheets);
        List<OfficeDocuments.Worksheet> read=OfficeDocuments.readXlsx(xlsx);
        check(read.size()==2&&read.get(0).rows.equals(sheets.get(0)),"XLSX editable cell data");
        check(read.get(0).widths.size()==2&&read.get(0).widths.get(0)>=10,"XLSX read stored column widths");
        var layout=new OfficeDocuments.LayoutPage(600,800,List.of(
            new OfficeDocuments.PositionedText("Heading",40,50,130,20,16,"Arial",true,false),
            new OfficeDocuments.PositionedText("Value",300,50,100,20,14,"Times New Roman",false,true)));
        File positionedDoc=new File(out,"positioned.docx");
        OfficeDocuments.writePdfDocx(positionedDoc,1,true,(i,sink)->sink.positioned(layout));
        try(ZipFile zip=new ZipFile(positionedDoc)){
            var xml=OfficeDocuments.xml(zip,"word/document.xml");
            check(OfficeDocuments.elements(xml,"tab").size()>=2,"positioned editable tab stops");
            check(OfficeDocuments.elements(xml,"b").size()==1&&OfficeDocuments.elements(xml,"i").size()==1,"positioned run style");
        }
        File positionedPpt=new File(out,"positioned.pptx");
        OfficeDocuments.pptxPositioned(positionedPpt,List.of(layout),false);
        try(ZipFile zip=new ZipFile(positionedPpt)){
            var xml=OfficeDocuments.xml(zip,"ppt/slides/slide1.xml");
            check(OfficeDocuments.elements(xml,"sp").size()==2,"positioned editable slide boxes");
            check(OfficeDocuments.elements(xml,"rPr").get(0).getAttribute("b").equals("1"),"positioned slide style");
        }
        check(OfficeDocuments.col(0).equals("A")&&OfficeDocuments.col(26).equals("AA"),"column names");
        File typed=new File(out,"typed.xlsx");
        OfficeDocuments.xlsx(typed,List.of(List.of(List.of("12.50","00123","1234567890123456","=2+2","3,14"))),true);
        try(ZipFile zip=new ZipFile(typed)){
            var xml=OfficeDocuments.xml(zip,"xl/worksheets/sheet1.xml");
            var cells=OfficeDocuments.elements(xml,"c");
            check("n".equals(cells.get(0).getAttribute("t")),"explicit numeric value");
            for(int i=1;i<cells.size();i++)check("inlineStr".equals(cells.get(i).getAttribute("t")),"ambiguous values stay text");
            check(OfficeDocuments.elements(xml,"col").size()==5,"column widths");
            check(OfficeDocuments.elements(xml,"f").isEmpty(),"no inferred formulas");
        }
        File pic1=new File(out,"page1.jpg"),pic2=new File(out,"page2.jpg");
        ImageIO.write(new BufferedImage(220,300,BufferedImage.TYPE_INT_RGB),"jpg",pic1);
        ImageIO.write(new BufferedImage(300,220,BufferedImage.TYPE_INT_RGB),"jpg",pic2);
        File pptx=new File(out,"sample.pptx");
        OfficeDocuments.pptx(pptx,Arrays.asList(pic1,pic2),Arrays.asList(new int[]{220,300},new int[]{300,220}));
        try(ZipFile zip=new ZipFile(pptx)){
            check(OfficeDocuments.elements(OfficeDocuments.xml(zip,"ppt/presentation.xml"),"sldId").size()==2,"PPTX slide count");
            check(zip.getEntry("ppt/media/image2.jpg")!=null,"PPTX image");
            check(OfficeDocuments.relationships(zip,"ppt/slides/slide2.xml").get("rId2").equals("ppt/media/image2.jpg"),"PPTX image relationship");
        }
        // A package larger than the JVM heap verifies that page JPEGs are streamed.
        // The input uses a valid noisy JPEG fixture reused across 80 source pages.
        BufferedImage noise=new BufferedImage(1260,1700,BufferedImage.TYPE_INT_RGB);
        Random random=new Random(412);
        for(int y=0;y<noise.getHeight();y++)for(int x=0;x<noise.getWidth();x++)noise.setRGB(x,y,random.nextInt(0x1000000));
        File bigJpeg=new File(out,"stream-fixture.jpg");
        ImageIO.write(noise,"jpg",bigJpeg);noise.flush();
        final int pages=80;
        File longDocx=new File(out,"streamed-80.docx");
        longDocx.delete();
        OfficeDocuments.writePdfDocx(longDocx,pages,false,(index,sink)->sink.image(stream->{
            try(InputStream in=new FileInputStream(bigJpeg)){byte[] buf=new byte[65536];int n;while((n=in.read(buf))!=-1)stream.write(buf,0,n);}
        }));
        try(ZipFile zip=new ZipFile(longDocx)){
            check(OfficeDocuments.elements(OfficeDocuments.xml(zip,"word/document.xml"),"drawing").size()==pages,"all 80 page drawings");
            check(OfficeDocuments.elements(OfficeDocuments.xml(zip,"word/document.xml"),"pageBreakBefore").size()==pages-1,"page breaks");
            check(OfficeDocuments.elements(OfficeDocuments.xml(zip,"word/document.xml"),"pgSz").size()==1,"explicit A4 page geometry");
            Map<String,String> relationships=OfficeDocuments.relationships(zip,"word/document.xml");
            for(int page=1;page<=pages;page++){
                ZipEntry e=zip.getEntry("word/media/page_"+page+".jpg");
                check(e!=null&&e.getSize()==bigJpeg.length(),"image page "+page);
                check(("word/media/page_"+page+".jpg").equals(relationships.get("rId"+(page+1))),"relationship page "+page);
            }
            try(InputStream in=zip.getInputStream(zip.getEntry("word/media/page_80.jpg"))){
                check(ImageIO.read(in)!=null,"last page JPEG decodes");
            }
        }
        check(longDocx.length()>64L*1024*1024,"stress package exceeds 64 MiB heap");
        File editable=new File(out,"streamed-editable.docx");editable.delete();
        OfficeDocuments.writePdfDocx(editable,30,true,
            (index,sink)->sink.text(Arrays.asList("Sayfa "+(index+1)+" & çığ <metin>")));
        try(ZipFile zip=new ZipFile(editable)){
            check(OfficeDocuments.elements(OfficeDocuments.xml(zip,"word/document.xml"),"br").size()==29,"editable breaks");
            check(OfficeDocuments.allText(OfficeDocuments.xml(zip,"word/document.xml"),"t").contains("Sayfa 30 & çığ <metin>"),"last editable page");
            check(zip.getEntry("word/media/page_1.jpg")==null,"editable has no raster");
        }
        File failed=new File(out,"failed.docx");failed.delete();
        try{
            OfficeDocuments.writePdfDocx(failed,20,true,(index,sink)->{
                if(index==12)throw new IOException("simulated failure");
                sink.text(Collections.singletonList("page "+index));
            });
            throw new AssertionError("producer failure was swallowed");
        }catch(IOException expected){
            check(!failed.exists(),"partial DOCX must not be published");
            File[] leftovers=out.listFiles((dir,name)->name.startsWith("docx_")&&(name.endsWith(".part")||name.endsWith(".xml")));
            check(leftovers!=null&&leftovers.length==0,"temporary XML and ZIP removed");
        }
        System.out.println("Streaming PDF-to-DOCX packaging: 80 image pages, 30 editable pages, failure cleanup; output "+(longDocx.length()/1024/1024)+" MiB.");
        int[] flat={0xffcccccc,0xffcccccc,0xffcccccc,0xffcccccc,0xffcccccc},result=new int[5];
        DocumentEnhancement.sharpenRow(flat,flat,flat,result);
        check(Arrays.equals(flat,result),"flat background unchanged");
        int[] line={0xffeeeeee,0xffeeeeee,0xff777777,0xffeeeeee,0xffeeeeee};
        DocumentEnhancement.sharpenRow(flat,line,flat,result);
        check((result[2]&255)<(line[2]&255),"dark stroke enhanced");
        check((result[2]>>>24)==255,"alpha preserved");
        System.out.println("Office documents and enhancement tests passed.");
    }
}
