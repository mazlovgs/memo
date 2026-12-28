public class LiveScanV599Test {
    public static void main(String[] args) {
        int w=100,h=100;
        float[] y=new float[w*h],cb=new float[w*h],cr=new float[w*h];
        double[][] q={{.1,.1},{.9,.1},{.9,.9},{.1,.9}};
        java.util.Arrays.fill(y,190);
        if(!LivePageGateV593.interiorCoherenceV599(y,cb,cr,w,h,q))throw new AssertionError("plain document rejected");
        java.util.Arrays.fill(cr,90);
        if(!LivePageGateV593.interiorCoherenceV599(y,cb,cr,w,h,q))throw new AssertionError("uniform colored document rejected");
        for(int z=0;z<h;z++)for(int x=0;x<w;x++){
            int i=z*w+x;cr[i]=x<50?120:0;y[i]=(x%8<4)?65:225;
        }
        if(LivePageGateV593.interiorCoherenceV599(y,cb,cr,w,h,q))throw new AssertionError("mixed rough target accepted");
        System.out.println("LiveScanV599Test PASS");
    }
}
