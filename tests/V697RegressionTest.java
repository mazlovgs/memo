import java.io.*;
import java.util.*;
import javax.imageio.ImageIO;
public class V697RegressionTest {
 static void require(boolean ok,String msg){if(!ok)throw new AssertionError(msg);}
 public static void main(String[] args)throws Exception{
  var state=new BarcodeRulesV695.LiveSelectionV697();
  var a=Map.of("https://example.test","QR_CODE");var b=Map.of("https://example.org","QR_CODE");var e=Map.of("4006381333931","EAN_13");
  require(state.update(a,100).equals(a),"first");require(state.update(Map.of(),200).equals(a),"blank retains");require(state.update(a,300).equals(a),"same");require(state.update(b,400).equals(b),"new code");require(state.update(e,500).equals(b),"incidental linear");require(state.update(e,1500).equals(e),"confirmed linear");state.reset(Map.of());require(state.update(Map.of(),1600).isEmpty(),"reset");
  require(CodeHistoryV694.pairingProviderV697("tg://login?token=synthetic").equals("Telegram"),"telegram");require(CodeHistoryV694.pairingProviderV697("https://web.whatsapp.com/settings/linked_devices").equals("WhatsApp"),"whatsapp");require(!CodeHistoryV694.sensitive("https://wa.me/123"),"contact link");require(!CodeHistoryV694.persistable("tg://login?token=synthetic","QR_CODE"),"private");
  String opaque="2@"+"A".repeat(24)+","+"B".repeat(24)+","+"C".repeat(24);
  require(CodeHistoryV694.sensitive(opaque)&&CodeHistoryV694.pairingProviderV697(opaque).isEmpty(),"opaque pairing-shaped payload private without guessed provider");
  var im=ImageIO.read(new File("benchmarks/v688/registration.png"));int w=im.getWidth(),h=im.getHeight();int[] pix=im.getRGB(0,0,w,h,null,0,w);File dir=new File(args[0]);dir.mkdirs();
  for(int psm:new int[]{3,11}){var words=V688RegressionTest.words(new File("benchmarks/v688/form-"+psm+".tsv"));var r=OpenFormLayoutV697.detect(pix,w,h,595,842,words);require(r!=null,"form candidate");require(r.controls>=16&&r.rules>=25,"geometry");require(r.grid.physicalFormV697&&DocumentEngineV685.preserves(r.grid,words)&&EngineManagerV688.placement(r.grid,words)>=.94,"content and position");
   File f=new File(dir,"registration697-"+psm+".xlsx");OfficeDocuments.xlsxLayout(f,List.of(r.grid),List.of(List.of()),false,false);var part=OfficeEditorV679.preview(f,false).get(0);require(Boolean.TRUE.equals(part.get("physicalFormV697")),"metadata");
   var field=r.grid.cells.stream().filter(c->c.text.isEmpty()&&c.borders==8&&c.cols>1).findFirst().orElseThrow();
   String ref=OfficeDocuments.col(field.col)+(field.row+1);File edited=new File(dir,"registration697-"+psm+"-edited.xlsx");
   if(edited.exists()&&!edited.delete())throw new IOException("Cannot replace prior test copy");
   byte[] original=java.nio.file.Files.readAllBytes(f.toPath());
   OfficeEditorV679.save(f,edited,Map.of("xl/worksheets/sheet1.xml",Map.of(ref,"SYNTHETIC TEST")));
   var editedPart=OfficeEditorV679.preview(edited,false).get(0);require(Boolean.TRUE.equals(editedPart.get("physicalFormV697")),"metadata after save");
   require(((List<?>)editedPart.get("items")).stream().anyMatch(i->i instanceof Map&&ref.equals(((Map<?,?>)i).get("id"))&&"SYNTHETIC TEST".equals(((Map<?,?>)i).get("text"))),"blank form input saved/reopened");
   require(Arrays.equals(original,java.nio.file.Files.readAllBytes(f.toPath())),"source unchanged");
   System.out.println("Field edit/reopen PASS "+ref);
   System.out.println("PSM"+psm+" labels="+r.labels+" controls="+r.controls+" horizontal="+r.rules+" vertical="+r.verticalRules+" grid="+r.grid.rows()+"x"+r.grid.cols()+" placement="+EngineManagerV688.placement(r.grid,words));
  }
  System.out.println("V697 PASS — live selection, provider policy, actual form XLSX and preview metadata");
 }
}
