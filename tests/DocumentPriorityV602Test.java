public class DocumentPriorityV602Test {
    static final int W=200,H=240;
    static float[] plane(float bg){float[] a=new float[W*H];java.util.Arrays.fill(a,bg);return a;}
    static void rect(float[] a,int x,int z,int r,int b,float c){for(int y=z;y<b;y++)for(int i=x;i<r;i++)a[y*W+i]=c;}
    static double[][] q(int x,int y,int r,int b){return new double[][]{{x/199.,y/239.},{r/199.,y/239.},{r/199.,b/239.},{x/199.,b/239.}};}
    static void expect(boolean v,String m){if(!v)throw new AssertionError(m);}
    public static void main(String[] args){
        float[] y=plane(35),cb=plane(128),cr=plane(128);
        rect(y,22,25,178,215,100);rect(cb,22,25,178,215,190);
        rect(y,56,52,144,177,240);rect(cb,56,52,144,177,128);
        double[][] inner=q(56,52,144,177),outer=q(22,25,178,215);
        expect(DocumentPriorityV602.preferOuter(y,cb,cr,W,H,outer,inner),"colored envelope before label");
        double[][] proposal=DocumentPriorityV602.propose(y,cb,cr,W,H,inner);
        expect(CaptureGeometry.valid(proposal)&&proposal[0][0]<.16&&proposal[2][0]>.84,"larger frame");
        y=plane(165);cb=plane(128);
        rect(y,22,25,178,215,32);rect(y,42,45,158,195,235);
        expect(DocumentPriorityV602.preferOuter(y,cb,cr,W,H,q(22,25,178,215),q(42,45,158,195)),"dark monitor bezel before display");
        expect(CaptureGeometry.valid(DocumentPriorityV602.propose(y,cb,cr,W,H,q(42,45,158,195))),"monitor outer frame");
        y=plane(30);cb=plane(128);rect(y,20,20,180,220,210);rect(y,43,48,158,192,245);
        expect(!DocumentPriorityV602.preferOuter(y,cb,cr,W,H,q(20,20,180,220),q(43,48,158,192)),"preserve front sheet");
        expect(!CaptureGeometry.valid(DocumentPriorityV602.propose(plane(128),cb,cr,W,H,null)),"no invented corners");
        System.out.println("V6.2 priority tests PASS");
    }
}
