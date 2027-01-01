import java.io.*;
import java.awt.image.BufferedImage;
import javax.imageio.ImageIO;
import java.util.*;
import java.util.zip.*;
public class V719OfficeRepairTest {
 static void ok(boolean b,String m){if(!b)throw new AssertionError(m);}
 static List<?> list(Map<String,Object> m,String k){return (List<?>)m.get(k);}
 static void image(Map<String,Object> part,int index,String expected)throws Exception{
   Map<?,?> page=(Map<?,?>)list(part,"richPages").get(index);
   Map<?,?> obj=(Map<?,?>)((List<?>)page.get("objects")).get(0);
   ok(expected.equals(obj.get("mediaPath")),"wrong media: "+obj);
   ok("image".equals(obj.get("kind"))&&!Boolean.TRUE.equals(obj.get("pictureV705")),"raster preview only");
 }
 public static void main(String[] args)throws Exception{
   File dir=new File(args[0]);dir.mkdirs();File jpg=new File(dir,"page.jpg");
   ImageIO.write(new BufferedImage(300,400,BufferedImage.TYPE_INT_RGB),"jpg",jpg);
   byte[] bytes=java.nio.file.Files.readAllBytes(jpg.toPath());
   File word=new File(dir,"raster.docx"),ppt=new File(dir,"raster.pptx");
   OfficeDocuments.writePdfDocx(word,2,false,(i,s)->s.image(300,400,out->out.write(bytes)));
   OfficeDocuments.pptx(ppt,List.of(jpg,jpg),List.of(new int[]{300,400},new int[]{300,400}),false);
   var wp=OfficeEditorV679.preview(word,false);ok(wp.size()==1&&list(wp.get(0),"items").isEmpty()&&list(wp.get(0),"richPages").size()==2,"DOCX image pages");
   image(wp.get(0),0,"word/media/page_1.jpg");image(wp.get(0),1,"word/media/page_2.jpg");
   var pp=OfficeEditorV679.preview(ppt,false);ok(pp.size()==2,"PPTX image slides");image(pp.get(0),0,"ppt/media/image1.jpg");image(pp.get(1),0,"ppt/media/image2.jpg");
   var layout=new OfficeDocuments.LayoutPage(600,800,List.of(new OfficeDocuments.PositionedText("REGISTRATION FORM",40,50,200,20,16,"Arial",true,false),new OfficeDocuments.PositionedText("FULL NAME",40,100,100,15,12,"Arial",false,false)));
   File dw=new File(dir,"editable.docx"),dp=new File(dir,"editable.pptx"),dx=new File(dir,"editable.xlsx");
   OfficeDocuments.writePdfDocx(dw,1,true,(i,s)->s.positioned(layout));OfficeDocuments.pptxPositioned(dp,List.of(layout),false);OfficeDocuments.xlsx(dx,List.of(List.of(List.of("REGISTRATION FORM","FULL NAME"))));
   for(File f:List.of(dw,dp,dx)){
     var part=OfficeEditorV679.preview(f,false).get(0);var items=list(part,"items");ok(items.size()>=2,"editable entries "+f);
     Map<?,?> item=(Map<?,?>)items.get(0);String id=(String)item.get("id"),partName=(String)part.get("part");
     File output=new File(dir,"edited-"+f.getName());OfficeEditorV679.save(f,output,Map.of(partName,Map.of(id,"EDITED")));
     ok(list(OfficeEditorV679.preview(output,false).get(0),"items").stream().anyMatch(x->"EDITED".equals(((Map<?,?>)x).get("text"))),"edit roundtrip "+f);
   }
   try(ZipFile a=new ZipFile(word);ZipFile b=new ZipFile(ppt)){ok(Arrays.equals(bytes,OfficeDocuments.entry(a,"word/media/page_2.jpg")),"Word image unchanged");ok(Arrays.equals(bytes,OfficeDocuments.entry(b,"ppt/media/image2.jpg")),"PPT image unchanged");}
   System.out.println("PASS: 2 raster DOCX pages, 2 raster PPTX slides, editable DOCX/XLSX/PPTX save/reopen, unchanged image bytes");
 }
}
