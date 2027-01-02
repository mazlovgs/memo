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
    private static final String A="http://schemas.openxmlformats.org/drawingml/2006/main";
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
    private static boolean part(String name){return name.equals("word/document.xml")||name.matches("xl/worksheets/sheet[0-9]+\\.xml")||name.matches("ppt/slides/slide[0-9]+\\.xml");}
    private static Map<String,Object> map(Object... args){
        Map<String,Object> m=new LinkedHashMap<>();for(int i=0;i<args.length;i+=2)m.put((String)args[i],args[i+1]);return m;
    }
    private static Element first(Element e,String tag){if(e==null)return null;var a=elements(e,S,tag);return a.isEmpty()?null:a.get(0);}
    private static Element at(List<Element> a,String i){try{return a.get(Integer.parseInt(i));}catch(Exception ignored){return null;}}
    private static String attr(Element e,String key,String fallback){if(e==null||e.getAttribute(key).isEmpty())return fallback;return e.getAttribute(key);}
    private static List<Map<String,Object>> styles(ZipFile zip)throws Exception{
        ZipEntry entry=zip.getEntry("xl/styles.xml");if(entry==null)return Collections.emptyList();
        Document d=parse(zip,entry);Element root=d.getDocumentElement();
        Element ff=first(root,"fonts"),fl=first(root,"fills"),bb=first(root,"borders"),xx=first(root,"cellXfs");
        List<Element> fonts=ff==null?Collections.emptyList():elements(ff,S,"font"),fills=fl==null?Collections.emptyList():elements(fl,S,"fill"),borders=bb==null?Collections.emptyList():elements(bb,S,"border");
        List<Map<String,Object>> out=new ArrayList<>();if(xx==null)return out;
        for(Element xf:elements(xx,S,"xf")){
            Element font=at(fonts,xf.getAttribute("fontId")),fill=at(fills,xf.getAttribute("fillId")),border=at(borders,xf.getAttribute("borderId")),alignment=first(xf,"alignment");
            int mask=0;String[] edges={"left","right","top","bottom"};for(int i=0;i<4;i++)if(!attr(first(border,edges[i]),"style","").isEmpty())mask|=1<<i;
            boolean rowGuideV7196=mask==8&&"FFDADADA".equalsIgnoreCase(attr(first(first(border,"bottom"),"color"),"rgb",""));
            out.add(map("font",attr(first(font,"name"),"val","Arial"),"size",attr(first(font,"sz"),"val","11"),"bold",first(font,"b")!=null,"italic",first(font,"i")!=null,"underline",first(font,"u")!=null,"color",attr(first(font,"color"),"rgb","FF000000"),"fill",attr(first(fill,"fgColor"),"rgb","FFFFFFFF"),"borders",mask,"rowGuideV7196",rowGuideV7196,"align",attr(alignment,"horizontal","left"),"indent",attr(alignment,"indent","0"),"wrap",Set.of("1","true").contains(attr(alignment,"wrapText","0"))));
        }return out;
    }
    private static Set<String> richShared(ZipFile zip)throws Exception{
        Set<String> out=new HashSet<>();var entry=zip.getEntry("xl/sharedStrings.xml");if(entry!=null){int i=0;for(Element si:elements(parse(zip,entry),S,"si")){if(!elements(si,S,"r").isEmpty()||!elements(si,S,"rPh").isEmpty())out.add(Integer.toString(i));i++;}}return out;
    }
    private static Map<String,Element> editable(Document doc,String name,Set<String> richShared)throws IOException{
        Map<String,Element> entries=new LinkedHashMap<>();
        if(name.startsWith("xl/")){
            for(Element cell:elements(doc,S,"c")){
                String ref=cell.getAttribute("r");
                if(!ref.matches("[A-Z]{1,3}[1-9][0-9]{0,6}"))continue;
                if(!elements(cell,S,"f").isEmpty()||("s".equals(cell.getAttribute("t"))&&richShared.contains(text(cell,S,"v")))||!elements(cell,S,"r").isEmpty()||Arrays.asList("b","e","d").contains(cell.getAttribute("t")))continue;
                entries.put(ref,cell);
            }
        }else{
            int i=0;for(Element t:elements(doc,name.startsWith("ppt/")?A:W,"t"))entries.put("T"+(++i),t);
        }
        if(entries.size()>16000)throw new IOException("Office editor limit");
        return entries;
    }
    private static final String P703="http://schemas.openxmlformats.org/presentationml/2006/main";
    private static final String R703="http://schemas.openxmlformats.org/officeDocument/2006/relationships";
    private static Element first703(Node node,String ns,String local){if(node==null)return null;var list=elements(node,ns,local);return list.isEmpty()?null:list.get(0);}
    private static Element direct703(Element node,String ns,String local){if(node==null)return null;for(Node n=node.getFirstChild();n!=null;n=n.getNextSibling())if(n instanceof Element&&ns.equals(n.getNamespaceURI())&&local.equals(n.getLocalName()))return (Element)n;return null;}
    private static double number703(Element e,String key,double fallback){try{double v=Double.parseDouble(e.getAttribute(key));return Double.isFinite(v)?v:fallback;}catch(Exception ex){return fallback;}}
    /** Visual preview only for our own independent-object PPTX output. It
     * reads the actual slide XML and media relationships, never stale sidecars. */
    private static List<Map<String,Object>> pptPreviewV703(ZipFile zip,Document doc,String name,Map<String,Element> editable)throws Exception{
        ZipEntry presentation=zip.getEntry("ppt/presentation.xml");if(presentation==null)return List.of();
        Element size=first703(parse(zip,presentation),P703,"sldSz");double w=number703(size,"cx",0)/12700,h=number703(size,"cy",0)/12700;
        if(w<=0||h<=0||w>3000||h>3000)return List.of();
        String slide=name.substring("ppt/slides/slide".length(),name.length()-4);
        ZipEntry relationships=zip.getEntry("ppt/slides/_rels/slide"+slide+".xml.rels");
        Map<String,String> media=new HashMap<>();
        if(relationships!=null){Document links=parse(zip,relationships);for(Element rel:elements(links,"http://schemas.openxmlformats.org/package/2006/relationships","Relationship")){
            String target=rel.getAttribute("Target");if(rel.getAttribute("Type").equals(R703+"/image")&&target.matches("[.][.]/media/(slide"+slide+"_image[1-9][0-9]*|image"+slide+")[.](png|jpg)")){
                String path="ppt/"+target.substring(3);if(zip.getEntry(path)!=null)media.put(rel.getAttribute("Id"),path);
            }
        }}
        Map<Node,String> ids=new IdentityHashMap<>();for(var e:editable.entrySet())ids.put(e.getValue(),e.getKey());
        List<Map<String,Object>> objects=new ArrayList<>();Element tree=first703(doc,P703,"spTree");if(tree==null)return List.of();
        for(Node n=tree.getFirstChild();n!=null;n=n.getNextSibling()){
            if(!(n instanceof Element)||!P703.equals(n.getNamespaceURI()))continue;
            Element shape=(Element)n;boolean pic="pic".equals(shape.getLocalName());if(!pic&&!"sp".equals(shape.getLocalName()))continue;
            Element transform=first703(direct703(shape,P703,"spPr"),A,"xfrm"),off=direct703(transform,A,"off"),ext=direct703(transform,A,"ext");
            double x=number703(off,"x",-1)/12700,y=number703(off,"y",-1)/12700,sw=number703(ext,"cx",0)/12700,sh=number703(ext,"cy",0)/12700;
            if(x<0||y<0||sw<=0||sh<=0||x+sw>w+.1||y+sh>h+.1)return List.of();
            Map<String,Object> obj=map("kind",pic?"image":"text","x",x,"y",y,"w",sw,"h",sh);
            if(pic){Element blip=first703(shape,A,"blip");if(blip==null)return List.of();String ref=blip.getAttributeNS(R703,"embed"),path=media.get(ref);if(path==null)return List.of();obj.put("id",ref);obj.put("mediaPath",path);obj.put("rotation",drawingRotationV696(shape));obj.put("cropV700",drawingCropV700(shape));
                // Broad raster backgrounds may retain original text and must not be accidentally moved.
                obj.put("pictureV705",zip.getEntry("ppt/tospikRich703.xml")!=null&&sw*sh/(w*h)<.72);obj.put("slideWidthV705",w);obj.put("slideHeightV705",h);}
            else{
                var runs=elements(shape,A,"t");if(runs.size()!=1)return List.of();Element t=runs.get(0);String id=ids.get(t);if(id==null)return List.of();
                Element run=(Element)t.getParentNode(),props=direct703(run,A,"rPr"),par=(Element)run.getParentNode(),pPr=direct703(par,A,"pPr");
                String color=attr(first703(direct703(props,A,"solidFill"),A,"srgbClr"),"val","000000");if(!color.matches("[0-9A-Fa-f]{6}"))color="000000";
                String align=attr(pPr,"algn","l");
                obj.putAll(map("id",id,"text",t.getTextContent(),"font",attr(direct703(props,A,"latin"),"typeface","Arial"),"size",number703(props,"sz",1100)/100,"color",color,"bold",Set.of("1","true").contains(attr(props,"b","0")),"italic",Set.of("1","true").contains(attr(props,"i","0")),"underline",!attr(props,"u","none").equals("none"),"alignment",align.equals("ctr")?"center":align.equals("r")?"right":align.equals("just")?"both":"left"));
            }
            objects.add(obj);
        }
        return objects.isEmpty()?List.of():List.of(map("width",w,"height",h,"objects",objects));
    }
    /** Native DrawingML picture edit; no media recompression or text flattening.
     * Only the app's generated, individually identified slide regions qualify. */
    private static void editPptPictureV705(ZipFile zip,Document doc,String name,Map<String,Element> editable,String id,String value)throws Exception{
        if(!id.matches("rId[1-9][0-9]*")||zip.getEntry("ppt/tospikRich703.xml")==null)throw new IOException("Unsupported slide picture");
        var pages=pptPreviewV703(zip,doc,name,editable);if(pages.size()!=1)throw new IOException("Unsupported slide geometry");
        Map<?,?> page=pages.get(0);Map<?,?> found=null;
        for(Object item:(List<?>)page.get("objects"))if(item instanceof Map<?,?> o&&"image".equals(o.get("kind"))&&id.equals(o.get("id"))){if(found!=null)throw new IOException("Ambiguous slide picture");found=o;}
        if(found==null||!Boolean.TRUE.equals(found.get("pictureV705")))throw new IOException("Picture is missing or protected background");
        Element tree=first703(doc,P703,"spTree"),pic=null;
        for(Node n=tree.getFirstChild();n!=null;n=n.getNextSibling())if(n instanceof Element e&&P703.equals(e.getNamespaceURI())&&"pic".equals(e.getLocalName())){
            Element blip=first703(e,A,"blip");if(blip!=null&&id.equals(blip.getAttributeNS(R703,"embed"))){if(pic!=null)throw new IOException("Ambiguous picture");pic=e;}
        }
        if(pic==null)throw new IOException("Missing slide picture");
        if(value.equals("delete")){tree.removeChild(pic);return;}
        String[] v=value.split(",",-1);if(v.length!=9)throw new IOException("Invalid slide picture geometry");
        double x=Double.parseDouble(v[0]),y=Double.parseDouble(v[1]),w=Double.parseDouble(v[2]),h=Double.parseDouble(v[3]);int rot=Integer.parseInt(v[4]);
        double pw=((Number)page.get("width")).doubleValue(),ph=((Number)page.get("height")).doubleValue();
        if(!Double.isFinite(x+y+w+h)||x<0||y<0||w<1||h<1||x+w>pw+.01||y+h>ph+.01||rot<0||rot>=360||w*h/(pw*ph)>=.72)throw new IOException("Outside slide picture bounds");
        double rad=Math.toRadians(rot),c=Math.abs(Math.cos(rad)),si=Math.abs(Math.sin(rad));double bw=w*c+h*si,bh=w*si+h*c,cx=x+w/2,cy=y+h/2;
        if(cx-bw/2<-.01||cx+bw/2>pw+.01||cy-bh/2<-.01||cy+bh/2>ph+.01)throw new IOException("Rotated picture outside slide");
        int[] crop=new int[4];for(int i=0;i<4;i++){crop[i]=Integer.parseInt(v[i+5]);if(crop[i]<0||crop[i]>90000)throw new IOException("Invalid picture crop");}
        if(crop[0]+crop[2]>95000||crop[1]+crop[3]>95000)throw new IOException("Invalid picture crop sum");
        Element transform=first703(direct703(pic,P703,"spPr"),A,"xfrm"),off=direct703(transform,A,"off"),ext=direct703(transform,A,"ext"),fill=direct703(pic,P703,"blipFill");
        if(off==null||ext==null||fill==null)throw new IOException("Unsupported slide picture");
        var rects=elements(fill,A,"srcRect");if(rects.size()>1)throw new IOException("Ambiguous crop");
        Element rect=rects.isEmpty()?doc.createElementNS(A,"a:srcRect"):rects.get(0);
        if(rects.isEmpty()){Element blip=direct703(fill,A,"blip");if(blip==null)throw new IOException("Unsupported image fill");fill.insertBefore(rect,blip.getNextSibling());}
        String[] sides={"l","t","r","b"};for(int i=0;i<4;i++)rect.setAttribute(sides[i],Integer.toString(crop[i]));
        off.setAttribute("x",Long.toString(Math.round(x*12700)));off.setAttribute("y",Long.toString(Math.round(y*12700)));
        ext.setAttribute("cx",Long.toString(Math.round(w*12700)));ext.setAttribute("cy",Long.toString(Math.round(h*12700)));transform.setAttribute("rot",Long.toString(rot*60000L));
    }
    private static void stylePptV703(Document d,Element t,String key,String value)throws IOException{
        if(t==null||!(t.getParentNode() instanceof Element))throw new IOException("Unknown slide text");Element run=(Element)t.getParentNode();
        if(!A.equals(run.getNamespaceURI())||!"r".equals(run.getLocalName()))throw new IOException("Unsupported slide text");
        if("alignment".equals(key)){
            if(!Set.of("left","center","right","both").contains(value)||!(run.getParentNode() instanceof Element))throw new IOException("Invalid alignment");
            Element par=(Element)run.getParentNode(),props=direct703(par,A,"pPr");if(props==null){props=d.createElementNS(A,"a:pPr");par.insertBefore(props,par.getFirstChild());}
            props.setAttribute("algn",value.equals("center")?"ctr":value.equals("right")?"r":value.equals("both")?"just":"l");return;
        }
        Element props=direct703(run,A,"rPr");if(props==null){props=d.createElementNS(A,"a:rPr");run.insertBefore(props,run.getFirstChild());}
        switch(key){
            case "font":{if(value.length()<1||value.length()>80||!value.matches("[\\p{L}\\p{N} ._-]+"))throw new IOException("Invalid font");Element font=direct703(props,A,"latin");if(font==null){font=d.createElementNS(A,"a:latin");props.appendChild(font);}font.setAttribute("typeface",value);break;}
            case "size":{double size;try{size=Double.parseDouble(value);}catch(NumberFormatException e){throw new IOException("Invalid size");}if(!Double.isFinite(size)||size<4||size>144)throw new IOException("Invalid size");props.setAttribute("sz",Long.toString(Math.round(size*100)));break;}
            case "color":{if(!value.matches("[0-9A-Fa-f]{6}"))throw new IOException("Invalid color");Element fill=direct703(props,A,"solidFill");if(fill==null){fill=d.createElementNS(A,"a:solidFill");props.insertBefore(fill,props.getFirstChild());}while(fill.hasChildNodes())fill.removeChild(fill.getFirstChild());Element color=d.createElementNS(A,"a:srgbClr");color.setAttribute("val",value.toUpperCase(Locale.ROOT));fill.appendChild(color);break;}
            case "bold":case "italic":case "underline":{if(!Set.of("true","false").contains(value))throw new IOException("Invalid style flag");String attr=key.equals("bold")?"b":key.equals("italic")?"i":"u";props.setAttribute(attr,key.equals("underline")?(value.equals("true")?"sng":"none"):(value.equals("true")?"1":"0"));break;}
            default:throw new IOException("Unsupported slide style");
        }
    }
    public static List<Map<String,Object>> preview(File src)throws Exception{return preview(src,true);}
    public static List<Map<String,Object>> preview(File src,boolean eager)throws Exception{
        List<Map<String,Object>> parts=new ArrayList<>();int total=0;
        try(ZipFile zip=new ZipFile(src)){
            List<? extends ZipEntry> files=Collections.list(zip.entries());
            files.sort(Comparator.comparing((ZipEntry e)->e.getName().replaceAll("[0-9]+(?=\\.xml$)","")).thenComparingInt(e->{String n=e.getName().replaceAll("^.*?([0-9]+)\\.xml$","$1");try{return Integer.parseInt(n);}catch(Exception ignored){return 0;}}));
            List<Map<String,Object>> sheetStyles=styles(zip);
            List<String> shared=new ArrayList<>();ZipEntry sharedPart=zip.getEntry("xl/sharedStrings.xml");if(sharedPart!=null)for(Element si:elements(parse(zip,sharedPart),S,"si"))shared.add(text(si,S,"t"));
            for(ZipEntry e:files){
                String name=e.getName();if(!part(name))continue;
                Document doc=parse(zip,e);
                Map<String,Element> editable=editable(doc,name,richShared(zip));
                List<Map<String,Object>> items=new ArrayList<>();
                List<String> merges=new ArrayList<>();
                Map<String,Double> widths=new LinkedHashMap<>(),heights=new LinkedHashMap<>();
                boolean sheet=name.startsWith("xl/");
                Map<String,Element> visible=new LinkedHashMap<>(editable);if(sheet)for(Element c:elements(doc,S,"c"))if(coordinate(c.getAttribute("r"))!=null)visible.putIfAbsent(c.getAttribute("r"),c);
                for(Map.Entry<String,Element> entry:visible.entrySet()){
                    Element el=entry.getValue();
                    String value=sheet?text(el,S,"t"):el.getTextContent();
                    if(sheet&&value.isEmpty())value=text(el,S,"v");
                    if(sheet&&"s".equals(el.getAttribute("t")))try{value=shared.get(Integer.parseInt(value));}catch(Exception ignored){value="";}
                    if(sheet&&!elements(el,S,"f").isEmpty()&&value.isEmpty())value="="+text(el,S,"f");
                    Map<String,Object> item=map("id",entry.getKey(),"text",value);if(sheet)try{item.put("style",Integer.parseInt(el.getAttribute("s")));}catch(NumberFormatException ignored){}items.add(item);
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
                Map<String,Object> info=map("part",name,"sheet",sheet,"items",items,"merges",merges,"widths",widths,"heights",heights);
                if(!sheet&&zip.getEntry(RichDocxV688.MODEL)!=null){
                    var rich=RichDocxV688.preview(doc);if(eager)RichDocxV688.attachMedia(rich,zip);else RichDocxV688.attachMediaRefs(rich,zip);if(!rich.isEmpty())info.put("richPages",rich);
                    var quality=zip.getEntry(RichDocxV688.QUALITY);
                    if(quality!=null){var stats=parse(zip,quality).getElementsByTagName("page");for(int j=0;j<Math.min(stats.getLength(),rich.size());j++)try{
                        Element q=(Element)stats.item(j);rich.get(j).put("editableWords",Integer.parseInt(q.getAttribute("editable")));rich.get(j).put("retainedWords",Integer.parseInt(q.getAttribute("retained")));
                    }catch(NumberFormatException ignored){}}

                }
                if(name.equals("word/document.xml")&&items.isEmpty()&&!info.containsKey("richPages")){
                    var images=wordRasterPages720(zip,doc);if(!images.isEmpty())info.put("richPages",images);
                }
                if(!sheet&&name.startsWith("ppt/slides/")&&(zip.getEntry("ppt/tospikRich703.xml")!=null||items.isEmpty())){
                    var rich=pptPreviewV703(zip,doc,name,editable);if(!rich.isEmpty())info.put("richPages",rich);
                }
                if(sheet){
                    String index=name.replaceAll("^xl/worksheets/sheet|\\.xml$","");
                    var sourceInfo=zip.getEntry("xl/tospikSource"+index+".xml");
                    var formMarker=zip.getEntry("xl/tospikForm"+index+".xml");
                    if(formMarker!=null){
                        info.put("physicalFormV697",true);
                        List<Map<String,Object>> formFields=new ArrayList<>();Set<String> seen=new HashSet<>();
                        // Older marker v1 and malformed optional indexes keep the worksheet usable.
                        if(formMarker.getSize()>=0&&formMarker.getSize()<=64*1024)try{
                            var marker=parse(zip,formMarker);var fields=marker.getElementsByTagName("field");
                            for(int j=0;j<Math.min(160,fields.getLength());j++){
                                Element field=(Element)fields.item(j);String ref=field.getAttribute("ref"),label=field.getAttribute("label"),kind=field.getAttribute("kind");
                                if(!editable.containsKey(ref)||!seen.add(ref)||!Set.of("line","box","check").contains(kind))continue;
                                formFields.add(map("ref",ref,"labelRef",visible.containsKey(label)?label:"","kind",kind));
                            }
                        }catch(Exception ignored){/* optional navigation metadata only */}
                        info.put("formFieldsV698",formFields);
                    }
                    var drawing=zip.getEntry("xl/drawings/drawing"+index+".xml");
                    var detail=zip.getEntry("xl/tospikDetail"+index+".xml");
                    if(detail!=null&&detail.getSize()>=0&&detail.getSize()<1024)try{int number=Integer.parseInt(parse(zip,detail).getDocumentElement().getAttribute("page"));if(number>0&&number<=100)info.put("detailFormPage",number);}catch(Exception ignored){}
                    var naturalMarker=zip.getEntry("xl/tospikNatural"+index+".xml");
                    if(naturalMarker!=null&&drawing==null&&naturalMarker.getSize()>=0&&naturalMarker.getSize()<1024)try{
                        if("2".equals(parse(zip,naturalMarker).getDocumentElement().getAttribute("version")))info.put("naturalForm",true);
                    }catch(Exception ignored){}
                    if(naturalMarker!=null&&drawing!=null){
                        String ns="http://schemas.openxmlformats.org/drawingml/2006/spreadsheetDrawing";List<Map<String,Object>> rules=new ArrayList<>();
                        for(Element anchor:elements(parse(zip,drawing),ns,"absoluteAnchor")){
                            var pos=elements(anchor,ns,"pos");var ext=elements(anchor,ns,"ext");var shapes=elements(anchor,ns,"sp");var colors=elements(anchor,A,"srgbClr");
                            if(pos.isEmpty()||ext.isEmpty()||shapes.size()!=1||colors.isEmpty()||rules.size()>=200)continue;
                            String color=colors.get(0).getAttribute("val");if(!color.matches("[0-9A-Fa-f]{6}"))continue;
                            double x=number703(pos.get(0),"x",-1)/9525,y=number703(pos.get(0),"y",-1)/9525,w=number703(ext.get(0),"cx",0)/9525,h=number703(ext.get(0),"cy",0)/9525;
                            if(x>=0&&y>=0&&w>0&&h>0&&x+w<=6000&&y+h<=8000&&h<=8)rules.add(map("x",x,"y",y,"w",w,"h",h,"color",color));
                        }
                        if(!rules.isEmpty()){info.put("naturalForm",true);info.put("sheetRules",rules);}
                    }

                    if(zip.getEntry("xl/tospikInline"+index+".xml")!=null&&drawing!=null){
                        String ns="http://schemas.openxmlformats.org/drawingml/2006/spreadsheetDrawing";
                        List<Map<String,Object>> objects=new ArrayList<>();
                        for(Element anchor:elements(parse(zip,drawing),ns,"oneCellAnchor")){
                            var from=elements(anchor,ns,"from");var ext=elements(anchor,ns,"ext");var blips=elements(anchor,A,"blip");
                            if(from.isEmpty()||ext.isEmpty()||blips.isEmpty())continue;
                            String id=blips.get(0).getAttributeNS("http://schemas.openxmlformats.org/officeDocument/2006/relationships","embed");
                            if(!id.matches("rId[1-9][0-9]*"))continue;
                            String media="xl/media/source"+index+"_"+id.substring(3);media=zip.getEntry(media+".png")!=null?media+".png":media+".jpg";
                            if(zip.getEntry(media)==null)continue;
                            Element origin=from.get(0);try{
                                int row=Integer.parseInt(text(origin,ns,"row")),col=Integer.parseInt(text(origin,ns,"col"));
                                double dx=Long.parseLong(text(origin,ns,"colOff"))/9525.0,dy=Long.parseLong(text(origin,ns,"rowOff"))/9525.0,w=Long.parseLong(ext.get(0).getAttribute("cx"))/9525.0,h=Long.parseLong(ext.get(0).getAttribute("cy"))/9525.0;
                                if(row>=0&&row<3000&&col>=0&&col<200&&dx>=0&&dy>=0&&w>0&&h>0&&w<=4000&&h<=4000)objects.add(map("kind","image","id",id,"mediaPath",media,"row",row,"col",col,"dx",dx,"dy",dy,"w",w,"h",h,"drawingPart",drawing.getName(),"rotation",drawingRotationV696(anchor),"cropV700",drawingCropV700(anchor)));
                            }catch(NumberFormatException ignored){}
                        }
                        for(Element anchor:elements(parse(zip,drawing),ns,"twoCellAnchor")){
                            var from=elements(anchor,ns,"from");var to=elements(anchor,ns,"to");var blips=elements(anchor,A,"blip");if(from.isEmpty()||to.isEmpty()||blips.isEmpty())continue;
                            String id=blips.get(0).getAttributeNS("http://schemas.openxmlformats.org/officeDocument/2006/relationships","embed");
                            if(!id.matches("rId[1-9][0-9]*"))continue;String media="xl/media/source"+index+"_"+id.substring(3);media=zip.getEntry(media+".png")!=null?media+".png":media+".jpg";if(zip.getEntry(media)==null)continue;
                            try{
                                Element origin=from.get(0),end=to.get(0);int row=Integer.parseInt(text(origin,ns,"row")),col=Integer.parseInt(text(origin,ns,"col")),er=Integer.parseInt(text(end,ns,"row")),ec=Integer.parseInt(text(end,ns,"col"));
                                if(row<0||col<0||er<=row||ec<=col||er>3000||ec>200)continue;
                                // Use the same cell dimensions in the Flutter canvas, not guessed EMU bounds.
                                objects.add(map("kind","image","id",id,"mediaPath",media,"row",row,"col",col,"endRow",er,"endCol",ec,"dx",0.0,"dy",0.0,"drawingPart",drawing.getName(),"rotation",drawingRotationV696(anchor),"cropV700",drawingCropV700(anchor)));
                            }catch(NumberFormatException ignored){}
                        }
                        if(!objects.isEmpty())info.put("inlineObjects",objects);
                        try{
                            var meta=parse(zip,zip.getEntry("xl/tospikInline"+index+".xml")).getDocumentElement();
                            int editableCount=Integer.parseInt(meta.getAttribute("editable")),retainedCount=Integer.parseInt(meta.getAttribute("retained"));
                            if(editableCount>=0&&retainedCount>=0){info.put("editableWords",editableCount);info.put("retainedWords",retainedCount);}
                        }catch(NumberFormatException ignored){}
                    }
                    var sheetViews=elements(doc,S,"sheetView");if(!sheetViews.isEmpty()&&"0".equals(sheetViews.get(0).getAttribute("showGridLines")))info.put("hideGridLines",true);
                    if(!elements(doc,S,"pageSetUpPr").isEmpty()&&"1".equals(elements(doc,S,"pageSetUpPr").get(0).getAttribute("fitToPage")))info.put("fitPage",true);

                    if(sourceInfo!=null&&drawing!=null){
                        Element meta=parse(zip,sourceInfo).getDocumentElement();
                        double pw=Double.parseDouble(meta.getAttribute("width")),ph=Double.parseDouble(meta.getAttribute("height"));
                        if(pw>0&&ph>0&&pw<=1101&&ph<=1101){
                            String ns="http://schemas.openxmlformats.org/drawingml/2006/spreadsheetDrawing";
                            List<Map<String,Object>> objects=new ArrayList<>();
                            for(Element anchor:elements(parse(zip,drawing),ns,"absoluteAnchor")){
                                var pos=elements(anchor,ns,"pos");var ext=elements(anchor,ns,"ext");var blips=elements(anchor,A,"blip");if(pos.isEmpty()||ext.isEmpty()||blips.isEmpty())continue;
                                String id=blips.get(0).getAttributeNS("http://schemas.openxmlformats.org/officeDocument/2006/relationships","embed");
                                if(!id.matches("rId[1-9][0-9]*"))continue;
                                String media="xl/media/source"+index+"_"+id.substring(3);media=zip.getEntry(media+".png")!=null?media+".png":media+".jpg";
                                if(zip.getEntry(media)==null)continue;
                                double x=Double.parseDouble(pos.get(0).getAttribute("x"))/9525,y=Double.parseDouble(pos.get(0).getAttribute("y"))/9525,w=Double.parseDouble(ext.get(0).getAttribute("cx"))/9525,h=Double.parseDouble(ext.get(0).getAttribute("cy"))/9525;
                                if(x>=0&&y>=0&&w>0&&h>0&&x+w<=pw+1&&y+h<=ph+1)objects.add(map("kind","image","id",id,"mediaPath",media,"x",x,"y",y,"w",w,"h",h));
                            }
                            info.put("sourceView",true);info.put("sourceIndex",parts.stream().filter(p->Boolean.TRUE.equals(p.get("sourceView"))).count()+1);info.put("richPages",Collections.singletonList(map("width",pw,"height",ph,"objects",objects)));
                        }
                    }
                }
                if(sheet){info.put("styles",sheetStyles);List<String> locked=new ArrayList<>();for(Element cell:elements(doc,S,"c"))if(!editable.containsKey(cell.getAttribute("r")))locked.add(cell.getAttribute("r"));info.put("locked",locked);}
                parts.add(info);
            }
        }
        if(parts.isEmpty()||parts.stream().allMatch(p->((List<?>)p.get("items")).isEmpty()&&!p.containsKey("richPages")))throw new IOException("Düzenlenebilir metin bulunamadı.");
        return parts;
    }
    // Our page-layout DOCX exporter: each inline page image has its own relationship.
    private static List<Map<String,Object>> wordRasterPages720(ZipFile zip,Document doc)throws Exception{
        String wp="http://schemas.openxmlformats.org/drawingml/2006/wordprocessingDrawing";
        ZipEntry rels=zip.getEntry("word/_rels/document.xml.rels");if(rels==null)return List.of();
        Map<String,String> media=new HashMap<>();
        for(Element rel:elements(parse(zip,rels),"http://schemas.openxmlformats.org/package/2006/relationships","Relationship")){
            String target=rel.getAttribute("Target");
            if(rel.getAttribute("Type").equals(R703+"/image")&&target.matches("media/page_[1-9][0-9]*[.]jpg")&&zip.getEntry("word/"+target)!=null)media.put(rel.getAttribute("Id"),"word/"+target);
        }
        List<Map<String,Object>> pages=new ArrayList<>();
        for(Element inline:elements(doc,wp,"inline")){
            Element extent=first703(inline,wp,"extent"),blip=first703(inline,A,"blip");
            double w=number703(extent,"cx",0)/12700,h=number703(extent,"cy",0)/12700;
            if(blip==null||w<=0||h<=0||w>3000||h>3000)continue;
            String id=blip.getAttributeNS(R703,"embed"),path=media.get(id);if(path==null)continue;
            pages.add(map("width",w,"height",h,"objects",List.of(map("kind","image","id",id,"mediaPath",path,"x",0.0,"y",0.0,"w",w,"h",h))));
            if(pages.size()>300)throw new IOException("Office preview page limit");
        }
        return pages;
    }
    private static int[] coordinate(String ref){if(ref==null||!ref.matches("[A-Z]{1,3}[1-9][0-9]{0,6}"))return null;int c=0,i=0;while(i<ref.length()&&Character.isLetter(ref.charAt(i)))c=c*26+ref.charAt(i++)-'A'+1;return new int[]{Integer.parseInt(ref.substring(i)),c};}
    private static Element blankCell(Document doc,String ref)throws IOException{
        int[] rc=coordinate(ref);if(rc==null||rc[0]>3000||rc[1]>200)return null;
        int maxRow=0,maxCol=0;for(Element c:elements(doc,S,"c")){String old=c.getAttribute("r");if(old.equals(ref))return null;int[] p=coordinate(old);if(p!=null){maxRow=Math.max(maxRow,p[0]);maxCol=Math.max(maxCol,p[1]);}}
        if(rc[0]>maxRow||rc[1]>maxCol)return null;
        for(Element m:elements(doc,S,"mergeCell")){String[] r=m.getAttribute("ref").split(":");if(r.length!=2)continue;int[] a=coordinate(r[0]),b=coordinate(r[1]);if(a!=null&&b!=null&&rc[0]>=a[0]&&rc[0]<=b[0]&&rc[1]>=a[1]&&rc[1]<=b[1]&&!(rc[0]==a[0]&&rc[1]==a[1]))return null;}
        var lists=elements(doc,S,"sheetData");if(lists.isEmpty())return null;Element data=lists.get(0),row=null;
        for(Element r:elements(data,S,"row")){int n;try{n=Integer.parseInt(r.getAttribute("r"));}catch(Exception e){continue;}if(n==rc[0]){row=r;break;}if(n>rc[0]){row=doc.createElementNS(S,"row");row.setAttribute("r",Integer.toString(rc[0]));data.insertBefore(row,r);break;}}
        if(row==null){row=doc.createElementNS(S,"row");row.setAttribute("r",Integer.toString(rc[0]));data.appendChild(row);}
        Element cell=doc.createElementNS(S,"c");cell.setAttribute("r",ref);for(Element c:elements(row,S,"c")){int[] p=coordinate(c.getAttribute("r"));if(p!=null&&p[1]>rc[1]){row.insertBefore(cell,c);return cell;}}row.appendChild(cell);return cell;
    }
    /** Format editing for our generated text boxes, preserving their media
     * and anchors. Other document formats still use the existing text editor. */
    private static Element direct(Element parent,String name){
        for(Node n=parent.getFirstChild();n!=null;n=n.getNextSibling())if(n instanceof Element&&W.equals(n.getNamespaceURI())&&name.equals(n.getLocalName()))return (Element)n;
        return null;
    }
    private static Element wordProperty(Document d,Element parent,String name){
        Element e=direct(parent,name);if(e==null){e=d.createElementNS(W,"w:"+name);parent.appendChild(e);}return e;
    }
    private static void wordVal(Element e,String value){e.setAttributeNS(W,"w:val",value);}
    private static void styleRich(Document d,Element t,String key,String value)throws IOException{
        if(t==null||!(t.getParentNode() instanceof Element))throw new IOException("Unknown text object");
        Element run=(Element)t.getParentNode();if(!W.equals(run.getNamespaceURI())||!"r".equals(run.getLocalName()))throw new IOException("Unsupported text run");
        if("alignment".equals(key)){
            if(!Arrays.asList("left","center","right","both").contains(value)||!(run.getParentNode() instanceof Element))throw new IOException("Invalid alignment");
            Element par=(Element)run.getParentNode();if(!"p".equals(par.getLocalName()))throw new IOException("Unsupported paragraph");
            Element props=direct(par,"pPr");if(props==null){props=d.createElementNS(W,"w:pPr");par.insertBefore(props,par.getFirstChild());}
            wordVal(wordProperty(d,props,"jc"),value);return;
        }
        Element props=direct(run,"rPr");if(props==null){props=d.createElementNS(W,"w:rPr");run.insertBefore(props,run.getFirstChild());}
        switch(key){
            case "font":
                if(value.length()<1||value.length()>80||!value.matches("[\\p{L}\\p{N} ._-]+"))throw new IOException("Invalid font");
                Element font=wordProperty(d,props,"rFonts");for(String name:new String[]{"ascii","hAnsi","eastAsia","cs"})font.setAttributeNS(W,"w:"+name,value);break;
            case "size":
                double size;try{size=Double.parseDouble(value);}catch(NumberFormatException e){throw new IOException("Invalid size");}
                if(!Double.isFinite(size)||size<4||size>144)throw new IOException("Invalid size");
                wordVal(wordProperty(d,props,"sz"),Long.toString(Math.round(size*2)));break;
            case "color":
                if(!value.matches("[0-9A-Fa-f]{6}"))throw new IOException("Invalid color");wordVal(wordProperty(d,props,"color"),value.toUpperCase(Locale.ROOT));break;
            case "bold":case "italic":case "underline":
                if(!"true".equals(value)&&!"false".equals(value))throw new IOException("Invalid style flag");
                String tag=key.equals("bold")?"b":key.equals("italic")?"i":"u";
                Element prior=direct(props,tag);if(prior!=null)props.removeChild(prior);
                if("true".equals(value)){Element e=wordProperty(d,props,tag);if(tag.equals("u"))wordVal(e,"single");}break;
            default:throw new IOException("Unknown style property");
        }
    }
    private static Element sheetProp(Document d,Element parent,String key){
        for(Node n=parent.getFirstChild();n!=null;n=n.getNextSibling())if(n instanceof Element&&S.equals(n.getNamespaceURI())&&key.equals(n.getLocalName()))return (Element)n;
        Element e=d.createElementNS(S,key);parent.appendChild(e);return e;
    }
    private static void sheetFlag(Document d,Element font,String tag,String value)throws IOException{
        if(!"true".equals(value)&&!"false".equals(value))throw new IOException("Invalid style flag");
        var existing=first(font,tag);if(existing!=null)existing.getParentNode().removeChild(existing);
        if("true".equals(value))sheetProp(d,font,tag);
    }
    private static void sheetColor(Document d,Element parent,String tag,String value)throws IOException{
        if(!value.matches("[0-9A-Fa-f]{6}"))throw new IOException("Invalid color");
        Element e=sheetProp(d,parent,tag);
        while(e.getAttributes().getLength()>0)e.removeAttributeNode((Attr)e.getAttributes().item(0));
        e.setAttribute("rgb","FF"+value.toUpperCase(Locale.ROOT));
    }
    /** Clone styles instead of mutating shared styles used by unrelated cells. */
    private static void styleSheet(Document styles,Element cell,Map<String,String> edits)throws IOException{
        Element root=styles.getDocumentElement(),xfs=first(root,"cellXfs"),fonts=first(root,"fonts"),fills=first(root,"fills");
        if(xfs==null||fonts==null||fills==null)throw new IOException("Unsupported workbook stylesheet");
        var cells=elements(xfs,S,"xf");Element base=at(cells,attr(cell,"s","0"));
        if(base==null||cells.size()>30000)throw new IOException("Invalid or excessive workbook styles");
        Element xf=(Element)base.cloneNode(true);
        var original=elements(fonts,S,"font");Element old=at(original,attr(base,"fontId","0"));
        if(old==null)throw new IOException("Invalid workbook font");
        Element font=(Element)old.cloneNode(true);boolean fontChanged=false;
        for(var e:edits.entrySet()){
            String value=e.getValue();switch(e.getKey()){
                case "font":if(value.length()<1||value.length()>80||!value.matches("[\\p{L}\\p{N} ._-]+"))throw new IOException("Invalid font");sheetProp(styles,font,"name").setAttribute("val",value);fontChanged=true;break;
                case "size":double size;try{size=Double.parseDouble(value);}catch(NumberFormatException ex){throw new IOException("Invalid size");}if(!Double.isFinite(size)||size<4||size>144)throw new IOException("Invalid size");sheetProp(styles,font,"sz").setAttribute("val",Double.toString(size));fontChanged=true;break;
                case "bold":case "italic":case "underline":sheetFlag(styles,font,e.getKey().equals("bold")?"b":e.getKey().equals("italic")?"i":"u",value);fontChanged=true;break;
                case "color":sheetColor(styles,font,"color",value);fontChanged=true;break;
                case "alignment":if(!List.of("left","center","right","both").contains(value))throw new IOException("Invalid alignment");sheetProp(styles,xf,"alignment").setAttribute("horizontal",value.equals("both")?"justify":value);xf.setAttribute("applyAlignment","1");break;
                case "wrap":
                    if(!Set.of("true","false").contains(value))throw new IOException("Invalid wrap flag");
                    sheetProp(styles,xf,"alignment").setAttribute("wrapText",value.equals("true")?"1":"0");xf.setAttribute("applyAlignment","1");break;
                case "borders":
                    int mask;try{mask=Integer.parseInt(value);}catch(NumberFormatException ex){throw new IOException("Invalid borders");}
                    if(mask<0||mask>15)throw new IOException("Invalid borders");
                    Element borders=first(root,"borders");if(borders==null)throw new IOException("Missing border styles");
                    var existingBorders=elements(borders,S,"border");Element originalBorder=at(existingBorders,attr(base,"borderId","0"));if(originalBorder==null||existingBorders.size()>30000)throw new IOException("Invalid border styles");
                    Element cloned=(Element)originalBorder.cloneNode(true);
                    String[] sides={"left","right","top","bottom"};
                    for(int i=0;i<4;i++){
                        Element side=first(cloned,sides[i]);
                        if(side==null){
                            side=styles.createElementNS(S,sides[i]);Node before=null;
                            // Insert in OOXML edge order before later edges/diagonal/inside borders.
                            List<String> order=List.of("start","end","left","right","top","bottom","diagonal","vertical","horizontal");
                            for(Node n=cloned.getFirstChild();n!=null;n=n.getNextSibling())if(n instanceof Element&&order.indexOf(n.getLocalName())>order.indexOf(sides[i])){before=n;break;}
                            cloned.insertBefore(side,before);
                        }
                        if((mask&(1<<i))!=0){if(side.getAttribute("style").isEmpty()||"none".equals(side.getAttribute("style"))){side.setAttribute("style","thin");sheetColor(styles,side,"color","000000");}}
                        else{side.removeAttribute("style");Element color=first(side,"color");if(color!=null)side.removeChild(color);}
                    }
                    int bi=existingBorders.size();borders.appendChild(cloned);borders.setAttribute("count",Integer.toString(bi+1));xf.setAttribute("borderId",Integer.toString(bi));xf.setAttribute("applyBorder","1");break;
                case "fill":
                    Element fill=styles.createElementNS(S,"fill");Element pattern=sheetProp(styles,fill,"patternFill");pattern.setAttribute("patternType","solid");sheetColor(styles,pattern,"fgColor",value);sheetProp(styles,pattern,"bgColor").setAttribute("indexed","64");
                    int fi=elements(fills,S,"fill").size();fills.appendChild(fill);fills.setAttribute("count",Integer.toString(fi+1));xf.setAttribute("fillId",Integer.toString(fi));xf.setAttribute("applyFill","1");break;
                default:throw new IOException("Unknown cell style property");
            }
        }
        if(fontChanged){int i=original.size();fonts.appendChild(font);fonts.setAttribute("count",Integer.toString(i+1));xf.setAttribute("fontId",Integer.toString(i));xf.setAttribute("applyFont","1");}
        xfs.appendChild(xf);xfs.setAttribute("count",Integer.toString(cells.size()+1));cell.setAttribute("s",Integer.toString(cells.size()));
    }
    private static final String D696="http://schemas.openxmlformats.org/drawingml/2006/spreadsheetDrawing";
    private static final String R696="http://schemas.openxmlformats.org/officeDocument/2006/relationships";
    private static double drawingRotationV696(Element anchor){
        var transforms=elements(anchor,A,"xfrm");
        if(transforms.isEmpty())return 0;
        try{return Long.parseLong(transforms.get(0).getAttribute("rot"))/60000.0;}catch(NumberFormatException e){return 0;}
    }
    /** DrawingML source crop in 1/1000 percent; no image resampling. */
    private static List<Integer> drawingCropV700(Element anchor){
        var rects=elements(anchor,A,"srcRect");if(rects.size()!=1)return List.of(0,0,0,0);
        List<Integer> result=new ArrayList<>();
        try{for(String side:List.of("l","t","r","b")){String v=rects.get(0).getAttribute(side);result.add(v.isEmpty()?0:Integer.parseInt(v));}
            if(result.stream().anyMatch(v->v<0||v>99999)||result.get(0)+result.get(2)>=100000||result.get(1)+result.get(3)>=100000)return List.of(0,0,0,0);
            return result;
        }catch(NumberFormatException e){return List.of(0,0,0,0);}
    }
    private static void applyCropV700(Document doc,Element pic,String[] values)throws IOException{
        int[] crop=new int[4];for(int i=0;i<4;i++){crop[i]=Integer.parseInt(values[i+7]);if(crop[i]<0||crop[i]>90000)throw new IOException("Outside crop bounds");}
        if(crop[0]+crop[2]>95000||crop[1]+crop[3]>95000)throw new IOException("Crop leaves too little image");
        var fills=elements(pic,D696,"blipFill");if(fills.size()!=1)throw new IOException("Unsupported image fill");
        Element fill=fills.get(0);var rects=elements(fill,A,"srcRect");if(rects.size()>1)throw new IOException("Ambiguous image crop");
        Element rect;
        if(rects.isEmpty()){
            rect=doc.createElementNS(A,"a:srcRect");var blips=elements(fill,A,"blip");
            if(blips.size()!=1||blips.get(0).getParentNode()!=fill)throw new IOException("Unsupported image fill");
            fill.insertBefore(rect,blips.get(0).getNextSibling());
        }else rect=rects.get(0);
        String[] sides={"l","t","r","b"};for(int i=0;i<4;i++)rect.setAttribute(sides[i],Integer.toString(crop[i]));
    }
    private static void childValueV696(Element e,String name,long value)throws IOException{
        var all=elements(e,D696,name);if(all.size()!=1)throw new IOException("Invalid anchor marker");all.get(0).setTextContent(Long.toString(value));
    }
    /** Only our editable inline drawings, by their unique relationship ID.
     * A modified anchor becomes a native one-cell picture with exact pixel extent. */
    private static void editDrawingsV696(Document doc,Map<?,?> edits)throws Exception{
        if(edits.size()>200)throw new IOException("Too many image edits");
        for(var e:edits.entrySet()){
            if(!(e.getKey() instanceof String id)||!id.matches("rId[1-9][0-9]*")||!(e.getValue() instanceof String value))throw new IOException("Invalid picture edit");
            List<Element> matches=new ArrayList<>();
            for(String type:List.of("oneCellAnchor","twoCellAnchor"))for(var anchor:elements(doc,D696,type)){
                var blips=elements(anchor,A,"blip");if(blips.size()==1&&id.equals(blips.get(0).getAttributeNS(R696,"embed")))matches.add(anchor);
            }
            if(matches.size()!=1)throw new IOException("Picture is missing or ambiguous");
            Element anchor=matches.get(0);
            if(value.equals("delete")){anchor.getParentNode().removeChild(anchor);continue;}
            String[] v=value.split(",",-1);if(v.length!=7&&v.length!=11)throw new IOException("Invalid drawing geometry");
            int row=Integer.parseInt(v[0]),col=Integer.parseInt(v[1]),rot=Integer.parseInt(v[6]);
            double dx=Double.parseDouble(v[2]),dy=Double.parseDouble(v[3]),w=Double.parseDouble(v[4]),h=Double.parseDouble(v[5]);
            if(row<0||row>=3000||col<0||col>=200||!Double.isFinite(dx+dy+w+h)||dx<0||dy<0||dx>4000||dy>4000||w<1||h<1||w>4000||h>4000||rot<0||rot>=360)throw new IOException("Outside drawing bounds");
            var from=elements(anchor,D696,"from");var pics=elements(anchor,D696,"pic");var clients=elements(anchor,D696,"clientData");
            if(from.size()!=1||pics.size()!=1||clients.size()!=1)throw new IOException("Unsupported picture structure");
            Element marker=from.get(0),pic=pics.get(0);
            if(v.length==11)applyCropV700(doc,pic,v);
            childValueV696(marker,"row",row);childValueV696(marker,"col",col);childValueV696(marker,"colOff",Math.round(dx*9525));childValueV696(marker,"rowOff",Math.round(dy*9525));
            long cx=Math.round(w*9525),cy=Math.round(h*9525);
            Element fresh=doc.createElementNS(D696,"xdr:oneCellAnchor"),ext=doc.createElementNS(D696,"xdr:ext");
            ext.setAttribute("cx",Long.toString(cx));ext.setAttribute("cy",Long.toString(cy));
            var transforms=elements(pic,A,"xfrm");if(transforms.size()!=1)throw new IOException("Unsupported picture transform");
            Element xfrm=transforms.get(0);xfrm.setAttribute("rot",Long.toString(rot*60000L));
            var dimensions=elements(xfrm,A,"ext");if(dimensions.size()!=1)throw new IOException("Missing picture extent");
            dimensions.get(0).setAttribute("cx",Long.toString(cx));dimensions.get(0).setAttribute("cy",Long.toString(cy));
            fresh.appendChild(marker);fresh.appendChild(ext);fresh.appendChild(pic);fresh.appendChild(clients.get(0));
            anchor.getParentNode().replaceChild(fresh,anchor);
        }
    }
    public static void save(File src,File target,Map<?,?> changes)throws Exception{
        if(src.getCanonicalFile().equals(target.getCanonicalFile())||target.exists())throw new IOException("Output must be a new copy");
        File tmp=File.createTempFile("office-edit-", ".tmp",target.getAbsoluteFile().getParentFile());
        try{saveInternal(src,tmp,changes);validateArchiveV700(src,tmp,changes);try(RandomAccessFile synced=new RandomAccessFile(tmp,"rw")){synced.getFD().sync();}if(!tmp.renameTo(target))throw new IOException("Cannot publish edited copy");}finally{tmp.delete();}
    }
    private static void validateArchiveV700(File src,File target,Map<?,?> changes)throws Exception{
        try(ZipFile a=new ZipFile(src);ZipFile b=new ZipFile(target)){
            Set<String> names=new HashSet<>();Set<String> modified=new HashSet<>();
            for(Object key:changes.keySet())if(key instanceof String)modified.add((String)key);
            // Derived stylesheet and rich Word preview model may be rewritten by existing editor paths.
            if(changes.entrySet().stream().anyMatch(e->e.getKey() instanceof String&&((String)e.getKey()).startsWith("xl/worksheets/")&&e.getValue() instanceof Map&&((Map<?,?>)e.getValue()).keySet().stream().anyMatch(k->k instanceof String&&((String)k).contains("@"))))modified.add("xl/styles.xml");
            if(changes.containsKey("word/document.xml")&&a.getEntry(RichDocxV688.MODEL)!=null)modified.add(RichDocxV688.MODEL);
            byte[] buf=new byte[65536];long total=0;
            for(var original:Collections.list(a.entries())){
                String name=original.getName();if(!names.add(name))throw new IOException("Duplicate archive part");
                ZipEntry e=b.getEntry(name);if(e==null)throw new IOException("Missing archive part");
                if(!modified.contains(name)&&(original.getSize()!=e.getSize()||original.getCrc()!=e.getCrc()))throw new IOException("Unchanged archive part differs");
                CRC32 crc=new CRC32();long size=0;
                try(InputStream in=b.getInputStream(e)){int n;while((n=in.read(buf))!=-1){size+=n;total+=n;if(size>200L*1024*1024||total>300L*1024*1024)throw new IOException("Office archive too large");crc.update(buf,0,n);}}
                if(size!=e.getSize()||crc.getValue()!=e.getCrc())throw new IOException("Invalid saved archive checksum");
            }
            if(b.size()!=names.size())throw new IOException("Unexpected archive part");
        }
    }
    private static void saveInternal(File src,File target,Map<?,?> changes)throws Exception{
        if(src.getCanonicalFile().equals(target.getCanonicalFile()))throw new IOException("Output must be a copy");
        if(changes.size()>50)throw new IOException("Too many parts");
        Set<Object> remaining=new HashSet<>(changes.keySet());long bytes=0;
        try(ZipFile zip=new ZipFile(src);ZipOutputStream out=new ZipOutputStream(new FileOutputStream(target))){
            String richModel=null;boolean regenerate=zip.getEntry(RichDocxV688.MODEL)!=null&&changes.containsKey("word/document.xml");
            boolean sheetStyleEdits=changes.entrySet().stream().anyMatch(e->e.getKey() instanceof String&&((String)e.getKey()).startsWith("xl/worksheets/")&&e.getValue() instanceof Map&&((Map<?,?>)e.getValue()).keySet().stream().anyMatch(k->k instanceof String&&((String)k).contains("@")));
            Document sheetStyles=null;
            if(sheetStyleEdits){var entry=zip.getEntry("xl/styles.xml");if(entry==null)throw new IOException("Workbook stylesheet missing");sheetStyles=parse(zip,entry);}

            Enumeration<? extends ZipEntry> list=zip.entries();
            while(list.hasMoreElements()){
                ZipEntry old=list.nextElement();String name=old.getName();if(regenerate&&name.equals(RichDocxV688.MODEL)||sheetStyleEdits&&name.equals("xl/styles.xml"))continue;
                if(old.getSize()<0||old.getSize()>200L*1024*1024)throw new IOException("Office archive entry too large");
                bytes+=old.getSize();if(bytes>300L*1024*1024)throw new IOException("Office archive too large");
                out.putNextEntry(new ZipEntry(name));
                if(changes.containsKey(name)&&name.matches("xl/drawings/drawing[1-9][0-9]*[.]xml")){
                    String index=name.substring("xl/drawings/drawing".length(),name.length()-4);
                    if(zip.getEntry("xl/tospikInline"+index+".xml")==null||!(changes.get(name) instanceof Map))throw new IOException("Unsupported drawing part");
                    Document drawing=parse(zip,old);editDrawingsV696(drawing,(Map<?,?>)changes.get(name));
                    TransformerFactory.newInstance().newTransformer().transform(new DOMSource(drawing),new StreamResult(out));remaining.remove(name);
                }else if(changes.containsKey(name)){
                    if(!part(name)||!(changes.get(name) instanceof Map))throw new IOException("Invalid edit part");
                    Document doc=parse(zip,old);Map<String,Element> editable=editable(doc,name,richShared(zip));
                    Map<?,?> edits=(Map<?,?>)changes.get(name);Map<String,Map<String,String>> cellFormats=new LinkedHashMap<>();if(edits.size()>16000)throw new IOException("Too many edits");
                    for(Map.Entry<?,?> edit:edits.entrySet()){
                        if(edit.getKey() instanceof String&&((String)edit.getKey()).contains("@")){
                            String[] key=((String)edit.getKey()).split("@",-1);
                            if(key.length!=2||!(edit.getValue() instanceof String))throw new IOException("Invalid format edit");
                            if(name.startsWith("xl/worksheets/")){cellFormats.computeIfAbsent(key[0],k->new LinkedHashMap<>()).put(key[1],(String)edit.getValue());continue;}
                            if(name.startsWith("ppt/slides/")&&zip.getEntry("ppt/tospikRich703.xml")!=null){
                                if(key[1].equals("pictureV705"))editPptPictureV705(zip,doc,name,editable,key[0],(String)edit.getValue());
                                else stylePptV703(doc,editable.get(key[0]),key[1],(String)edit.getValue());continue;}
                            if(!regenerate||!name.equals("word/document.xml"))throw new IOException("Unsupported format edit");
                            styleRich(doc,editable.get(key[0]),key[1],(String)edit.getValue());continue;
                        }
                        Element el=editable.get(edit.getKey());
                        if(el==null&&name.startsWith("xl/")&&edit.getKey() instanceof String)el=blankCell(doc,(String)edit.getKey());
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
                    if(!cellFormats.isEmpty()){
                        if(sheetStyles==null)throw new IOException("Workbook stylesheet missing");
                        Map<String,Element> safe=editable(doc,name,richShared(zip));for(var format:cellFormats.entrySet()){
                            Element cell=safe.get(format.getKey());if(cell==null)cell=blankCell(doc,format.getKey());if(cell==null)throw new IOException("Cell is not editable");
                            styleSheet(sheetStyles,cell,format.getValue());
                        }
                    }
                    if(regenerate&&name.equals("word/document.xml"))richModel=RichDocxV688.modelXml(doc);
                    TransformerFactory.newInstance().newTransformer().transform(new DOMSource(doc),new StreamResult(out));
                    remaining.remove(name);
                }else if(!old.isDirectory())try(InputStream in=zip.getInputStream(old)){
                    byte[] buf=new byte[16384];int n;long actual=0;
                    while((n=in.read(buf))!=-1){actual+=n;if(actual>old.getSize())throw new IOException("Invalid archive length");out.write(buf,0,n);}
                }
                out.closeEntry();
            }
            if(!remaining.isEmpty())throw new IOException("Unknown part");
            if(sheetStyleEdits){out.putNextEntry(new ZipEntry("xl/styles.xml"));TransformerFactory.newInstance().newTransformer().transform(new DOMSource(sheetStyles),new StreamResult(out));out.closeEntry();}
            if(regenerate&&richModel!=null){out.putNextEntry(new ZipEntry(RichDocxV688.MODEL));out.write(richModel.getBytes(java.nio.charset.StandardCharsets.UTF_8));out.closeEntry();}
        }catch(Exception e){target.delete();throw e;}
    }
}
