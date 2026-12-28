import java.io.*;
import java.util.*;
import java.util.zip.*;

public class DocxContentV64Test {
    private static void check(boolean value,String label){if(!value)throw new AssertionError(label);}
    public static void main(String[] args)throws Exception{
        File doc=File.createTempFile("tospik64_",".docx");
        try{
            OfficeDocuments.docx(doc,"Örnek & belge","Uzun satır: äöü İŞĞ < > &\nİkinci paragraf");
            try(ZipFile zip=new ZipFile(doc)){
                List<DocxContentV64.Block> blocks=DocxContentV64.read(zip);
                check(blocks.stream().anyMatch(x->x.value.contains("Örnek & belge")),"entity decode");
                check(blocks.stream().anyMatch(x->x.value.contains("äöü İŞĞ < > &")),"unicode text");
            }
            check(doc.delete(),"remove prior fixture");
            OfficeDocuments.writePdfDocx(doc,2,false,(i,sink)->sink.image(600,800,out->out.write(new byte[]{1,2,3})));
            try(ZipFile zip=new ZipFile(doc)){
                List<DocxContentV64.Block> blocks=DocxContentV64.read(zip);
                check(blocks.stream().filter(x->x.kind.equals("image")).count()==2,"ordered embedded images");
                check(blocks.stream().filter(x->x.kind.equals("page")).count()==1,"page break");
            }
            try(ZipOutputStream zip=new ZipOutputStream(new FileOutputStream(doc))){
                zip.putNextEntry(new ZipEntry("word/document.xml"));
                String xml="<w:document xmlns:w=\"http://schemas.openxmlformats.org/wordprocessingml/2006/main\"><w:body>"
                    +"<w:p><w:pPr><w:pageBreakBefore w:val=\"0\"/></w:pPr><w:r><w:t>visible</w:t><w:cr/><w:t>line</w:t><w:noBreakHyphen/><w:t>word</w:t></w:r><w:del><w:r><w:t>deleted</w:t></w:r></w:del></w:p>"
                    +"<w:p><w:pPr><w:pageBreakBefore/></w:pPr><w:r><w:t>next</w:t></w:r></w:p></w:body></w:document>";
                zip.write(xml.getBytes(java.nio.charset.StandardCharsets.UTF_8));zip.closeEntry();
            }
            try(ZipFile zip=new ZipFile(doc)){
                List<DocxContentV64.Block> blocks=DocxContentV64.read(zip);
                check(blocks.stream().filter(x->x.kind.equals("page")).count()==1,"explicit off page break");
                check(blocks.get(0).value.equals("visible\nline\u2011word"),"line break, no-break hyphen and deleted text");
            }
            System.out.println("DocxContentV64 PASS");
        }finally{doc.delete();}
    }
}
