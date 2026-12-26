import java.io.*;
import java.util.*;
import java.util.zip.*;
import java.nio.charset.StandardCharsets;
import javax.xml.parsers.DocumentBuilderFactory;
public class TextDocumentV45Test {
    static void same(Object a,Object b){if(!Objects.equals(a,b))throw new AssertionError(a+" != "+b);}
    static void check(boolean b){if(!b)throw new AssertionError();}
    static String read(ZipFile zip,String path)throws Exception{
        ZipEntry e=zip.getEntry(path);check(e!=null);
        try(InputStream in=zip.getInputStream(e)){byte[] bytes=in.readAllBytes();
            DocumentBuilderFactory.newInstance().newDocumentBuilder().parse(new ByteArrayInputStream(bytes));
            return new String(bytes,StandardCharsets.UTF_8);}
    }
    public static void main(String[] args)throws Exception{
        same(List.of("abc","def"),TextDocumentV45.wrap("abcdef",3,s->s.length()));
        same(List.of("a bc","","Türk"),TextDocumentV45.wrap("a bc\n\nTürk",4,s->s.length()));
        same(List.of("😀","😀"),TextDocumentV45.wrap("😀😀",1,s->s.codePointCount(0,s.length())));
        String longWord="a".repeat(20000);
        same(longWord,String.join("",TextDocumentV45.wrap(longWord,60,s->s.length())));
        float[] p=TextDocumentV45.pageSize("Letter",true);
        check(p[0]==792&&p[1]==612);
        check(TextDocumentV45.alignment("right",20,50,100)==70);
        File file=File.createTempFile("tospik_v45_",".docx");
        try {
            TextDocumentV45.docx(file,"Türkçe & başlık","Birinci satır\n\nİkinci <satır>","A5",true,36,16,150,"right",0x1565C0,true,true);
            try(ZipFile zip=new ZipFile(file)){
                String xml=read(zip,"word/document.xml");
                check(xml.contains("Türkçe &amp; başlık")&&xml.contains("İkinci &lt;satır&gt;"));
                check(xml.contains("w:val=\"right\"")&&xml.contains("w:orient=\"landscape\"")&&xml.contains("w:val=\"32\""));
                check(xml.contains("w:line=\"360\"")&&xml.contains("w:val=\"1565C0\""));
                check(read(zip,"word/footer1.xml").contains(" PAGE "));
                check(read(zip,"word/_rels/document.xml.rels").contains("footer1.xml"));
                check(read(zip,"[Content_Types].xml").contains("footer+xml"));
            }
            TextDocumentV45.docx(file,"","Düz metin","A4",false,36,12,100,"left",0,false,false);
            try(ZipFile zip=new ZipFile(file)){check(zip.getEntry("word/footer1.xml")==null);check(read(zip,"word/document.xml").contains("Düz metin"));}
        }finally{file.delete();}
        System.out.println("TextDocumentV45Test PASS: Unicode wrapping, long text, page size, alignment, editable DOCX XML, dynamic page footer.");
    }
}
