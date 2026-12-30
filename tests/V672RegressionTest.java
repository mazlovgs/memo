import java.util.*;
public class V672RegressionTest {
 public static void main(String[] args) {
  float size=PdfEditRules.autoSizeV672(1000,2200,1,12,true);
  if(Math.abs(size-1000f/2200)>0.001)throw new AssertionError("long text proportional sizing");
  if(PdfEditRules.autoSizeV672(1000,10000,1,12,true)<.25f)throw new AssertionError("readable bound");
  if(PdfEditRules.autoSizeV672(1000,2200,1,12,false)!=1f)throw new AssertionError("explicit opt-out");
  float[] fit=PdfEditRules.fitV600(1000/size,2200,true,100);
  if(Math.abs(fit[0]-100)>0.01)throw new AssertionError("horizontal preservation");
  int w=500,h=700;int[] pixels=new int[w*h];Arrays.fill(pixels,0xffffffff);
  if(!SmartRulesV669.ruledFieldsV672(pixels,w,h,0).isEmpty())throw new AssertionError("blank image");
  for(int x=100;x<300;x++)pixels[300*w+x]=0xff000000;
  List<Map<String,Object>> found=SmartRulesV669.ruledFieldsV672(pixels,w,h,2);
  if(found.size()!=1||!found.get(0).get("page").equals(2))throw new AssertionError("rule not found");
  if(Math.abs((Double)found.get(0).get("x")-.2)>.01)throw new AssertionError("geometry");
  System.out.println("V672 native regression PASS");
 }
}
