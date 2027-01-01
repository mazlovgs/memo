import java.awt.*;
import java.awt.image.BufferedImage;
import java.io.*;
import java.nio.file.Files;
import java.util.*;
import java.util.List;
import java.util.zip.*;
import javax.imageio.ImageIO;
public final class V705PptPictureTest {
    static void ok(boolean b,String s){if(!b)throw new AssertionError(s);}
    @SuppressWarnings("unchecked") static List<Map<String,Object>> objects(Map<String,Object> p){return (List<Map<String,Object>>)((List<Map<String,Object>>)p.get("richPages")).get(0).get("objects");}
    static void close(Map<String,Object> o,String k,double expected){ok(Math.abs(((Number)o.get(k)).doubleValue()-expected)<.01,k+" "+o.get(k));}
    public static void main(String[] args)throws Exception{
        File dir=new File(args[0]);dir.mkdirs();File assets=new File(dir,"media");assets.mkdirs();
        BufferedImage im=new BufferedImage(200,100,BufferedImage.TYPE_INT_RGB);Graphics2D g=im.createGraphics();g.setColor(Color.GREEN);g.fillRect(0,0,200,100);g.setColor(Color.BLUE);g.fillRect(0,0,80,40);g.dispose();ImageIO.write(im,"png",new File(assets,"image.png"));
        var t=new TospikDocumentV688.Text("t","Independent text",new TospikDocumentV688.Box(30,40,400,40),"Arial",24,"000000",false,false,false,"left",-1,TospikDocumentV688.Source.OCR,"synthetic",1);
        var background=new TospikDocumentV688.Media("background",new TospikDocumentV688.Box(0,0,1200,675),"image.png");
        var picture=new TospikDocumentV688.Media("picture",new TospikDocumentV688.Box(200,180,360,180),"image.png");
        File src=new File(dir,"source.pptx"),out=new File(dir,"edited.pptx"),deleted=new File(dir,"deleted.pptx"),bad=new File(dir,"bad.pptx");
        OfficeDocuments.pptxRichV703(src,List.of(new TospikDocumentV688.Page("p1",1200,675,0,List.of(t),List.of(background,picture))),assets);
        byte[] source=Files.readAllBytes(src.toPath());var p=OfficeEditorV679.preview(src,false).get(0);var objs=objects(p);ok(objs.size()==3,"objects");
        ok(Boolean.FALSE.equals(objs.get(0).get("pictureV705")),"protect background");ok(Boolean.TRUE.equals(objs.get(1).get("pictureV705")),"independent picture");
        String part=(String)p.get("part"),id=(String)objs.get(1).get("id"),textId=(String)objs.get(2).get("id");
        OfficeEditorV679.save(src,out,Map.of(part,Map.of(id+"@pictureV705","150,110,180,90,90,10000,5000,15000,0",textId,"Edited text")));
        var updated=objects(OfficeEditorV679.preview(out,false).get(0));ok(updated.size()==3,"edited objects");var pic=updated.get(1);
        close(pic,"x",150);close(pic,"y",110);close(pic,"w",180);close(pic,"h",90);close(pic,"rotation",90);ok(pic.get("cropV700").equals(List.of(10000,5000,15000,0)),"crop persisted");ok(updated.get(2).get("text").equals("Edited text"),"text persisted");
        try(ZipFile a=new ZipFile(src);ZipFile b=new ZipFile(out)){ok(a.size()==b.size(),"inventory");for(ZipEntry e:Collections.list(a.entries()))if(!part.equals(e.getName()))ok(Arrays.equals(OfficeDocuments.entry(a,e.getName()),OfficeDocuments.entry(b,e.getName())),"unrelated part changed");}
        OfficeEditorV679.save(out,deleted,Map.of(part,Map.of(id+"@pictureV705","delete")));ok(objects(OfficeEditorV679.preview(deleted,false).get(0)).size()==2,"delete only picture");
        try{OfficeEditorV679.save(src,bad,Map.of(part,Map.of(objs.get(0).get("id")+"@pictureV705","delete")));throw new AssertionError("background removed");}catch(IOException expected){ok(!bad.exists(),"invalid copy not published");}
        try{OfficeEditorV679.save(src,bad,Map.of(part,Map.of(id+"@pictureV705","0,0,180,90,90,0,0,0,0")));throw new AssertionError("rotation clipped");}catch(IOException expected){ok(!bad.exists(),"invalid copy not published");}
        ok(Arrays.equals(source,Files.readAllBytes(src.toPath())),"source unchanged");System.out.println("V705 PPT picture geometry, crop, rotate, delete, background guard and source/media integrity PASS");
    }
}
