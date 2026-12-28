import java.util.Arrays;
public class PdfEditRulesTest {
  static void approx(float a,float b){if(Math.abs(a-b)>.01f)throw new AssertionError(a+" != "+b);}
  static void fail(Runnable r){try{r.run();}catch(IllegalArgumentException ex){return;}throw new AssertionError("Invalid input accepted");}
  public static void main(String[] args){
    for(float[] page:new float[][]{{600,800},{800,600},{1,1}}){
      for(int x:new int[]{0,50,100})for(int y:new int[]{0,50,100})for(int width:new int[]{5,28,90})for(float aspect:new float[]{.2f,1,3,10}){
        float[] p=PdfEditRules.placement(page[0],page[1],aspect,x,y,width);
        if(p[0]<-.01||p[1]<-.01||p[0]+p[2]>page[0]+.01||p[1]+p[3]>page[1]+.01)throw new AssertionError(Arrays.toString(p));
        approx(p[2]/p[3],aspect);
        if(x==0)approx(p[0],0);if(x==100)approx(p[0]+p[2],page[0]);
        if(y==0)approx(p[1]+p[3],page[1]);if(y==100)approx(p[1],0);
      }
    }
    approx(PdfEditRules.adjustment(1000,700),-300);
    approx(PdfEditRules.adjustment(1000,0),-1000);
    approx(PdfEditRules.adjustment(1000,1000),0);
    fail(()->PdfEditRules.adjustment(1000,1001));fail(()->PdfEditRules.adjustment(0,0));
    fail(()->PdfEditRules.placement(600,800,0,50,50,20));
    fail(()->PdfEditRules.placement(600,800,2,101,50,20));
    float[] fit=PdfEditRules.fitV600(1000,1250,true,100);
    approx(fit[0],80);approx(fit[1],0);
    fit=PdfEditRules.fitV600(1000,800,true,90);
    approx(fit[0],90);approx(fit[1],-200);
    fail(()->PdfEditRules.fitV600(1000,1800,true,100));
    fail(()->PdfEditRules.fitV600(1000,1100,false,100));
    fail(()->PdfEditRules.fitV600(1000,1100,true,0));
    PdfEditRules.password("Test-1234");PdfEditRules.password("Şifre-123");
    fail(()->PdfEditRules.password("1234567"));fail(()->PdfEditRules.password("        "));
    fail(()->PdfEditRules.password("ş".repeat(64)));
    System.out.println("PdfEditRulesTest PASS: 324 signature placements, text advance compensation, password validation.");
  }
}
