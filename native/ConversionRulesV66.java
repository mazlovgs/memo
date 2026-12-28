import java.io.*;
import java.util.*;
import java.util.zip.*;
import java.nio.charset.StandardCharsets;
import javax.xml.parsers.DocumentBuilderFactory;
import org.w3c.dom.*;

/** Bounded, offline text-only conversions; no script or external resource resolution. */
public final class ConversionRulesV66 {
    public interface HtmlText { String read(String html); }
    private static byte[] read(ZipFile zip,String path,int cap)throws IOException{
        ZipEntry e=zip.getEntry(path);
        if(e==null||e.isDirectory()||e.getSize()>cap)throw new IOException("EPUB entry missing or too large");
        try(InputStream in=zip.getInputStream(e);ByteArrayOutputStream out=new ByteArrayOutputStream()){
            byte[] buf=new byte[8192];int n;while((n=in.read(buf))!=-1){if(out.size()+n>cap)throw new IOException("EPUB entry too large");out.write(buf,0,n);}return out.toByteArray();
        }
    }
    private static Document xml(ZipFile zip,String path)throws Exception{
        byte[] bytes=read(zip,path,2*1024*1024);
        String raw=new String(bytes,StandardCharsets.UTF_8);
        if(raw.indexOf(0)>=0||raw.toUpperCase(Locale.ROOT).contains("<!DOCTYPE")||raw.toUpperCase(Locale.ROOT).contains("<!ENTITY"))throw new IOException("External XML forbidden");
        DocumentBuilderFactory f=DocumentBuilderFactory.newInstance();f.setNamespaceAware(true);
        try{f.setFeature("http://apache.org/xml/features/disallow-doctype-decl",true);}catch(Exception ignored){}
        javax.xml.parsers.DocumentBuilder builder=f.newDocumentBuilder();
        builder.setEntityResolver((publicId,systemId)->{throw new org.xml.sax.SAXException("External entity blocked");});
        return builder.parse(new ByteArrayInputStream(bytes));
    }
    private static String resolve(String base,String relative)throws Exception{
        java.net.URI uri=new java.net.URI(relative);
        if(uri.isAbsolute()||uri.getRawAuthority()!=null||uri.getRawQuery()!=null)throw new IOException("External EPUB resource");
        String path=uri.getPath();if(path==null||path.startsWith("/")||path.indexOf('\\')>=0)throw new IOException("Invalid EPUB path");
        Deque<String> parts=new ArrayDeque<>();
        for(String part:(base+path).split("/")){if(part.isEmpty()||part.equals("."))continue;if(part.equals("..")){if(parts.isEmpty())throw new IOException("Invalid EPUB path");parts.removeLast();}else parts.addLast(part);}
        return String.join("/",parts);
    }
    public static String epubText(File file,HtmlText html)throws Exception{
        try(ZipFile zip=new ZipFile(file)){
            Document container=xml(zip,"META-INF/container.xml");
            NodeList roots=container.getElementsByTagNameNS("*","rootfile");
            if(roots.getLength()==0)throw new IOException("EPUB manifest missing");
            String opf=resolve("",((Element)roots.item(0)).getAttribute("full-path"));
            String base=opf.contains("/")?opf.substring(0,opf.lastIndexOf('/')+1):"";
            Document book=xml(zip,opf);Map<String,String> manifest=new HashMap<>();
            NodeList items=book.getElementsByTagNameNS("*","item");
            for(int i=0;i<items.getLength();i++){Element e=(Element)items.item(i);String type=e.getAttribute("media-type");if(type.equals("application/xhtml+xml")||type.equals("text/html"))manifest.put(e.getAttribute("id"),e.getAttribute("href"));}
            NodeList spine=book.getElementsByTagNameNS("*","itemref");
            if(spine.getLength()==0||spine.getLength()>300)throw new IOException("Unsupported EPUB chapter count");
            StringBuilder result=new StringBuilder();long totalBytes=0;
            for(int i=0;i<spine.getLength();i++){
                String id=((Element)spine.item(i)).getAttribute("idref"),href=manifest.get(id);if(href==null)continue;
                byte[] content=read(zip,resolve(base,href),2*1024*1024);totalBytes+=content.length;if(totalBytes>16L*1024*1024)throw new IOException("EPUB text too large");
                String text=html.read(new String(content,StandardCharsets.UTF_8));result.append(text).append("\n\n");
                if(result.length()>500000)throw new IOException("EPUB text limit exceeded");
            }
            if(result.toString().trim().isEmpty())throw new IOException("No readable EPUB text");
            return result.toString();
        }
    }
    public static String rtfText(String input){
        if(!input.trim().startsWith("{\\rtf"))throw new IllegalArgumentException("Invalid RTF");
        StringBuilder out=new StringBuilder();Deque<Boolean> groups=new ArrayDeque<>();boolean skip=false;int unicodeSkip=1,pending=0;
        for(int i=0;i<input.length();i++){
            char c=input.charAt(i);
            if(c=='{'){groups.push(skip);continue;}if(c=='}'){if(!groups.isEmpty())skip=groups.pop();continue;}
            if(c!='\\'){if(!skip&&c!='\r'&&c!='\n'){if(pending>0)pending--;else out.append(c);}continue;}
            if(++i>=input.length())break;c=input.charAt(i);
            if(c=='*'){skip=true;continue;}
            if(c=='\\'||c=='{'||c=='}'){if(!skip){if(pending>0)pending--;else out.append(c);}continue;}
            if(c=='\''&&i+2<input.length()){try{int val=Integer.parseInt(input.substring(i+1,i+3),16);if(!skip){if(pending>0)pending--;else out.append(new String(new byte[]{(byte)val},java.nio.charset.Charset.forName("windows-1252")));}}catch(NumberFormatException ignored){}i+=2;continue;}
            if(!Character.isLetter(c)){if(!skip&&c=='~')out.append(' ');continue;}
            int start=i;while(i<input.length()&&Character.isLetter(input.charAt(i)))i++;String word=input.substring(start,i);
            int nstart=i;if(i<input.length()&&input.charAt(i)=='-')i++;while(i<input.length()&&Character.isDigit(input.charAt(i)))i++;
            int number=0;try{number=Integer.parseInt(input.substring(nstart,i));}catch(Exception ignored){}
            if(i>=input.length()||input.charAt(i)!=' ')i--;
            if(Arrays.asList("fonttbl","colortbl","stylesheet","info","pict","object","header","footer","filetbl","listtable","listoverridetable").contains(word))skip=true;
            if(skip)continue;
            if(word.equals("uc"))unicodeSkip=Math.max(0,Math.min(10,number));
            else if(word.equals("u")){out.append((char)number);pending=unicodeSkip;}
            else if(word.equals("par")||word.equals("line"))out.append('\n');
            else if(word.equals("tab"))out.append('\t');
            else if(word.equals("emdash"))out.append('—');
            else if(word.equals("endash"))out.append('–');
        }
        return out.toString().trim();
    }
}
