import java.util.*;
public class V687RegressionTest {
 public static void main(String[] args){
  var words=List.of(new OfficeDocuments.PositionedText("Name",0,0,20,10,10,"Arial",false,false));
  var a=V686RegressionTest.grid(28,8,"Name");var b=V686RegressionTest.grid(3,8,"Name");
  V686RegressionTest.check(TospikEngineManagerV686.chooseOpenForm(a,b,words)==b);
  V686RegressionTest.check(TospikEngineManagerV686.chooseOpenForm(a,V686RegressionTest.grid(3,8,"Wrong"),words)==a);
  V686RegressionTest.check(TospikEngineManagerV686.chooseOpenForm(a,V686RegressionTest.grid(3,0,"Name"),words)==a);
  V686RegressionTest.check(TospikEngineManagerV686.acquireSecondary());
  V686RegressionTest.check(!TospikEngineManagerV686.acquireSecondary());
  TospikEngineManagerV686.releaseSecondary();
  V686RegressionTest.check(TospikEngineManagerV686.acquireSecondary());TospikEngineManagerV686.releaseSecondary();
  System.out.println("V687: 6 checks PASS");
 }
}
