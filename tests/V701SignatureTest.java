public class V701SignatureTest {
 public static void main(String[] args) {
  int count=0;
  for(double w:new double[]{320,1000,2000})for(double h:new double[]{320,1000,2000})for(double a:new double[]{.2,1,4})for(double x:new double[]{0,.25,.5,1})for(double y:new double[]{0,.3,1})for(double angle:new double[]{0,15,45,90,180,270}) {
   double[] p=SignatureGeometryV701.pose(w,h,a,x,y,.3,angle,.08,.75,.30);
   if(p[0]-p[4]/2 < -1e-8 || p[1]-p[5]/2 < -1e-8 || p[0]+p[4]/2>w+1e-8 || p[1]+p[5]/2>h+1e-8 || Math.abs(p[2]/p[3]-a)>1e-8)throw new AssertionError();
   count++;
  }
  System.out.println("V701 signature geometry PASS: "+count+" cases");
 }
}
