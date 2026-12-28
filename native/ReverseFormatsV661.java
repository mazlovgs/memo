import java.io.*;
import java.util.*;
import java.util.zip.*;
import java.nio.charset.StandardCharsets;

/** Offline exports with real file encodings; layout conversion is explicitly text or raster. */
public final class ReverseFormatsV661 {
    private static void le(OutputStream o,int v,int bytes)throws IOException{
        for(int i=0;i<bytes;i++)o.write(v >>> (i*8)&255);
    }
    private static void dimensions(int w,int h,int[] argb){
        if(w<=0||h<=0||w>3000||h>3000||argb.length!=(long)w*h)throw new IllegalArgumentException("Invalid image dimensions");
    }
    public static void bmp(File f,int w,int h,int[] argb)throws IOException{
        dimensions(w,h,argb);
        int row=(w*3+3)&~3;
        try(OutputStream o=new BufferedOutputStream(new FileOutputStream(f))){
            o.write('B');o.write('M');le(o,54+row*h,4);le(o,0,4);le(o,54,4);
            le(o,40,4);le(o,w,4);le(o,h,4);le(o,1,2);le(o,24,2);
            le(o,0,4);le(o,row*h,4);le(o,2835,4);le(o,2835,4);le(o,0,4);le(o,0,4);
            byte[] line=new byte[row];
            for(int y=h-1;y>=0;y--){
                for(int x=0;x<w;x++){int c=argb[y*w+x];line[x*3]=(byte)c;line[x*3+1]=(byte)(c>>>8);line[x*3+2]=(byte)(c>>>16);}
                o.write(line);
            }
        }
    }
    // GIF89a, 256-color RGB332 palette; clear LZW dictionary before 9-bit width can grow.
    private static final class GifBits{
        final OutputStream o;final byte[] block=new byte[255];int n,acc,bits;
        GifBits(OutputStream o){this.o=o;}
        void byteOut(int v)throws IOException{block[n++]=(byte)v;if(n==255)flush();}
        void flush()throws IOException{if(n>0){o.write(n);o.write(block,0,n);n=0;}}
        void code(int v)throws IOException{acc|=v<<bits;bits+=9;while(bits>=8){byteOut(acc&255);acc>>>=8;bits-=8;}}
        void finish()throws IOException{if(bits>0)byteOut(acc&255);flush();o.write(0);}
    }
    public static void gif(File f,int w,int h,int[] argb)throws IOException{
        dimensions(w,h,argb);
        try(OutputStream o=new BufferedOutputStream(new FileOutputStream(f))){
            o.write("GIF89a".getBytes(StandardCharsets.US_ASCII));le(o,w,2);le(o,h,2);
            o.write(0xf7);o.write(0);o.write(0);
            for(int i=0;i<256;i++){o.write(((i>>5)&7)*255/7);o.write(((i>>2)&7)*255/7);o.write((i&3)*255/3);}
            o.write(0x2c);le(o,0,2);le(o,0,2);le(o,w,2);le(o,h,2);o.write(0);o.write(8);
            GifBits b=new GifBits(o);b.code(256);int count=0;
            for(int c:argb){if(count==240){b.code(256);count=0;}b.code(((c>>>16)&0xe0)|((c>>>11)&0x1c)|((c>>>6)&3));count++;}
            b.code(257);b.finish();o.write(0x3b);
        }
    }
    public static String xml(String s){
        StringBuilder b=new StringBuilder();
        for(int i=0;i<s.length();i++){
            int cp=s.codePointAt(i);if(Character.charCount(cp)==2)i++;
            if(cp==38)b.append("&amp;");else if(cp==60)b.append("&lt;");else if(cp==62)b.append("&gt;");else if(cp==34)b.append("&quot;");
            else if(cp==9||cp==10||cp==13||(cp>=32&&cp<=0xd7ff)||(cp>=0xe000&&cp<=0xfffd)||(cp>=0x10000&&cp<=0x10ffff))b.appendCodePoint(cp);
        }return b.toString();
    }
    static String csv(String s){
        String t=s.trim();if(!t.isEmpty()&&"=+-@".indexOf(t.charAt(0))>=0)s="'"+s;
        if(s.startsWith("\t")||s.startsWith("\r"))s="'"+s;
        return "\""+s.replace("\"","\"\"")+"\"";
    }
    static String rtf(String s){
        StringBuilder b=new StringBuilder();
        for(char c:s.toCharArray()){
            if(c=='\\'||c=='{'||c=='}')b.append('\\').append(c);
            else if(c=='\n')b.append("\\par\n");else if(c=='\t')b.append("\\tab ");
            else if(c>=32&&c<127)b.append(c);else if(c>=32)b.append("\\u").append((short)c).append('?');
        }return b.toString();
    }
    private static String md(String s){
        StringBuilder b=new StringBuilder();
        for(char c:s.toCharArray()){if("\\`*_{}[]<>()#+-.!|~&".indexOf(c)>=0)b.append('\\');b.append(c);}return b.toString();
    }
    private static String sections(List<String> pages){
        StringBuilder b=new StringBuilder();
        for(int i=0;i<pages.size();i++)b.append("<section id=\"page-").append(i+1).append("\"><h2>Page ").append(i+1).append("</h2><pre style=\"white-space:pre-wrap\">").append(xml(pages.get(i))).append("</pre></section>");
        return b.toString();
    }
    public static void document(File file,String format,String title,List<String> pages)throws IOException{
        if(pages.isEmpty())throw new IllegalArgumentException("No pages");
        if("epub".equals(format)){epub(file,title,pages);return;}
        try(Writer w=new BufferedWriter(new OutputStreamWriter(new FileOutputStream(file),StandardCharsets.UTF_8))){
            switch(format){
                case "txt":for(int i=0;i<pages.size();i++){if(i>0)w.write("\n\f\n");w.write(pages.get(i));}break;
                case "md":w.write("# "+md(title)+"\n\n");for(int i=0;i<pages.size();i++)w.write("## Page "+(i+1)+"\n\n"+md(pages.get(i))+"\n\n");break;
                case "csv":w.write("\uFEFFpage,line,text\r\n");for(int i=0;i<pages.size();i++){String[] lines=pages.get(i).split("\\r?\\n",-1);for(int j=0;j<lines.length;j++)w.write((i+1)+","+(j+1)+","+csv(lines[j])+"\r\n");}break;
                case "html":w.write("<!doctype html><html lang=\"und\"><head><meta charset=\"utf-8\"><title>"+xml(title)+"</title></head><body>"+sections(pages)+"</body></html>");break;
                case "rtf":w.write("{\\rtf1\\ansi\\uc1\\deff0{\\fonttbl{\\f0 Arial;}}\\f0\\fs24 ");for(int i=0;i<pages.size();i++){if(i>0)w.write("\\page\n");w.write(rtf(pages.get(i)));}w.write("}");break;
                default:throw new IllegalArgumentException("Unsupported format");
            }
        }
    }
    private static void entry(ZipOutputStream z,String name,String text)throws IOException{
        z.putNextEntry(new ZipEntry(name));z.write(text.getBytes(StandardCharsets.UTF_8));z.closeEntry();
    }
    private static void epub(File file,String title,List<String> pages)throws IOException{
        String id="urn:uuid:"+UUID.randomUUID();
        java.text.SimpleDateFormat date=new java.text.SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss'Z'",Locale.ROOT);date.setTimeZone(TimeZone.getTimeZone("UTC"));
        try(ZipOutputStream z=new ZipOutputStream(new BufferedOutputStream(new FileOutputStream(file)))){
            byte[] mime="application/epub+zip".getBytes(StandardCharsets.US_ASCII);CRC32 crc=new CRC32();crc.update(mime);
            ZipEntry m=new ZipEntry("mimetype");m.setMethod(ZipEntry.STORED);m.setSize(mime.length);m.setCompressedSize(mime.length);m.setCrc(crc.getValue());z.putNextEntry(m);z.write(mime);z.closeEntry();
            entry(z,"META-INF/container.xml","<?xml version=\"1.0\"?><container version=\"1.0\" xmlns=\"urn:oasis:names:tc:opendocument:xmlns:container\"><rootfiles><rootfile full-path=\"EPUB/package.opf\" media-type=\"application/oebps-package+xml\"/></rootfiles></container>");
            entry(z,"EPUB/package.opf","<?xml version=\"1.0\"?><package xmlns=\"http://www.idpf.org/2007/opf\" version=\"3.0\" unique-identifier=\"id\"><metadata xmlns:dc=\"http://purl.org/dc/elements/1.1/\"><dc:identifier id=\"id\">"+id+"</dc:identifier><dc:title>"+xml(title)+"</dc:title><dc:language>und</dc:language><meta property=\"dcterms:modified\">"+date.format(new Date())+"</meta></metadata><manifest><item id=\"content\" href=\"content.xhtml\" media-type=\"application/xhtml+xml\"/><item id=\"nav\" href=\"nav.xhtml\" media-type=\"application/xhtml+xml\" properties=\"nav\"/></manifest><spine><itemref idref=\"content\"/></spine></package>");
            String head="<?xml version=\"1.0\"?><html xmlns=\"http://www.w3.org/1999/xhtml\" xmlns:epub=\"http://www.idpf.org/2007/ops\"><head><title>"+xml(title)+"</title></head><body>";
            entry(z,"EPUB/content.xhtml",head+sections(pages)+"</body></html>");
            StringBuilder nav=new StringBuilder(head+"<nav epub:type=\"toc\" id=\"toc\"><h1>Contents</h1><ol>");
            for(int i=0;i<pages.size();i++)nav.append("<li><a href=\"content.xhtml#page-").append(i+1).append("\">Page ").append(i+1).append("</a></li>");
            entry(z,"EPUB/nav.xhtml",nav+"</ol></nav></body></html>");
        }
    }
}
