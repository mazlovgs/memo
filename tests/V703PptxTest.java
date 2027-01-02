import java.awt.*;
import java.awt.image.BufferedImage;
import java.io.*;
import java.nio.file.Files;
import java.util.*;
import java.util.List;
import java.util.zip.*;
import javax.imageio.ImageIO;
import org.w3c.dom.Element;

public final class V703PptxTest {
    private static void ok(boolean b,String msg){if(!b)throw new AssertionError(msg);}
    private static TospikDocumentV688.Text text(String id,String value,double x,double y,double w,double h,double size,String font,String color,boolean bold){
        return new TospikDocumentV688.Text(id,value,new TospikDocumentV688.Box(x,y,w,h),font,size,color,bold,false,false,"left",-1,TospikDocumentV688.Source.OCR,"synthetic",1);
    }
    private static TospikDocumentV688.Media media(String id,String ref,double x,double y,double w,double h){return new TospikDocumentV688.Media(id,new TospikDocumentV688.Box(x,y,w,h),ref);}
    @SuppressWarnings("unchecked") private static List<Map<String,Object>> objects(Map<String,Object> part){return (List<Map<String,Object>>)((List<Map<String,Object>>)part.get("richPages")).get(0).get("objects");}
    public static void main(String[] args)throws Exception{
        File dir=new File(args[0]);dir.mkdirs();File assets=new File(dir,"media");assets.mkdirs();
        BufferedImage im=new BufferedImage(320,180,BufferedImage.TYPE_INT_RGB);Graphics2D g=im.createGraphics();g.setPaint(new GradientPaint(0,0,new Color(50,130,170),320,180,new Color(225,237,182)));g.fillRect(0,0,320,180);g.setColor(new Color(42,94,66));g.fillPolygon(new int[]{0,110,220,320,320,0},new int[]{180,48,140,75,180,180},6);g.dispose();
        File png=new File(assets,"image.png"),jpg=new File(assets,"image.jpg");ok(ImageIO.write(im,"png",png)&&ImageIO.write(im,"jpg",jpg),"test media");
        var p1=new TospikDocumentV688.Page("p1",1200,675,0,List.of(text("p1t1","Editable heading",55,35,800,48,34,"Arial","08735D",true),text("p1t2","Independent photo and text",70,540,1000,45,24,"Georgia","24324A",false)),List.of(media("p1im","image.png",100,130,640,360)));
        var p2=new TospikDocumentV688.Page("p2",1200,675,0,List.of(text("p2t1","Second slide",45,42,1000,50,32,"Arial","000000",true)),List.of(media("p2im","image.jpg",300,130,640,360)));
        File ppt=new File(dir,"camera703.pptx"),edited=new File(dir,"camera703-edited.pptx");OfficeDocuments.pptxRichV703(ppt,List.of(p1,p2),assets);
        OfficeQualityV689.verifyPresentation(ppt,List.of(p1,p2));
        byte[] source=Files.readAllBytes(ppt.toPath());
        try(ZipFile zip=new ZipFile(ppt)){
            ok(zip.getEntry("ppt/tospikRich703.xml")!=null,"rich slide marker");
            for(int i=1;i<=2;i++){
                var xml=OfficeDocuments.xml(zip,"ppt/slides/slide"+i+".xml");
                ok(OfficeDocuments.elements(xml,"pic").size()==1,"independent picture");
                ok(OfficeDocuments.elements(xml,"sp").size()==(i==1?2:1),"independent text boxes");
                var rel=OfficeDocuments.xml(zip,"ppt/slides/_rels/slide"+i+".xml.rels");ok(OfficeDocuments.elements(rel,"Relationship").size()==2,"slide image relationship");
            }
            ok(Arrays.equals(OfficeDocuments.entry(zip,"ppt/media/slide1_image1.png"),Files.readAllBytes(png.toPath())),"PNG bytes preserved");
            ok(Arrays.equals(OfficeDocuments.entry(zip,"ppt/media/slide2_image1.jpg"),Files.readAllBytes(jpg.toPath())),"JPEG bytes preserved");
        }
        var parts=OfficeEditorV679.preview(ppt,false);ok(parts.size()==2,"slide editor parts");var objs=objects(parts.get(0));ok(objs.size()==3&&objs.get(0).get("kind").equals("image"),"real visual preview");
        var heading=objs.get(1);String id=(String)heading.get("id"),part=(String)parts.get(0).get("part");
        ok(heading.get("text").equals("Editable heading")&&heading.get("color").equals("08735D"),"original style");
        OfficeEditorV679.save(ppt,edited,Map.of(part,Map.of(id,"Edited slide title",id+"@font","Georgia",id+"@size","22",id+"@color","1558C0",id+"@bold","false",id+"@italic","true",id+"@underline","true",id+"@alignment","center")));
        var newHeading=objects(OfficeEditorV679.preview(edited,false).get(0)).get(1);ok(newHeading.get("text").equals("Edited slide title")&&newHeading.get("font").equals("Georgia")&&newHeading.get("color").equals("1558C0")&&newHeading.get("bold").equals(false)&&newHeading.get("italic").equals(true)&&newHeading.get("underline").equals(true)&&newHeading.get("alignment").equals("center"),"text style roundtrip");
        ok(Math.abs(((Number)newHeading.get("size")).doubleValue()-22)<.001,"size roundtrip");
        try(ZipFile a=new ZipFile(ppt);ZipFile b=new ZipFile(edited)){
            ok(a.size()==b.size(),"archive inventory preserved");for(ZipEntry e:Collections.list(a.entries()))if(!e.getName().equals(part))ok(Arrays.equals(OfficeDocuments.entry(a,e.getName()),OfficeDocuments.entry(b,e.getName())),"unrelated part changed: "+e.getName());
        }
        ok(Arrays.equals(source,Files.readAllBytes(ppt.toPath())),"source unchanged");
        File fail=new File(dir,"empty.pptx");try{OfficeDocuments.pptxRichV703(fail,List.of(new TospikDocumentV688.Page("noText",1200,675,0,List.of(),List.of(media("im","image.jpg",20,20,600,300)))),assets);throw new AssertionError("image-only file accepted as editable");}catch(IOException expected){ok(!fail.exists(),"invalid target not published");}
        System.out.println("V703 PPTX independent pictures/text, visual model, style edits, media integrity and source preservation PASS");
    }
}
