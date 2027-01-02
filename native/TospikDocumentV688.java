import java.util.*;

/** A page-space document representation used by the local Office routes.
 * Pixels are never embedded in the model; media refers to packaged local assets.
 * Coordinates are top-left in page units, rotation is clockwise. */
public final class TospikDocumentV688 {
    private TospikDocumentV688() {}
    public enum Source { NATIVE_PDF, OCR, USER, LAYOUT_INPUT }
    public static final class Box {
        public final double x,y,width,height;
        public Box(double x,double y,double width,double height){if(!Double.isFinite(x+y+width+height)||x<0||y<0||width<=0||height<=0)throw new IllegalArgumentException("Invalid document box");this.x=x;this.y=y;this.width=width;this.height=height;}
    }
    public static final class Text {
        public final String id,value,font,color,alignment,engine;public final Box box;public final double size,confidence;public final boolean bold,italic,underline;public final Source source;public final int order;
        public Text(String id,String value,Box box,String font,double size,String color,boolean bold,boolean italic,boolean underline,String alignment,double confidence,Source source,String engine,int order){Objects.requireNonNull(id);Objects.requireNonNull(value);Objects.requireNonNull(box);Objects.requireNonNull(source);if(!Double.isFinite(size)||size<=0||!color.matches("[0-9A-Fa-f]{6}")||!Double.isFinite(confidence)||confidence< -1||confidence>1)throw new IllegalArgumentException("Invalid document text");this.id=id;this.value=value;this.box=box;this.font=font;this.size=size;this.color=color;this.bold=bold;this.italic=italic;this.underline=underline;this.alignment=alignment;this.confidence=confidence;this.source=source;this.engine=engine;this.order=order;}
        public OfficeDocuments.PositionedText positioned(){return new OfficeDocuments.PositionedText(value,box.x,box.y,box.width,box.height,size,font,bold,italic);}
    }
    public static final class Media {
        public final String id,localRef;public final Box box;
        public Media(String id,Box box,String localRef){Objects.requireNonNull(id);Objects.requireNonNull(box);if(localRef==null||!localRef.matches("[A-Za-z0-9_/-]+\\.(png|jpg|jpeg)")||localRef.startsWith("/")||localRef.contains(".."))throw new IllegalArgumentException("Invalid media reference");this.id=id;this.box=box;this.localRef=localRef;}
    }
    /** Native solid rectangle, used for clean reconstructed form rules and fills. */
    public static final class Shape {
        public final String id,color;public final Box box;
        public Shape(String id,Box box,String color){this.id=Objects.requireNonNull(id);this.box=Objects.requireNonNull(box);if(color==null||!color.matches("[0-9A-Fa-f]{6}"))throw new IllegalArgumentException("Invalid shape color");this.color=color;}
    }
    public static final class Page {
        public final String id;public final double width,height;public final int rotation;
        public final List<Text> text;public final List<Media> media;public final List<Shape> shapes;
        public Page(String id,double width,double height,int rotation,List<Text> text,List<Media> media){this(id,width,height,rotation,text,media,List.of());}
        public Page(String id,double width,double height,int rotation,List<Text> text,List<Media> media,List<Shape> shapes){
            if(!Double.isFinite(width+height)||width<=0||height<=0||width>100000||height>100000||rotation%90!=0||text.size()>60000||media.size()>300)throw new IllegalArgumentException("Invalid page");
            this.id=Objects.requireNonNull(id);this.width=width;this.height=height;this.rotation=rotation;this.text=Collections.unmodifiableList(new ArrayList<>(text));this.media=Collections.unmodifiableList(new ArrayList<>(media));if(shapes.size()>2000)throw new IllegalArgumentException("Shape limit");this.shapes=List.copyOf(shapes);for(Shape shape:shapes)validate(shape.box);
            Set<String> ids=new HashSet<>();for(Text t:text){if(!ids.add(t.id))throw new IllegalArgumentException("Duplicate id");validate(t.box);}for(Media m:media){if(!ids.add(m.id))throw new IllegalArgumentException("Duplicate id");validate(m.box);}
        }
        private void validate(Box b){if(b.x+b.width>width+2||b.y+b.height>height+2)throw new IllegalArgumentException("Element outside page");}
        public List<OfficeDocuments.PositionedText> positioned(){List<OfficeDocuments.PositionedText> out=new ArrayList<>();for(Text t:text)out.add(t.positioned());return out;}
        public OfficeDocuments.LayoutPage layout(){return new OfficeDocuments.LayoutPage(width,height,positioned());}
    }
    public static Page page(String id,double width,double height,List<OfficeDocuments.PositionedText> fragments,Source source,String engine){
        List<Text> text=new ArrayList<>();int n=0;
        for(var f:fragments){
            if(f.text==null||f.text.isBlank()||!Double.isFinite(f.x+f.y+f.w+f.h+f.size)||f.w<=0||f.h<=0||f.size<=0)continue;
            double x=Math.max(0,f.x),y=Math.max(0,f.y),r=Math.min(width,f.x+f.w),b=Math.min(height,f.y+f.h);
            if(r<=x||b<=y)continue;
            text.add(new Text(id+"-t"+(++n),f.text,new Box(x,y,r-x,b-y),f.family,f.size,"000000",f.bold,f.italic,false,"left",-1,source,engine,n));
        }
        return new Page(id,width,height,0,text,Collections.emptyList());
    }
    public static Map<String,Object> map(Page p){
        List<Map<String,Object>> text=new ArrayList<>(),media=new ArrayList<>();
        for(Text t:p.text){Map<String,Object> m=box(t.box);m.put("id",t.id);m.put("text",t.value);m.put("font",t.font);m.put("size",t.size);m.put("color",t.color);m.put("bold",t.bold);m.put("italic",t.italic);m.put("underline",t.underline);m.put("alignment",t.alignment);m.put("confidence",t.confidence);m.put("source",t.source.name());m.put("engine",t.engine);m.put("order",t.order);text.add(m);}
        for(Media a:p.media){Map<String,Object> m=box(a.box);m.put("id",a.id);m.put("ref",a.localRef);media.add(m);}
        Map<String,Object> out=new LinkedHashMap<>();out.put("id",p.id);out.put("width",p.width);out.put("height",p.height);out.put("rotation",p.rotation);out.put("text",text);out.put("media",media);return out;
    }
    private static Map<String,Object> box(Box b){Map<String,Object> m=new LinkedHashMap<>();m.put("x",b.x);m.put("y",b.y);m.put("w",b.width);m.put("h",b.height);return m;}
}
