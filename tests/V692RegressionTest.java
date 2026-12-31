import java.io.*;
import java.util.*;
import java.util.concurrent.*;
import java.util.concurrent.atomic.*;
import java.awt.image.BufferedImage;
import javax.imageio.ImageIO;
public class V692RegressionTest {
 static void req(boolean b,String m){if(!b)throw new AssertionError(m);}
 public static void main(String[] args)throws Exception{
  var manager=new OfficeTaskV692();var release=new CountDownLatch(1);var freed=new CountDownLatch(1);var discarded=new AtomicInteger();
  var result=manager.run(()->{release.await();return 5;},freed::countDown,40,()->{});
  req(result.state==OfficeTaskV692.State.TIMEOUT&&freed.getCount()==1,"timeout does not dispose active JNI");
  req(manager.run(()->9,discarded::incrementAndGet,100,()->{}).state==OfficeTaskV692.State.BUSY&&discarded.get()==1,"no queued alternate");
  release.countDown();req(freed.await(2,TimeUnit.SECONDS),"cleanup after actual completion");
  OfficeTaskV692.Result<Integer> ok=null;for(int i=0;i<30;i++){ok=manager.run(()->9,()->{},500,()->{});if(ok.state==OfficeTaskV692.State.COMPLETE)break;Thread.sleep(10);}
  req(ok.state==OfficeTaskV692.State.COMPLETE&&ok.value==9,"worker recovers");
  var hold=new CountDownLatch(1);var cleaned=new CountDownLatch(1);var checks=new AtomicInteger();
  try{manager.run(()->{hold.await();return 1;},cleaned::countDown,5000,()->{if(checks.incrementAndGet()>2)throw new CancellationException();});throw new AssertionError("cancel");}catch(CancellationException expected){req(cleaned.getCount()==1,"cancel does not dispose native buffer");}
  hold.countDown();req(cleaned.await(2,TimeUnit.SECONDS),"cancel cleanup");
  int w=600,h=800;var img=new BufferedImage(w,h,BufferedImage.TYPE_INT_RGB);
  Random random=new Random(42);for(int y=0;y<h;y++)for(int x=0;x<w;x++){
    boolean image=x>=30&&x<240&&y>=80&&y<600||x>=350&&x<550&&y>=630&&y<760;
    img.setRGB(x,y,image?0xff000000|random.nextInt(0xffffff):0xffffffff);
  }
  List<OfficeDocuments.PositionedText> words=new ArrayList<>();
  for(int i=0;i<12;i++)words.add(new OfficeDocuments.PositionedText("Label "+i,290,100+i*35,130,16,14,"Arial",false,false));
  var plan=VisualLayoutV692.detect(img.getRGB(0,0,w,h,null,0,w),w,h,600,800,words);
  req(plan!=null&&plan.pictures.size()==2&&plan.grid.cols()<=12,"general side-by-side multiple region layout");
  req(DocumentEngineV685.preserves(plan.grid,words),"all recognized characters");
  File dir=new File(args[0]);dir.mkdirs();List<OfficeVisualXlsxV690.InlinePicture> pics=new ArrayList<>();
  int i=0;for(var p:plan.pictures){var b=p.box;String name="pic"+(++i)+".png";ImageIO.write(img.getSubimage((int)b.x,(int)b.y,(int)b.width,(int)b.height),"png",new File(dir,name));pics.add(new OfficeVisualXlsxV690.InlinePicture(new TospikDocumentV688.Media("pic"+i,b,name),p.row,p.endRow,b.x/w,b.width/w,List.of()));}
  var a=pics.get(0);var combined=new OfficeVisualXlsxV690.InlinePicture(a.media,a.row,a.endRow,a.leftFraction,a.widthFraction,pics.subList(1,pics.size()));
  File target=new File(dir,"mixed692.xlsx");OfficeDocuments.xlsxLayout(target,List.of(plan.grid),List.of(List.of()),false,false,List.of(),dir,List.of(combined));
  var preview=OfficeEditorV679.preview(target,false);
  req(((List<?>)preview.get(0).get("inlineObjects")).size()==2,"preview reads both real anchors");
  File saved=new File(dir,"mixed692-edited.xlsx");String id=(String)((Map<?,?>)((List<?>)preview.get(0).get("items")).stream().filter(o->((Map<?,?>)o).get("text").equals("Label 0")).findFirst().orElseThrow()).get("id");
  OfficeEditorV679.save(target,saved,Map.of("xl/worksheets/sheet1.xml",Map.of(id,"Edited label",id+"@font","Georgia",id+"@size","18",id+"@bold","true",id+"@color","1558C0",id+"@fill","E3F3EB",id+"@alignment","center")));
  var editedPreview=OfficeEditorV679.preview(saved,false).get(0);
  req(((List<?>)editedPreview.get("inlineObjects")).size()==2,"images persist after edit");
  Map<?,?> editedItem=(Map<?,?>)((List<?>)editedPreview.get("items")).stream().filter(o->((Map<?,?>)o).get("id").equals(id)).findFirst().orElseThrow();
  Map<?,?> editedStyle=(Map<?,?>)((List<?>)editedPreview.get("styles")).get((Integer)editedItem.get("style"));
  req(editedStyle.get("font").equals("Georgia")&&editedStyle.get("color").equals("FF1558C0")&&editedStyle.get("fill").equals("FFE3F3EB")&&editedStyle.get("bold").equals(true),"real XLSX style roundtrip");
  var form=ImageIO.read(new File("benchmarks/v688/registration.png"));
  req(OcrRoutingV692.sparseFirst(V688RegressionTest.words(new File("benchmarks/v688/form-3.tsv")),form.getWidth(),form.getHeight()),"sparse form routing");
  var wind=ImageIO.read(new File("benchmarks/v691/wind-user-screen-crop.png"));
  req(!OcrRoutingV692.sparseFirst(V688RegressionTest.words(new File("benchmarks/v691/wind-deu-psm3.tsv")),wind.getWidth(),wind.getHeight()),"dense magazine stays AUTO");
  var real=ImageIO.read(new File("benchmarks/v692/alkmene-screen-crop.png"));
  int rw=real.getWidth(),rh=real.getHeight();
  var actualWords=V688RegressionTest.words(new File("benchmarks/v692/alkmene-eng-psm11.tsv"));
  var guarded=GuardedSheetV692.detect(real.getRGB(0,0,rw,rh,null,0,rw),rw,rh,842.0*rw/rh,842,actualWords);
  req(guarded!=null&&guarded.plan.grid.cols()==3&&guarded.editable>=8,"real Alkmene screenshot: partial edit");
  for(String headline:List.of("MEINER","MUND","HYGIENE","KANN","NIEMAND","DAS","WASSER","REICHEN."))req(guarded.plan.grid.cells.stream().anyMatch(c->c.text.equals(headline)),"editable "+headline);
  List<OfficeVisualXlsxV690.InlinePicture> realPics=new ArrayList<>();int n=0;
  for(var p:guarded.plan.pictures){var b=p.box;String name="alkmene"+(++n)+".png";ImageIO.write(real.getSubimage((int)b.x,(int)b.y,(int)b.width,(int)b.height),"png",new File(dir,name));realPics.add(new OfficeVisualXlsxV690.InlinePicture(new TospikDocumentV688.Media("real"+n,b,name),p.row,p.endRow,b.x/rw,b.width/rw,List.of()));}
  var f=realPics.get(0);var all=new OfficeVisualXlsxV690.InlinePicture(f.media,f.row,f.endRow,f.leftFraction,f.widthFraction,realPics.subList(1,realPics.size()),guarded.editable,guarded.retained);
  File realFile=new File(dir,"alkmene692.xlsx");OfficeDocuments.xlsxLayout(realFile,List.of(guarded.plan.grid),List.of(List.of()),false,false,List.of(),dir,List.of(all));
  var realPreview=OfficeEditorV679.preview(realFile,false).get(0);
  req(((List<?>)realPreview.get("inlineObjects")).size()==realPics.size()&&realPreview.get("editableWords").equals(8),"actual independent media and truthful quality label");
  System.out.println("Alkmene SCREENSHOT: "+guarded.editable+" editable regions, "+guarded.retained+" raster retained, "+realPics.size()+" image anchors");
  System.out.println("V692 PASS: bounded timeout/cancellation; general two-image worksheet; "+plan.grid.cols()+" columns; edit roundtrip");
 }
}
