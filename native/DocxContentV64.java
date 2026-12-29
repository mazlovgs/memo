import java.util.*;
import java.util.zip.ZipFile;
import org.w3c.dom.*;

/** Read ordered paragraphs and embedded images, including page breaks, without executing XML. */
public final class DocxContentV64 {
    private static final String W="http://schemas.openxmlformats.org/wordprocessingml/2006/main";
    private static final String A="http://schemas.openxmlformats.org/drawingml/2006/main";
    private static final String R="http://schemas.openxmlformats.org/officeDocument/2006/relationships";
    private static final String PR="http://schemas.openxmlformats.org/package/2006/relationships";
    public static final class Block {
        public final String kind, value;
        public String font="", alignment="", color="";
        public double size=14, indent=0, before=0, after=4;
        public boolean bold=false,italic=false;
        Block(String kind,String value){this.kind=kind;this.value=value;}
    }
    public static List<Block> read(ZipFile zip)throws Exception{
        List<Block> blocks=new ArrayList<>();
        Map<String,String> images=new HashMap<>();
        if(zip.getEntry("word/_rels/document.xml.rels")!=null){
            NodeList links=OfficeDocuments.xml(zip,"word/_rels/document.xml.rels").getElementsByTagNameNS(PR,"Relationship");
            for(int i=0;i<links.getLength();i++){
                Element e=(Element)links.item(i);
                String target=e.getAttribute("Target");
                if(e.getAttribute("Type").endsWith("/image")&&!e.getAttribute("TargetMode").equalsIgnoreCase("External")
                    &&target.matches("media/[a-zA-Z0-9_. -]+")&&!target.contains(".."))
                    images.put(e.getAttribute("Id"),"word/"+target);
            }
        }
        Document d=OfficeDocuments.xml(zip,"word/document.xml");
        NodeList paragraphs=d.getElementsByTagNameNS(W,"p");
        for(int i=0;i<paragraphs.getLength();i++){
            Element p=(Element)paragraphs.item(i);
            NodeList breaks=p.getElementsByTagNameNS(W,"pageBreakBefore");
            if(breaks.getLength()>0){
                String v=((Element)breaks.item(0)).getAttributeNS(W,"val");
                if(!Arrays.asList("0","false","off").contains(v.toLowerCase(Locale.ROOT)))blocks.add(new Block("page",""));
            }
            StringBuilder buf=new StringBuilder();
            int start=blocks.size();
            visit(p,buf,blocks,images);
            if(buf.length()>0)flush(buf,blocks);
            else if(start==blocks.size())blocks.add(new Block("text",""));
            for(int j=start;j<blocks.size();j++)if(blocks.get(j).kind.equals("text"))style(p,blocks.get(j));
        }
        return blocks;
    }
    private static Element first(Element p,String key){
        if(p==null)return null;NodeList n=p.getElementsByTagNameNS(W,key);return n.getLength()>0?(Element)n.item(0):null;
    }
    private static String attr(Element e,String key){return e==null?"":e.getAttributeNS(W,key);}
    private static double number(String value,double fallback){try{double d=Double.parseDouble(value);return Double.isFinite(d)?d:fallback;}catch(Exception e){return fallback;}}
    private static boolean on(Element e){return e!=null&&!Arrays.asList("0","false","off").contains(attr(e,"val").toLowerCase(Locale.ROOT));}
    private static void style(Element p,Block b){
        Element r=first(p,"r"),rp=first(r,"rPr"),pp=first(p,"pPr");
        if(rp==null)rp=first(pp,"rPr");
        b.font=attr(first(rp,"rFonts"),"ascii");
        b.size=Math.max(5,Math.min(96,number(attr(first(rp,"sz"),"val"),28)/2));
        b.bold=on(first(rp,"b"));b.italic=on(first(rp,"i"));b.color=attr(first(rp,"color"),"val");
        b.alignment=attr(first(pp,"jc"),"val");
        Element ind=first(pp,"ind"),space=first(pp,"spacing");
        b.indent=Math.max(0,Math.min(300,number(attr(ind,"left"),0)/20));
        b.before=Math.max(0,Math.min(100,number(attr(space,"before"),0)/20));
        b.after=Math.max(0,Math.min(100,number(attr(space,"after"),80)/20));
    }
    private static void flush(StringBuilder b,List<Block> blocks){
        if(b.length()>0){blocks.add(new Block("text",b.toString()));b.setLength(0);}
    }
    private static void visit(Node n,StringBuilder buf,List<Block> out,Map<String,String> images){
        if(n instanceof Element){
            Element e=(Element)n;
            String name=e.getLocalName(),ns=e.getNamespaceURI();
            if(W.equals(ns)){
                if("del".equals(name)||"moveFrom".equals(name)||"instrText".equals(name))return;
                if("cr".equals(name)){buf.append('\n');return;}
                if("noBreakHyphen".equals(name)){buf.append('\u2011');return;}
                if("softHyphen".equals(name)){buf.append('\u00ad');return;}
                if("t".equals(name)){buf.append(e.getTextContent());return;}
                if("tab".equals(name)){buf.append("    ");return;}
                if("br".equals(name)){
                    if("page".equals(e.getAttributeNS(W,"type"))){flush(buf,out);out.add(new Block("page",""));}
                    else buf.append('\n');
                    return;
                }
            }
            if(A.equals(ns)&&"blip".equals(name)){
                String path=images.get(e.getAttributeNS(R,"embed"));
                if(path!=null){flush(buf,out);out.add(new Block("image",path));}
                return;
            }
        }
        NodeList children=n.getChildNodes();
        for(int i=0;i<children.getLength();i++)visit(children.item(i),buf,out,images);
    }
}
