import java.io.*;
import java.util.zip.*;
import java.nio.charset.StandardCharsets;

public class ConversionRulesV66Test {
    static void entry(ZipOutputStream z,String name,String value)throws Exception{
        z.putNextEntry(new ZipEntry(name));z.write(value.getBytes(StandardCharsets.UTF_8));z.closeEntry();
    }
    static void check(boolean b,String message){if(!b)throw new AssertionError(message);}
    public static void main(String[] args)throws Exception{
        String r=ConversionRulesV66.rtfText("{\\rtf1\\ansi{\\fonttbl{\\f0 Arial;}} Merhaba\\par \\u231?\\'e9}");
        check(r.equals("Merhaba\nçé"),"RTF text and Unicode: "+r);
        File f=File.createTempFile("tospik-epub",".epub");
        try{
            try(ZipOutputStream z=new ZipOutputStream(new FileOutputStream(f))){
                entry(z,"META-INF/container.xml","<container><rootfiles><rootfile full-path='OPS/book.opf'/></rootfiles></container>");
                entry(z,"OPS/book.opf","<package><manifest><item id='a' href='a.xhtml' media-type='application/xhtml+xml'/><item id='b' href='b.xhtml' media-type='application/xhtml+xml'/></manifest><spine><itemref idref='b'/><itemref idref='a'/></spine></package>");
                entry(z,"OPS/a.xhtml","<p>First</p>");entry(z,"OPS/b.xhtml","<p>Second</p>");
            }
            String t=ConversionRulesV66.epubText(f,s->s.replaceAll("<[^>]+>",""));
            check(t.indexOf("Second")==0&&t.indexOf("First")>0,"EPUB spine order");
            try(ZipOutputStream z=new ZipOutputStream(new FileOutputStream(f))){
                entry(z,"META-INF/container.xml","<!DOCTYPE a [<!ENTITY x SYSTEM 'file:///etc/passwd'>]><a>&x;</a>");
            }
            boolean blocked=false;try{ConversionRulesV66.epubText(f,s->s);}catch(Exception e){blocked=true;}
            check(blocked,"external XML blocked");
        }finally{f.delete();}
        System.out.println("V6.6 PASS: RTF, EPUB spine and XML safety");
    }
}
