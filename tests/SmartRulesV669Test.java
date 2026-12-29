import java.util.*;
public class SmartRulesV669Test{
 static void check(boolean v,String m){if(!v)throw new AssertionError(m);}
 public static void main(String[] args){
  String sample="BILLA AG\n28.12.2026 18:07\nWeizenmehl Glatt 1,29 A\n2 x 0,79 Milch 1,58 B\nGESAMTBETRAG EUR 2,87\nMwSt 0,26\nBankomat 2,87";
  Map<String,Object> r=SmartRulesV669.receipt(sample);
  check(r.get("seller").equals("BILLA AG"),"merchant");check(r.get("categoryId").equals("groceries"),"category");
  List<?> items=(List<?>)r.get("items");check(items.size()==2,"items");check(((Map<?,?>)items.get(1)).get("quantity").equals("2"),"quantity");
  check(SmartRulesV669.amount("1.234,56").toPlainString().equals("1234.56"),"EU money");
  check(SmartRulesV669.amount("1,234.56").toPlainString().equals("1234.56"),"US money");
  check(SmartRulesV669.amount("1.2")==null,"invalid");
  check(SmartRulesV669.currency("€").equals("EUR"),"currency");
  check(SmartRulesV669.receipt("Weizenmehl Glatt 1,29\nSumme 1,29").get("seller").equals(""),"no product as seller");
  check(SmartRulesV669.receipt("Weizenmehl Glatt\nGesamt").get("seller").equals(""),"unpriced product is not seller");
  Map<String,Object> receipt670=SmartRulesV669.receipt("31.02.2026\nLIDL\n28.12.2026 17:20\nMehl 1,29 A\nSUMME EUR 3,86\nA 7,82% 3,58 0,28 3,86\nRückgeld 6,14");
  check(receipt670.get("date").equals("28.12.2026"),"invalid date ignored");
  check(receipt670.get("seller").equals("LIDL"),"explicit merchant");
  check(receipt670.get("total").equals("3,86"),"total not change");
  check(receipt670.get("tax").equals("0.28")&&receipt670.get("net").equals("3.58"),"reconciled VAT columns");
  Map<String,Object> reg=Map.of("text","Mail: user@example.org","x",.1,"y",.2,"width",.5,"height",.03);
  check(SmartRulesV669.sensitive(List.of(reg),2).size()==1,"sensitive location");
  check(SmartRulesV669.formCandidates(List.of(Map.of("text","Name: __________","x",.1,"y",.2,"width",.5,"height",.03)),0).size()==1,"explicit blank");
  check(SmartRulesV669.formCandidates(List.of(reg),0).isEmpty(),"not arbitrary label");
  int[] pixels=new int[10000];Arrays.fill(pixels,0xffffffff);check(SmartRulesV669.blank(pixels,100,100),"blank");pixels[300]=0xff333333;check(!SmartRulesV669.blank(pixels,100,100),"tiny mark");
  Arrays.fill(pixels,0xffffffff);for(int y=0;y<100;y++)pixels[y*100+57]=0xff444444;check(SmartRulesV669.gutter(pixels,100,100)==57,"gutter");
  Map<String,Object> d=SmartRulesV669.diff("A\nB\nC","A\nD\nC");check(d.get("removed").equals(List.of("B"))&&d.get("added").equals(List.of("D")),"text diff");
  check(!SmartRulesV669.cleanName("../x/y").contains("/"),"name");
  System.out.println("SmartRulesV669Test PASS");
 }
}
