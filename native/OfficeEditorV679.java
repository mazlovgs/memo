import java.io.*;
import java.util.*;
import java.util.zip.*;
import javax.xml.parsers.*;
import javax.xml.transform.*;
import javax.xml.transform.dom.DOMSource;
import javax.xml.transform.stream.StreamResult;
import org.w3c.dom.*;
import org.xml.sax.InputSource;

/** Small, loss-limited editor for text cells and text runs in our OOXML exports.
 * Only modified XML parts are rewritten; images, styles, merges and other ZIP
 * entries are preserved. No formula evaluation or Office macro execution. */
public final class OfficeEditorV679 {
    private static final String S="http://schemas.openxmlformats.org/spreadsheetml/2006/main";
    private static final String W="http://schemas.openxmlformats.org/wordprocessingml/2006/main";
    private static final long MAX=24L*1024*1024;
    private OfficeEditorV679(){}
    private static Document parse(ZipFile zip,ZipEntry e)throws Exception{
        if(e.getSize()<0||e.getSize()>MAX)throw new IOException("Office XML too large");
        byte[] raw;
        try(InputStream in=zip.getInputStream(e);ByteArrayOutputStream out=new ByteArrayOutputStream()){
            byte[] buf=new byte[8192];int n;long size=0;
            while((n=in.read(buf))!=-1){size+=n;if(size>MAX)throw new IOException("Office XML too large");out.write(buf,0,n);}raw=out.toByteArray();
        }
        // Our exporters use UTF-8. Reject other encodings and any DTD, rather
        // than allowing an XML library to resolve arbitrary entities.
        for(byte b:raw)if(b==0)throw new IOException("Unsupported XML encoding");
        String xml=new String(raw,java.nio.charset.StandardCharsets.UTF_8);
        if(xml.contains("<!DOCTYPE")||xml.contains("<!ENTITY"))throw new IOException("Unsafe XML");
        DocumentBuilderFactory f=DocumentBuilderFactory.newInstance();f.setNamespaceAware(true);f.setExpandEntityReferences(false);
        DocumentBuilder builder=f.newDocumentBuilder();
        builder.setEntityResolver((publicId,systemId)->{throw new org.xml.sax.SAXException("External entities disabled");});
        return builder.parse(new InputSource(new StringReader(xml)));
    }
    private static List<Element> elements(Node node,String ns,String name){
        NodeList list=node instanceof Document?((Document)node).getElementsByTagNameNS(ns,name):((Element)node).getElementsByTagNameNS(ns,name);
        List<Element> result=new ArrayList<>();
        for(int i=0;i<list.getLength();i++)result.add((Element)list.item(i));
        return result;
    }
    private static String text(Element e,String ns,String tag){
        StringBuilder b=new StringBuilder();for(Element t:elements(e,ns,tag))b.append(t.getTextContent());return b.toString();
    }
    private static boolean part(String name){return name.equals("word/document.xml")||name.matches("xl/worksheets/sheet[0-9]+\\.xml");}
    private static Map<String,Object> map(Object... args){
        Map<String,Object> m=new LinkedHashMap<>();for(int i=0;i<args.length;i+=2)m.put((String)args[i],args[i+1]);return m;
    }
    private static Map<String,Element> editable(Document doc,String name)throws IOException{
        Map<String,Element> entries=new LinkedHashMap<>();
        if(name.startsWith("xl/")){
            for(Element cell:elements(doc,S,"c")){
                String ref=cell.getAttribute("r");
                if(!ref.matches("[A-Z]{1,3}[1-9][0-9]{0,6}"))continue;
                if(!elements(cell,S,"f").isEmpty()||"s".equals(cell.getAttribute("t")))continue;
                entries.put(ref,cell);
            }
        }else{
            int i=0;for(Element t:elements(doc,W,"t"))entries.put("T"+(++i),t);
        }
        if(entries.size()>16000)throw new IOException("Office editor limit");
        return entries;
    }
    public static List<Map<String,Object>> preview(File src)throws Exception{
        List<Map<String,Object>> parts=new ArrayList<>();int total=0;
        try(ZipFile zip=new ZipFile(src)){
            List<? extends ZipEntry> files=Collections.list(zip.entries());
            files.sort(Comparator.comparing(ZipEntry::getName));
            for(ZipEntry e:files){
                String name=e.getName();if(!part(name))continue;
                Document doc=parse(zip,e);
                Map<String,Element> editable=editable(doc,name);
                List<Map<String,Object>> items=new ArrayList<>();
                List<String> merges=new ArrayList<>();
                Map<String,Double> widths=new LinkedHashMap<>(),heights=new LinkedHashMap<>();
                boolean sheet=name.startsWith("xl/");
                for(Map.Entry<String,Element> entry:editable.entrySet()){
                    Element el=entry.getValue();
                    String value=sheet?text(el,S,"t"):el.getTextContent();
                    if(sheet&&value.isEmpty())value=text(el,S,"v");
                    items.add(map("id",entry.getKey(),"text",value));
                }
                if(sheet){
                    for(Element merge:elements(doc,S,"mergeCell"))merges.add(merge.getAttribute("ref"));
                    for(Element col:elements(doc,S,"col"))try{
                        int min=Integer.parseInt(col.getAttribute("min")),max=Integer.parseInt(col.getAttribute("max"));
                        double width=Double.parseDouble(col.getAttribute("width"));
                        for(int c=min;c<=Math.min(max,200);c++)if(c>0)widths.put(Integer.toString(c),width);
                    }catch(NumberFormatException ignored){}
                    for(Element row:elements(doc,S,"row"))try{
                        double height=Double.parseDouble(row.getAttribute("ht"));heights.put(row.getAttribute("r"),height);
                    }catch(NumberFormatException ignored){}
                }
                total+=items.size();if(total>16000||parts.size()>=50)throw new IOException("Office editor limit");
                parts.add(map("part",name,"sheet",sheet,"items",items,"merges",merges,"widths",widths,"heights",heights));
            }
        }
        if(parts.isEmpty()||parts.stream().allMatch(p->((List<?>)p.get("items")).isEmpty()))throw new IOException("No editable text");
        return parts;
    }
    public static void save(File src,File target,Map<?,?> changes)throws Exception{
        if(src.getCanonicalFile().equals(target.getCanonicalFile()))throw new IOException("Output must be a copy");
        if(changes.size()>50)throw new IOException("Too many parts");
        Set<Object> remaining=new HashSet<>(changes.keySet());long bytes=0;
        try(ZipFile zip=new ZipFile(src);ZipOutputStream out=new ZipOutputStream(new FileOutputStream(target))){
            Enumeration<? extends ZipEntry> list=zip.entries();
            while(list.hasMoreElements()){
                ZipEntry old=list.nextElement();String name=old.getName();
                if(old.getSize()<0||old.getSize()>200L*1024*1024)throw new IOException("Office archive entry too large");
                bytes+=old.getSize();if(bytes>300L*1024*1024)throw new IOException("Office archive too large");
                out.putNextEntry(new ZipEntry(name));
                if(changes.containsKey(name)){
                    if(!part(name)||!(changes.get(name) instanceof Map))throw new IOException("Invalid edit part");
                    Document doc=parse(zip,old);Map<String,Element> editable=editable(doc,name);
                    Map<?,?> edits=(Map<?,?>)changes.get(name);if(edits.size()>16000)throw new IOException("Too many edits");
                    for(Map.Entry<?,?> edit:edits.entrySet()){
                        Element el=editable.get(edit.getKey());
                        if(el==null||!(edit.getValue() instanceof String))throw new IOException("Invalid edit");
                        String value=(String)edit.getValue();
                        if(value.length()>8000||value.codePoints().anyMatch(c->c<32&&c!=9&&c!=10&&c!=13))throw new IOException("Invalid text");
                        if(name.startsWith("xl/")){
                            // Never create formula elements from typed text.
                            boolean numeric=(el.getAttribute("t").isEmpty()||"n".equals(el.getAttribute("t")))&&
                                !elements(el,S,"v").isEmpty()&&value.matches("[-+]?[0-9]+(\\.[0-9]+)?([eE][-+]?[0-9]+)?");
                            while(el.hasChildNodes())el.removeChild(el.getFirstChild());
                            if(numeric){
                                el.setAttribute("t","n");Element v=doc.createElementNS(S,"v");v.setTextContent(value);el.appendChild(v);
                            }else{
                                el.setAttribute("t","inlineStr");
                                Element inline=doc.createElementNS(S,"is"),t=doc.createElementNS(S,"t");
                                t.setAttributeNS("http://www.w3.org/XML/1998/namespace","xml:space","preserve");
                                t.setTextContent(value);inline.appendChild(t);el.appendChild(inline);
                            }
                        }else{
                            el.setAttributeNS("http://www.w3.org/XML/1998/namespace","xml:space","preserve");
                            el.setTextContent(value);
                        }
                    }
                    TransformerFactory.newInstance().newTransformer().transform(new DOMSource(doc),new StreamResult(out));
                    remaining.remove(name);
                }else if(!old.isDirectory())try(InputStream in=zip.getInputStream(old)){
                    byte[] buf=new byte[16384];int n;long actual=0;
                    while((n=in.read(buf))!=-1){actual+=n;if(actual>old.getSize())throw new IOException("Invalid archive length");out.write(buf,0,n);}
                }
                out.closeEntry();
            }
            if(!remaining.isEmpty())throw new IOException("Unknown part");
        }catch(Exception e){target.delete();throw e;}
    }
}
