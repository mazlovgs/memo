import java.io.*;
import java.util.*;
import javax.imageio.ImageIO;
public class V698RegressionTest {
 static void ok(boolean b,String m){if(!b)throw new AssertionError(m);}
 public static void main(String[] args)throws Exception{
  ok(QrActionsV698.webTarget("www.example.com").equals("https://www.example.com"),"www");
  ok(QrActionsV698.webTarget("https://example.com").equals("https://example.com"),"web");
  ok(!QrActionsV698.webTarget("https://wa.me/123").isEmpty(),"ordinary contact");
  for(String raw:List.of("tg://login?token=synthetic","https://web.whatsapp.com/settings/linked_devices","javascript:alert(1)","https://user:pass@example.com","https://example.com/?token=synthetic"))ok(QrActionsV698.webTarget(raw).isEmpty(),"blocked target");
  ok(QrActionsV698.providerPackages("Telegram").contains("org.telegram.messenger"),"provider");
  ok(QrActionsV698.providerPackages("other").isEmpty(),"provider allowlist");
  ok(QrActionsV698.retail("4006381333931","EAN_13"),"retail");ok(!QrActionsV698.retail("4006381333931","QR_CODE"),"numeric QR not retail");
  ok(!QrActionsV698.retail("4006381333932","EAN_13"),"checksum");
  ok(QrActionsV698.previewAllowed("https://example.com","QR_CODE")&&!QrActionsV698.previewAllowed("https://example.com/?q=test","QR_CODE"),"preview policy");
  byte[] pixels={1,2,3,4,5,6};int[][] expected={{1,2,3,4,5,6},{4,1,5,2,6,3},{6,5,4,3,2,1},{3,6,2,5,1,4}};
  for(int n=0;n<4;n++){int rw=n%2==0?3:2,rh=n%2==0?2:3;var got=QrActionsV698.cropLuma(pixels,3,2,n*90,0,0,rw,rh,rw,rh);for(int j=0;j<6;j++)ok((got[j]&255)==expected[n][j],"rotation");}
  var font=PdfFontStyleV698.fromName("ABCDEF+TimesNewRomanPS-BoldItalicMT");ok(font.family().equals("Times New Roman")&&font.bold()&&font.italic(),"native PDF font");
  var im=ImageIO.read(new File("benchmarks/v688/registration.png"));int w=im.getWidth(),h=im.getHeight();int[] pix=im.getRGB(0,0,w,h,null,0,w);File dir=new File(args[0]);dir.mkdirs();
  for(int psm:new int[]{3,11}){var words=V688RegressionTest.words(new File("benchmarks/v688/form-"+psm+".tsv"));var old=OpenFormLayoutV697.detect(pix,w,h,595,842,words);var r=OpenFormLayoutV697.detectCompactV698(pix,w,h,595,842,words,List.of(),List.of(),false);ok(old!=null&&r!=null,"form");ok(r.grid.cols()<old.grid.cols()&&r.controls==old.controls&&r.rules==old.rules&&r.verticalRules==old.verticalRules,"compact geometry");ok(DocumentEngineV685.preserves(r.grid,words)&&EngineManagerV688.placement(r.grid,words)+.005>=EngineManagerV688.placement(old.grid,words),"content");
   File f=new File(dir,"registration698-"+psm+".xlsx");OfficeDocuments.xlsxLayout(f,List.of(r.grid),List.of(List.of()),false,false);var part=OfficeEditorV679.preview(f,false).get(0);ok(Boolean.TRUE.equals(part.get("physicalFormV697")),"metadata");var fields=FormFieldsV698.detect(r.grid);ok(fields.size()>10,"field index");ok(((List<?>)part.get("formFieldsV698")).size()==fields.size(),"field roundtrip");var field=fields.stream().filter(x->x.kind().equals("line")).findFirst().orElseThrow();var check=fields.stream().filter(x->x.kind().equals("check")).findFirst().orElseThrow();File edited=new File(dir,"registration698-"+psm+"-edited.xlsx");if(edited.exists())edited.delete();byte[] before=java.nio.file.Files.readAllBytes(f.toPath());OfficeEditorV679.save(f,edited,Map.of("xl/worksheets/sheet1.xml",Map.of(field.ref(),"SYNTHETIC TEST",check.ref(),"X")));var reopened=OfficeEditorV679.preview(edited,false).get(0);for(var e:Map.of(field.ref(),"SYNTHETIC TEST",check.ref(),"X").entrySet())ok(((List<?>)reopened.get("items")).stream().anyMatch(i->i instanceof Map&&e.getKey().equals(((Map<?,?>)i).get("id"))&&e.getValue().equals(((Map<?,?>)i).get("text"))),"edit reopen");ok(Arrays.equals(before,java.nio.file.Files.readAllBytes(f.toPath())),"original unchanged");System.out.println("PSM"+psm+" cols "+old.grid.cols()+" -> "+r.grid.cols()+" controls="+r.controls+" rules="+r.rules+" fields="+fields.size()+" placement="+EngineManagerV688.placement(r.grid,words));
  }
  System.out.println("V698 PASS — QR policies/crop, PDF font, compact form and actual field edit roundtrip");
 }
}
