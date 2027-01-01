public class V713OcrRescueTest {
    static void check(boolean v,String m){if(!v)throw new AssertionError(m);}
    static void near(double a,double b){check(Math.abs(a-b)<1e-7,a+" != "+b);}
    public static void main(String[] args){
        check(OcrRescueV713.dimensions(2500,2800,6500000)==null,"normal route unchanged at limit");
        int[] a=OcrRescueV713.dimensions(4000,3000,6500000);
        check(a!=null&&(long)a[0]*a[1]<=6500000&&a[0]<4000&&a[1]<3000,"large recovery raster");
        int[] b=OcrRescueV713.dimensions(3000,4000,6500000);
        check(b!=null&&a[0]==b[1]&&a[1]==b[0],"rotation symmetry");
        int[] c=OcrRescueV713.dimensions(4000,3000,2500000);
        check(c!=null&&(long)c[0]*c[1]<=2500000,"heap budget");
        check(OcrRescueV713.dimensions(4000,3000,0)==null,"no headroom");
        check(OcrRescueV713.dimensions(Integer.MAX_VALUE,Integer.MAX_VALUE,6500000)==null,"no overflow");
        check(OcrRescueV713.dimensions(1,9000000,6500000)==null,"invalid geometry");
        near(OcrRescueV713.pixelBudget(104000000),6500000);near(OcrRescueV713.pixelBudget(16000000),1000000);
        double[] p=OcrRescueV713.project(a[0]*.1,a[1]*.2,a[0]*.3,a[1]*.05,a[1]*.04,a[0],a[1],4000,3000);
        near(p[0],400);near(p[1],600);near(p[2],1200);near(p[3],150);near(p[4],120);
        p=OcrRescueV713.project(0,0,a[0],a[1],12,a[0],a[1],4000,3000);
        near(p[2],4000);near(p[3],3000);
        check(OcrRescueV713.project(-1,0,20,20,12,a[0],a[1],4000,3000)==null,"negative");
        check(OcrRescueV713.project(a[0]-1,0,20,20,12,a[0],a[1],4000,3000)==null,"outside");
        check(OcrRescueV713.project(0,0,20,20,Double.NaN,a[0],a[1],4000,3000)==null,"NaN");
        System.out.println("V713 bounded OCR rescue / geometry PASS");
    }
}
