import java.io.*;
import java.util.*;
import java.util.zip.*;
import javax.imageio.ImageIO;
import java.nio.file.Files;
public class V7193RegressionTest {
 static void ok(boolean b,String m){if(!b)throw new AssertionError(m);}
 static List<?> list(Map<String,Object> m,String k){return (List<?>)m.get(k);}
 static void edit(File f,File out,Map<String,Object> p)throws Exception{
   var item=(Map<?,?>)list(p,"items").stream().filter(x->!String.valueOf(((Map<?,?>)x).get("text")).isBlank()).findFirst().orElseThrow();
   OfficeEditorV679.save(f,out,Map.of((String)p.get("part"),Map.of((String)item.get("id"),"EDITED TEST")));
   ok(OfficeEditorV679.preview(out,false).stream().flatMap(x->list(x,"items").stream()).anyMatch(x->"EDITED TEST".equals(((Map<?,?>)x).get("text"))),"edit reopen");
 }
 public static void main(String[] args)throws Exception{
   File dir=new File(args[0]);dir.mkdirs();File source=new File("benchmarks/v688/registration.png");var im=ImageIO.read(source);int w=im.getWidth(),h=im.getHeight();int[] pix=im.getRGB(0,0,w,h,null,0,w);
   for(int mode:new int[]{3,11}){
     var words=V688RegressionTest.words(new File("benchmarks/v688/form-"+mode+".tsv"));var form=OpenFormLayoutV697.detectCompactV698(pix,w,h,595,842,words,List.of(),List.of(),false);ok(form!=null,"form");
     var compact=DocumentEngineV685.compact(FormGridV679.compact(TableGridV674.detectForm684(pix,w,h,595,842,words,true,true)),w,h,595,842,words);
     var grid=OpenFormLayoutV697.naturalSheet(form.grid,compact,words);ok(grid!=null&&grid.cols()==3&&grid.rows()<=40&&grid.rules.size()>15,"natural grid");ok(DocumentEngineV685.preserves(grid,words),"recognized content preserved");
     ok(EngineManagerV688.placement(grid,words)>=.79,"natural placement regression");
     ok(grid.rules.stream().allMatch(rule->rule.box.y>=0&&rule.box.y+rule.box.height<=(grid.y[grid.rows()]-grid.y[0])*grid.sy+1),"cropped drawing bounds");
     File x=new File(dir,"natural-"+mode+".xlsx");OfficeDocuments.xlsxLayout(x,List.of(grid,OpenFormLayoutV697.detailSheet(form.grid,1)),List.of(List.of(),List.of()),false,false);
     var parts=OfficeEditorV679.preview(x,false);ok(parts.size()==2,"2 sheets");var p=parts.get(0);ok(Boolean.TRUE.equals(p.get("naturalForm"))&&list(p,"sheetRules").size()==grid.rules.size(),"natural shapes reopen");ok(Integer.valueOf(1).equals(parts.get(1).get("detailFormPage"))&&list(parts.get(1),"formFieldsV698").size()>10,"detail form fields");
     File xe=new File(dir,"edited-"+mode+".xlsx");edit(x,xe,p);try(ZipFile a=new ZipFile(x);ZipFile b=new ZipFile(xe)){ok(Arrays.equals(OfficeDocuments.entry(a,"xl/drawings/drawing1.xml"),OfficeDocuments.entry(b,"xl/drawings/drawing1.xml")),"rules unchanged");}
     var page=OpenFormLayoutV697.wordPage("p1",form.grid,false);ok(page!=null&&!page.text.isEmpty()&&page.media.isEmpty()&&!page.shapes.isEmpty(),"clean Word");ok(DocumentEngineV685.sameText(words.stream().map(t->t.text).reduce("",(a,b)->a+" "+b),page.text.stream().map(t->t.value).toList()),"Word recognized text");
     File d=new File(dir,"clean-"+mode+".docx");RichDocxV688.write(d,List.of(page),dir);OfficeQualityV689.verifyRich(d,List.of(page));var dp=OfficeEditorV679.preview(d,false).get(0);edit(d,new File(dir,"edited-"+mode+".docx"),dp);
     System.out.println("PSM"+mode+" physical="+form.grid.rows()+"x"+form.grid.cols()+" natural="+grid.rows()+"x"+grid.cols()+" rules="+grid.rules.size()+" detailFields="+list(parts.get(1),"formFieldsV698").size()+" Word shapes="+page.shapes.size()+" placement="+EngineManagerV688.placement(grid,words));
   }
   Files.copy(source.toPath(),new File(dir,"slide.png").toPath());var page=new TospikDocumentV688.Page("p1",w,h,0,List.of(),List.of(new TospikDocumentV688.Media("img",new TospikDocumentV688.Box(0,0,w,h),"slide.png")));File ppt=new File(dir,"preserved.pptx");OfficeDocuments.pptxPreserved(ppt,List.of(page,page),dir);OfficeQualityV689.verifyPresentation(ppt,List.of(page,page));try(ZipFile z=new ZipFile(ppt)){ok(Arrays.equals(Files.readAllBytes(source.toPath()),OfficeDocuments.entry(z,"ppt/media/slide1_image1.png")),"unchanged source PNG");}ok(OfficeEditorV679.preview(ppt,false).size()==2,"slides reopen");
   System.out.println("V7193 PASS: clean Word, natural XLSX and edit roundtrip, preserved PPTX");
 }
}
