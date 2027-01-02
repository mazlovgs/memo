import java.io.*;
import java.nio.charset.StandardCharsets;
import java.util.*;
import java.util.zip.*;
import javax.xml.parsers.*;
import org.w3c.dom.*;
import org.xml.sax.InputSource;

/** Independent, editable Word text boxes and real image objects. The actual
 * OOXML is the preview source of truth; the JSON model is a custom XML part. */
public final class RichDocxV688 {
    private static final String W="http://schemas.openxmlformats.org/wordprocessingml/2006/main",WP="http://schemas.openxmlformats.org/drawingml/2006/wordprocessingDrawing",A="http://schemas.openxmlformats.org/drawingml/2006/main",PIC="http://schemas.openxmlformats.org/drawingml/2006/picture",WPS="http://schemas.microsoft.com/office/word/2010/wordprocessingShape",R="http://schemas.openxmlformats.org/officeDocument/2006/relationships",PR="http://schemas.openxmlformats.org/package/2006/relationships",CT="http://schemas.openxmlformats.org/package/2006/content-types";
    static final String QUALITY="customXml/tospikQualityV690.xml";
    static final String MODEL="customXml/tospikDocumentV688.xml";
    private RichDocxV688(){}
    static String xml(String v){if(v==null)return "";StringBuilder o=new StringBuilder();v.codePoints().forEach(c->{if(c==9||c==10||c==13||c>=32&&c<=0xD7FF||c>=0xE000&&c<=0xFFFD||c>=0x10000&&c<=0x10FFFF)o.appendCodePoint(c);});return o.toString().replace("&","&amp;").replace("<","&lt;").replace(">","&gt;").replace("\"","&quot;").replace("'","&apos;");}
    private static void put(ZipOutputStream zip,String part,String body)throws IOException{zip.putNextEntry(new ZipEntry(part));zip.write(("<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>"+body).getBytes(StandardCharsets.UTF_8));zip.closeEntry();}
    private static long emu(double pt){return Math.max(0,Math.round(pt*12700));}
    private static String rel(String id,String type,String target){return "<Relationship Id=\""+id+"\" Type=\""+R+"/"+type+"\" Target=\""+target+"\"/>";}
    private static String rels(String s){return "<Relationships xmlns=\""+PR+"\">"+s+"</Relationships>";}
    private static String section(boolean landscape){return "<w:sectPr><w:type w:val=\"nextPage\"/><w:pgSz w:w=\""+(landscape?16840:11900)+"\" w:h=\""+(landscape?11900:16840)+"\""+(landscape?" w:orient=\"landscape\"":"")+"/><w:pgMar w:top=\"0\" w:right=\"0\" w:bottom=\"0\" w:left=\"0\" w:header=\"0\" w:footer=\"0\" w:gutter=\"0\"/></w:sectPr>";}
    private static String anchor(double x,double y,double w,double h,int id,String name,boolean behind,String graphic){
        long cx=Math.max(1,emu(w)),cy=Math.max(1,emu(h));return "<w:r><w:drawing><wp:anchor distT=\"0\" distB=\"0\" distL=\"0\" distR=\"0\" simplePos=\"0\" relativeHeight=\""+(behind?id:1000000+id)+"\" behindDoc=\""+(behind?1:0)+"\" locked=\"0\" layoutInCell=\"1\" allowOverlap=\"1\"><wp:simplePos x=\"0\" y=\"0\"/><wp:positionH relativeFrom=\"page\"><wp:posOffset>"+emu(x)+"</wp:posOffset></wp:positionH><wp:positionV relativeFrom=\"page\"><wp:posOffset>"+emu(y)+"</wp:posOffset></wp:positionV><wp:extent cx=\""+cx+"\" cy=\""+cy+"\"/><wp:effectExtent l=\"0\" t=\"0\" r=\"0\" b=\"0\"/><wp:wrapNone/><wp:docPr id=\""+id+"\" name=\""+name+"\"/><wp:cNvGraphicFramePr/><a:graphic>"+graphic+"</a:graphic></wp:anchor></w:drawing></w:r>";
    }
    private static String picture(String rid,int id,long cx,long cy){return "<a:graphicData uri=\""+PIC+"\"><pic:pic><pic:nvPicPr><pic:cNvPr id=\""+id+"\" name=\"Image "+id+"\"/><pic:cNvPicPr/></pic:nvPicPr><pic:blipFill><a:blip r:embed=\""+rid+"\"/><a:stretch><a:fillRect/></a:stretch></pic:blipFill><pic:spPr><a:xfrm><a:off x=\"0\" y=\"0\"/><a:ext cx=\""+cx+"\" cy=\""+cy+"\"/></a:xfrm><a:prstGeom prst=\"rect\"><a:avLst/></a:prstGeom></pic:spPr></pic:pic></a:graphicData>";}
    private static String textBox(TospikDocumentV688.Text t,double scale,double width,double height){
        int size=(int)Math.round(Math.max(4,Math.min(144,t.size*scale))*2);String align=Arrays.asList("left","right","center","both").contains(t.alignment)?t.alignment:"left";
        return "<a:graphicData uri=\""+WPS+"\"><wps:wsp><wps:cNvSpPr txBox=\"1\"/><wps:spPr><a:xfrm><a:off x=\"0\" y=\"0\"/><a:ext cx=\""+emu(width)+"\" cy=\""+emu(height)+"\"/></a:xfrm><a:prstGeom prst=\"rect\"><a:avLst/></a:prstGeom><a:noFill/><a:ln><a:noFill/></a:ln></wps:spPr><wps:txbx><w:txbxContent><w:p><w:pPr><w:spacing w:before=\"0\" w:after=\"0\" w:line=\"240\" w:lineRule=\"auto\"/><w:jc w:val=\""+align+"\"/></w:pPr><w:r><w:rPr><w:rFonts w:ascii=\""+xml(t.font)+"\" w:hAnsi=\""+xml(t.font)+"\"/>"+(t.bold?"<w:b/>":"")+(t.italic?"<w:i/>":"")+(t.underline?"<w:u w:val=\"single\"/>":"")+"<w:color w:val=\""+t.color+"\"/><w:sz w:val=\""+size+"\"/></w:rPr><w:t xml:space=\"preserve\">"+xml(t.value)+"</w:t></w:r></w:p></w:txbxContent></wps:txbx><wps:bodyPr wrap=\"square\" lIns=\"0\" tIns=\"0\" rIns=\"0\" bIns=\"0\"><a:normAutofit/></wps:bodyPr></wps:wsp></a:graphicData>";
    }
    private static String rectangle(TospikDocumentV688.Shape s,double w,double h){
        return "<a:graphicData uri=\""+WPS+"\"><wps:wsp><wps:cNvSpPr/><wps:spPr><a:xfrm><a:off x=\"0\" y=\"0\"/><a:ext cx=\""+emu(w)+"\" cy=\""+emu(h)+"\"/></a:xfrm><a:prstGeom prst=\"rect\"><a:avLst/></a:prstGeom><a:solidFill><a:srgbClr val=\""+s.color+"\"/></a:solidFill><a:ln><a:noFill/></a:ln></wps:spPr><wps:bodyPr/></wps:wsp></a:graphicData>";
    }
    /** Writer keeps each page's text separate from its photo objects; no invisible OCR overlay. */
    public static void write(File output,List<TospikDocumentV688.Page> pages,File mediaDir)throws Exception{
        write(output,pages,mediaDir,Collections.emptyList());
    }
    public static void write(File output,List<TospikDocumentV688.Page> pages,File mediaDir,List<int[]> quality)throws Exception{
        if(pages.isEmpty()||pages.size()>100)throw new IOException("1–100 pages");
        StringBuilder body=new StringBuilder("<w:document xmlns:w=\""+W+"\" xmlns:wp=\""+WP+"\" xmlns:a=\""+A+"\" xmlns:pic=\""+PIC+"\" xmlns:wps=\""+WPS+"\" xmlns:r=\""+R+"\"><w:body>");
        StringBuilder relationships=new StringBuilder(rel("rIdModel","customXml","../"+MODEL));int id=1;boolean landscape=false;
        if(!quality.isEmpty())relationships.append(rel("rIdQuality","customXml","../"+QUALITY));long mediaSize=0;
        try(ZipOutputStream z=new ZipOutputStream(new FileOutputStream(output))){
            for(int i=0;i<pages.size();i++){
                var p=pages.get(i);landscape=p.width>p.height;double pw=landscape?842:595,ph=landscape?595:842,scale=Math.min(pw/p.width,ph/p.height),ox=(pw-p.width*scale)*.5,oy=(ph-p.height*scale)*.5;
                body.append("<w:p><w:pPr><w:spacing w:before=\"0\" w:after=\"0\" w:line=\"20\" w:lineRule=\"exact\"/></w:pPr>");
                String prefix="Tospik-"+(i+1)+"-"+(landscape?"L":"P")+"-";
                for(var m:p.media){
                    File src=new File(mediaDir,m.localRef);if(!src.getCanonicalFile().toPath().startsWith(mediaDir.getCanonicalFile().toPath())||!src.isFile()||src.length()>12L*1024*1024)throw new IOException("Invalid media");mediaSize+=src.length();if(mediaSize>100L*1024*1024)throw new IOException("Media limit");
                    String ext=m.localRef.toLowerCase(Locale.ROOT).endsWith(".png")?"png":"jpg",name="img"+id+"."+ext,rid="rId"+id;
                    z.putNextEntry(new ZipEntry("word/media/"+name));try(InputStream in=new FileInputStream(src)){byte[] b=new byte[16384];int n;while((n=in.read(b))!=-1)z.write(b,0,n);}z.closeEntry();
                    relationships.append(rel(rid,"image","media/"+name));double x=ox+m.box.x*scale,y=oy+m.box.y*scale,w=m.box.width*scale,h=m.box.height*scale;
                    body.append(anchor(x,y,w,h,id,prefix+"image-"+id,true,picture(rid,id,emu(w),emu(h))));id++;
                }
                for(var shape:p.shapes){double x=ox+shape.box.x*scale,y=oy+shape.box.y*scale,w=shape.box.width*scale,h=shape.box.height*scale;
                    body.append(anchor(x,y,w,h,id,prefix+"shape-"+id,true,rectangle(shape,w,h)));id++;
                }
                for(var t:p.text){
                    double x=ox+t.box.x*scale,y=oy+t.box.y*scale;
                    // reserve only a small margin, and never expand into the following object.
                    double room=pw-x;for(var other:p.text)if(other!=t&&other.box.x>=t.box.x+t.box.width&&Math.abs(other.box.y-t.box.y)<Math.max(t.box.height,other.box.height)*.8)room=Math.min(room,(other.box.x-t.box.x)*scale);
                    double down=ph-y;for(var other:p.text)if(other!=t&&other.box.y>=t.box.y+t.box.height&&other.box.x<t.box.x+t.box.width&&other.box.x+other.box.width>t.box.x)down=Math.min(down,(other.box.y-t.box.y)*scale);
                    double w=Math.max(.5,Math.min(room,t.box.width*scale+Math.max(1,t.size*scale*.3))),h=Math.max(.5,Math.min(down,Math.max(t.box.height*scale,t.size*scale*1.35)));
                    body.append(anchor(x,y,w,h,id,prefix+"text-"+id,false,textBox(t,scale,w,h)));id++;
                }
                body.append("</w:p>");if(i+1<pages.size())body.append("<w:p><w:pPr>").append(section(landscape)).append("</w:pPr></w:p>");
            }
            body.append(section(landscape)).append("</w:body></w:document>");
            put(z,"word/document.xml",body.toString());put(z,"word/_rels/document.xml.rels",rels(relationships.toString()));
            put(z,"_rels/.rels",rels(rel("rId1","officeDocument","word/document.xml")));
            put(z,"[Content_Types].xml","<Types xmlns=\""+CT+"\"><Default Extension=\"rels\" ContentType=\"application/vnd.openxmlformats-package.relationships+xml\"/><Default Extension=\"xml\" ContentType=\"application/xml\"/><Default Extension=\"jpg\" ContentType=\"image/jpeg\"/><Default Extension=\"png\" ContentType=\"image/png\"/><Override PartName=\"/word/document.xml\" ContentType=\"application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml\"/></Types>");
            put(z,MODEL,modelXml(parse(body.toString())));
            if(!quality.isEmpty()){StringBuilder q=new StringBuilder("<quality>");for(int[] a:quality)q.append("<page editable=\"").append(a[0]).append("\" retained=\"").append(a[1]).append("\"/>");put(z,QUALITY,q.append("</quality>").toString());}
        }catch(Exception e){output.delete();throw e;}
    }
    private static Document parse(String xml)throws Exception{DocumentBuilderFactory f=DocumentBuilderFactory.newInstance();f.setNamespaceAware(true);f.setExpandEntityReferences(false);var b=f.newDocumentBuilder();b.setEntityResolver((x,y)->{throw new org.xml.sax.SAXException("External entities disabled");});return b.parse(new InputSource(new StringReader(xml)));}
    private static Element first(Element e,String ns,String name){NodeList n=e.getElementsByTagNameNS(ns,name);return n.getLength()>0?(Element)n.item(0):null;}
    private static double number(String v,double fallback){try{return Double.parseDouble(v);}catch(Exception e){return fallback;}}
    private static double offset(Element a,String name){Element pos=first(a,WP,name);Element v=pos==null?null:first(pos,WP,"posOffset");return v==null?0:number(v.getTextContent(),0)/12700;}
    private static Object attr(Element e,String ns,String name,String fallback){if(e==null)return fallback;String v=e.getAttributeNS(ns,name);return v.isEmpty()?fallback:v;}
    static List<Map<String,Object>> preview(Document doc){
        Map<Integer,Map<String,Object>> pages=new TreeMap<>();Map<Node,String> ids=new IdentityHashMap<>();NodeList all=doc.getElementsByTagNameNS(W,"t");for(int i=0;i<all.getLength();i++)ids.put(all.item(i),"T"+(i+1));
        NodeList anchors=doc.getElementsByTagNameNS(WP,"anchor");for(int i=0;i<anchors.getLength();i++){
            Element a=(Element)anchors.item(i),pr=first(a,WP,"docPr"),extent=first(a,WP,"extent");if(pr==null||extent==null)continue;String name=pr.getAttribute("name");if(!name.matches("Tospik-[1-9][0-9]*-[LP]-(text|image|shape)-[0-9]+"))continue;
            String[] bits=name.split("-");int page=Integer.parseInt(bits[1]);boolean land=bits[2].equals("L");Map<String,Object> value=pages.computeIfAbsent(page,k->{Map<String,Object> m=new LinkedHashMap<>();m.put("width",land?842:595);m.put("height",land?595:842);m.put("objects",new ArrayList<Map<String,Object>>());return m;});
            Map<String,Object> obj=new LinkedHashMap<>();obj.put("kind",bits[3]);obj.put("x",offset(a,"positionH"));obj.put("y",offset(a,"positionV"));obj.put("w",number(extent.getAttribute("cx"),1)/12700);obj.put("h",number(extent.getAttribute("cy"),1)/12700);
            if(bits[3].equals("text")){Element t=first(a,W,"t");if(t==null)continue;obj.put("id",ids.get(t));obj.put("text",t.getTextContent());Element r=first(a,W,"rPr");obj.put("font",attr(r==null?null:first(r,W,"rFonts"),W,"ascii","Arial"));obj.put("size",number(attr(r==null?null:first(r,W,"sz"),W,"val","22").toString(),22)/2);obj.put("color",attr(r==null?null:first(r,W,"color"),W,"val","000000"));obj.put("bold",r!=null&&first(r,W,"b")!=null);obj.put("italic",r!=null&&first(r,W,"i")!=null);obj.put("underline",r!=null&&first(r,W,"u")!=null);obj.put("alignment",attr(first(a,W,"jc"),W,"val","left"));}
            else if(bits[3].equals("shape")){Element color=first(a,A,"srgbClr");if(color==null||!color.getAttribute("val").matches("[0-9A-Fa-f]{6}"))continue;obj.put("id",name);obj.put("color",color.getAttribute("val"));}
            else{Element b=first(a,A,"blip");if(b==null)continue;obj.put("id",name);obj.put("ref",b.getAttributeNS(R,"embed"));}
            @SuppressWarnings("unchecked") List<Map<String,Object>> objects=(List<Map<String,Object>>)value.get("objects");objects.add(obj);
        }
        return new ArrayList<>(pages.values());
    }
    static String modelXml(Document doc){Map<String,Object> m=new LinkedHashMap<>();m.put("schema",1);m.put("pages",preview(doc));return "<tospikDocument xmlns=\"urn:tospik:document:688\"><json>"+xml(json(m))+"</json></tospikDocument>";}
    private static String json(Object v){if(v==null)return "null";if(v instanceof Number||v instanceof Boolean)return v.toString();if(v instanceof Map){StringJoiner out=new StringJoiner(",","{","}");for(var e:((Map<?,?>)v).entrySet())out.add(json(e.getKey().toString())+":"+json(e.getValue()));return out.toString();}if(v instanceof List){StringJoiner out=new StringJoiner(",","[","]");for(Object e:(List<?>)v)out.add(json(e));return out.toString();}StringBuilder b=new StringBuilder("\"");for(char c:v.toString().toCharArray()){if(c=='"'||c=='\\')b.append('\\').append(c);else if(c<32)b.append(String.format(Locale.ROOT,"\\u%04x",(int)c));else b.append(c);}return b.append('"').toString();}
    static void attachMedia(List<Map<String,Object>> pages,ZipFile zip)throws Exception{ media(pages,zip,true); }
    static void attachMediaRefs(List<Map<String,Object>> pages,ZipFile zip)throws Exception{ media(pages,zip,false); }
    private static void media(List<Map<String,Object>> pages,ZipFile zip,boolean bytes)throws Exception{
        ZipEntry links=zip.getEntry("word/_rels/document.xml.rels");if(links==null||links.getSize()<0||links.getSize()>1024*1024)return;
        String content;try(InputStream in=zip.getInputStream(links)){ByteArrayOutputStream o=new ByteArrayOutputStream();byte[] b=new byte[8192];int n;while((n=in.read(b))!=-1){if(o.size()+n>1024*1024)throw new IOException("Relationships limit");o.write(b,0,n);}content=new String(o.toByteArray(),StandardCharsets.UTF_8);}
        if(content.contains("<!DOCTYPE")||content.contains("<!ENTITY"))throw new IOException("Unsafe XML");Document d=parse(content);Map<String,String> refs=new HashMap<>();NodeList nodes=d.getElementsByTagNameNS(PR,"Relationship");for(int i=0;i<nodes.getLength();i++){Element e=(Element)nodes.item(i);String t=e.getAttribute("Target");if(t.matches("media/img[0-9]+\\.(jpg|png)")&&e.getAttribute("Type").equals(R+"/image"))refs.put(e.getAttribute("Id"),"word/"+t);}
        long total=0;for(Map<String,Object> page:pages){@SuppressWarnings("unchecked") List<Map<String,Object>> objs=(List<Map<String,Object>>)page.get("objects");for(var obj:objs){String path=refs.get(obj.get("ref"));if(path==null)continue;if(!bytes){obj.put("mediaPath",path);continue;}ZipEntry e=zip.getEntry(path);if(e==null||e.getSize()<0||e.getSize()>3L*1024*1024||total+e.getSize()>18L*1024*1024)continue;try(InputStream in=zip.getInputStream(e)){ByteArrayOutputStream o=new ByteArrayOutputStream();byte[] b=new byte[8192];int n;while((n=in.read(b))!=-1){if(o.size()+n>e.getSize())throw new IOException("Media size");o.write(b,0,n);}obj.put("bytes",o.toByteArray());total+=o.size();}}}
    }
}
