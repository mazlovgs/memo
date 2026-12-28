import java.io.*;
import java.util.*;
import java.util.zip.*;
import java.nio.charset.StandardCharsets;
import javax.xml.parsers.DocumentBuilderFactory;

public class ReverseFormatsV661Test {
    static void check(boolean b,String m){if(!b)throw new AssertionError(m);}
    static String read(File f)throws Exception{return new String(java.nio.file.Files.readAllBytes(f.toPath()),StandardCharsets.UTF_8);}
    public static void main(String[] args)throws Exception{
        File dir=args.length>0?new File(args[0]):java.nio.file.Files.createTempDirectory("tospik661").toFile();
        dir.mkdirs();
        int w=41,h=37;
        int[] pixels=new int[w*h];
        for(int y=0;y<h;y++)for(int x=0;x<w;x++)pixels[y*w+x]=0xff000000|((x*255/(w-1))<<16)|((y*255/(h-1))<<8)|((x+y)%2==0?255:0);
        File gif=new File(dir,"test.gif"),bmp=new File(dir,"test.bmp");
        ReverseFormatsV661.gif(gif,w,h,pixels);ReverseFormatsV661.bmp(bmp,w,h,pixels);
        for(File f:Arrays.asList(gif,bmp)){
            java.awt.image.BufferedImage decoded=javax.imageio.ImageIO.read(f);
            check(decoded!=null&&decoded.getWidth()==w&&decoded.getHeight()==h,"Image decode "+f);
            check((decoded.getRGB(0,0)&0xffffff)==0x0000ff,"Image first pixel");
            check((decoded.getRGB(w-1,h-1)&0xffffff)==0xffffff,"Image last pixel");
        }
        List<String> pages=Arrays.asList("Türkçe & <metin> \"alıntı\"\n=1+1","İkinci sayfa 😀");
        for(String ext:Arrays.asList("txt","csv","md","html","rtf","epub")){
            File f=new File(dir,"test."+ext);ReverseFormatsV661.document(f,ext,"Belge & Test",pages);
            check(f.length()>0,"empty "+ext);
            if(ext.equals("csv"))check(read(f).contains("\"'=1+1\"")&&read(f).contains("\"\"alıntı\"\""),"CSV quoting and cell safety");
            if(ext.equals("html"))check(read(f).contains("&amp; &lt;metin&gt;"),"HTML escapes");
            if(ext.equals("rtf"))check(ConversionRulesV66.rtfText(read(f)).contains("Türkçe"),"RTF Unicode");
            if(ext.equals("epub")){
                try(ZipFile z=new ZipFile(f)){
                    ZipEntry first=z.entries().nextElement();check(first.getName().equals("mimetype")&&first.getMethod()==ZipEntry.STORED,"EPUB mimetype");
                    for(String name:Arrays.asList("META-INF/container.xml","EPUB/package.opf","EPUB/content.xhtml","EPUB/nav.xhtml")){
                        check(z.getEntry(name)!=null,"missing "+name);
                        try(InputStream in=z.getInputStream(z.getEntry(name))){DocumentBuilderFactory.newInstance().newDocumentBuilder().parse(in);}
                    }
                }
                check(ConversionRulesV66.epubText(f,s->s.replaceAll("<[^>]+>","")).contains("İkinci sayfa"),"EPUB round trip");
            }
        }
        System.out.println("V6.6.1 PASS: GIF/BMP decoded, TXT/CSV/MD/HTML/RTF/EPUB exports and XML/Unicode checked");
    }
}
