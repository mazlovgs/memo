import java.util.*;
public class V673RegressionTest {
 static void check(boolean ok,String msg){if(!ok)throw new AssertionError(msg);}
 public static void main(String[] args){
  Map<String,Object> r=SmartRulesV669.receipt("TEST GmbH\n28.12.2026\nMehl 3,60\n2 x 1,80\nSUMME 3,60\nBAR");
  List<?> items=(List<?>)r.get("items");
  check(items.size()==1,"item count");
  check(((Map<?,?>)items.get(0)).get("quantity").equals("2"),"quantity association");
  check(!SmartRulesV669.receiptWarningsV673(r).contains("itemsMismatch"),"sum");
  check(SmartRulesV669.receiptWarningsV673(Map.of("total","3.86","net","3.58","tax","0.20")).contains("taxMismatch"),"tax mismatch");
  check(SmartRulesV669.receiptWarningsV673(Map.of("total","3.86","items",List.of(Map.of("amount","2.00")))).contains("itemsMismatch"),"item mismatch");
  Map<String,Object> de=SmartRulesV669.receipt("LIDL Österreich GmbH\n28.12.2026\nWeizenmehl 1,20\nMilch 2,66\nSUMME 3,86\nNetto 3,58\nMwSt 0,28\nRückgeld 6,14");
  check(de.get("total").equals("3,86"),"total not tax or change");
  check(de.get("seller").equals("LIDL Österreich GmbH"),"merchant not product");
  Map<String,Object> en=SmartRulesV669.receipt("Example Market Ltd\n2026-12-28\nBread 2.00\nTotal 2.00\nCash");
  check(en.get("total").equals("2.00"),"English");
  Map<String,Object> tr=SmartRulesV669.receipt("Örnek Market\n28.12.2026\nEkmek 15,00\nTOPLAM 15,00\nNAKİT");
  check(tr.get("total").equals("15,00"),"Turkish");
  Map<String,Object> merge=SmartRulesV669.mergeReceiptsV671(List.of(de,en));
  check(((List<?>)merge.get("warningsV673")).contains("totalConflict"),"multiple OCR passes disagree");
  int w=500,h=700;int[] pixels=new int[w*h];Arrays.fill(pixels,0xffffffff);
  check(SmartRulesV669.boxFieldsV673(pixels,w,h,0).isEmpty(),"empty page");
  for(int x=100;x<=115;x++){pixels[100*w+x]=0xff000000;pixels[115*w+x]=0xff000000;}
  for(int y=100;y<=115;y++){pixels[y*w+100]=0xff000000;pixels[y*w+115]=0xff000000;}
  for(int x=160;x<=350;x++){pixels[200*w+x]=0xff000000;pixels[230*w+x]=0xff000000;}
  for(int y=200;y<=230;y++){pixels[y*w+160]=0xff000000;pixels[y*w+350]=0xff000000;}
  List<Map<String,Object>> found=SmartRulesV669.boxFieldsV673(pixels,w,h,1);
  check(found.stream().anyMatch(f->f.get("kind").equals("checkCandidate")),"checkbox");
  check(found.stream().anyMatch(f->f.get("kind").equals("text")),"text rectangle");
  for(int y=103;y<113;y++)for(int x=103;x<113;x++)pixels[y*w+x]=0xff000000;
  check(SmartRulesV669.boxFieldsV673(pixels,w,h,1).stream().noneMatch(f->f.get("kind").equals("checkCandidate")),"filled box excluded");
  System.out.println("V673 regression PASS");
 }
}
