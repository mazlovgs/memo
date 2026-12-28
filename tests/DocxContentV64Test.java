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
            System.out.println("DocxContentV64 PASS");
        }finally{doc.delete();}
    }
}
