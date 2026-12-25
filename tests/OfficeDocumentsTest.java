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
        check(OfficeDocuments.col(0).equals("A")&&OfficeDocuments.col(26).equals("AA"),"column names");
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
