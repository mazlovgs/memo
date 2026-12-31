import java.io.*;
import java.util.*;
import java.util.zip.ZipFile;
import javax.imageio.ImageIO;
import java.awt.image.BufferedImage;
public class V696RegressionTest {
 static void require(boolean ok,String msg){if(!ok)throw new AssertionError(msg);}
 @SuppressWarnings("unchecked")
 static List<Map<String,Object>> images(File f)throws Exception{return (List<Map<String,Object>>)OfficeEditorV679.preview(f,false).get(0).getOrDefault("inlineObjects",List.of());}
 public static void main(String[] args)throws Exception{
  require(CodeHistoryV694.sensitive("https://wa.me/settings/linked_devices#synthetic-not-a-real-credential"),"WA linked device");
  require(CodeHistoryV694.sensitive("https://wa.me/settings/linked%5Fdevices"),"encoded WA path");
  require(CodeHistoryV694.sensitive("tg://login?token=synthetic"),"TG");
  require(CodeHistoryV694.sensitive("https://example.test/?%74oken=synthetic"),"encoded secret query");
  require(CodeHistoryV694.sensitive("https://example.test/#private"),"fragment conservative");
  require(!CodeHistoryV694.sensitive("https://example.test"),"normal");
  require(!CodeHistoryV694.persistable("https://wa.me/settings/linked_devices","QR_CODE"),"no persistence");
  var confirm=new BarcodeRulesV695.Confirmation();
  String ean="4006381333931";
  require(confirm.accept(Map.of(ean,"EAN_13")).isEmpty(),"one frame");
  require(confirm.accept(Map.of("https://example.test","QR_CODE",ean,"EAN_13")).containsKey("https://example.test"),"QR priority");
  require(confirm.accept(Map.of(ean,"EAN_13")).isEmpty(),"after QR");
  require(confirm.accept(Map.of(ean,"EAN_13")).containsKey(ean),"stable EAN");
  confirm.reset();require(confirm.accept(Map.of(ean,"EAN_13")).isEmpty(),"reset");
  int[] fold=new int[240*320];Arrays.fill(fold,0xffeeeeee);
  for(int y=155;y<160;y++)for(int x=0;x<240;x++)fold[y*240+x]=0xffbbbbbb;
  require(SmartRulesV669.sidewaysBookV696(fold,240,320),"horizontal fold");
  Arrays.fill(fold,0xffeeeeee);require(!SmartRulesV669.sidewaysBookV696(fold,240,320),"uncertain orientation");
  // Actual XLSX from the prior regression fixture, never a UI-only edit.
  File dir=new File(args[0]);dir.mkdirs();V695RegressionTest.main(new String[]{dir.getAbsolutePath()});
  File original=new File(dir,"alkmene695.xlsx");
  var before=images(original);require(before.size()>1,"independent objects");
  var first=before.get(0);String part=(String)first.get("drawingPart"),id=(String)first.get("id"),delete=(String)before.get(1).get("id");
  File target=new File(dir,"alkmene696-edited.xlsx");
  OfficeEditorV679.save(original,target,Map.of(part,Map.of(id,"2,1,3,4,125,175,90",delete,"delete")));
  var after=images(target);require(after.size()==before.size()-1,"deleted anchor");
  var edited=after.stream().filter(x->id.equals(x.get("id"))).findFirst().orElseThrow();
  require(((Number)edited.get("row")).intValue()==2&&((Number)edited.get("col")).intValue()==1,"moved drawing");
  require(((Number)edited.get("w")).doubleValue()==125&&((Number)edited.get("h")).doubleValue()==175,"resized drawing");
  require(((Number)edited.get("rotation")).doubleValue()==90,"rotated drawing");
  require(images(original).size()==before.size(),"source unchanged");
  try(var z=new ZipFile(target)){require(z.getEntry((String)edited.get("mediaPath"))!=null,"retained original image bytes");}
  File invalid=new File(dir,"invalid.xlsx");
  try{OfficeEditorV679.save(original,invalid,Map.of(part,Map.of(id,"-1,1,0,0,125,175,0")));throw new AssertionError("invalid accepted");}catch(IOException expected){require(!invalid.exists(),"atomic failure");}
  var form=ImageIO.read(new File("benchmarks/v688/registration.png"));
  int w=form.getWidth(),h=form.getHeight();int[] pix=form.getRGB(0,0,w,h,null,0,w);
  var words=V688RegressionTest.words(new File("benchmarks/v688/form-3.tsv"));
  var boxes=TableGridV674.paleControlsV696(pix,w,h,words);
  var base=FormGridV679.compact(TableGridV674.detectForm677(pix,w,h,595,842,words));
  if(base==null)base=FormGridV679.compact(TableGridV674.detectForm678(pix,w,h,595,842,words));
  var detail=FormGridV679.compact(TableGridV674.detectForm684(pix,w,h,595,842,words,true,true));
  var choice=EngineManagerV688.choose(TospikDocumentV688.page("form",w,h,words,TospikDocumentV688.Source.OCR,"fixture"),TableGridV674.detect(pix,w,h,595,842,words),base,detail,DocumentEngineV685.compact(detail,w,h,595,842,words),DocumentEngineV685.compact(null,w,h,595,842,words));
  var grid=TableGridV674.refinePaleControlsV696(choice.grid,pix,w,h,words);
  require(grid!=choice.grid&&DocumentEngineV685.preserves(grid,words),"selected form refined, text preserved");
  require(!boxes.isEmpty(),"pale controls found on fixture");
  require(EngineManagerV688.placement(grid,words)>=choice.placement-.01,"unchanged text placement");
  // Count actual newly represented blank control cells, not every candidate.
  int mapped=0;
  for(var rect:boxes)if(grid.cells.stream().anyMatch(c->c.text.isBlank()&&!c.fill.equals("FFFFFF")&&grid.x[c.col]>=rect[0]&&grid.x[c.col+c.cols]<=rect[2]&&grid.y[c.row]>=rect[1]&&grid.y[c.row+c.rows]<=rect[3]))mapped++;
  require(mapped>0,"pale rectangles in real worksheet cells");
  File formFile=new File(dir,"registration696.xlsx");
  OfficeDocuments.xlsxLayout(formFile,List.of(grid),List.of(List.of()),false,false);
  require(OfficeEditorV679.preview(formFile,false).size()==1,"form file opens");
  System.out.println("Registration screenshot/fixed OCR pale candidates="+boxes.size()+" represented="+mapped+" chosen="+choice.grid.rows()+"x"+choice.grid.cols()+" refined="+grid.rows()+"x"+grid.cols()+" placement="+EngineManagerV688.placement(grid,words));
  System.out.println("V696 PASS — QR policy, frame confirmation, book fold hint, XLSX drawing edit/reopen, form geometry");
 }
}
