public class LiveScanV598Test {
    static void check(boolean b,String m){if(!b)throw new AssertionError(m);}
    public static void main(String[] args){
        int w=240,h=320;
        double[][] q=LivePageGateV593Test.q(.12,.10,.76,.80);
        float[] y=LivePageGateV593Test.picture(q);
        check(LivePageGateV593.accepts(y,null,null,w,h,q),"plain page");
        // High-frequency background inside an apparently rectangular border.
        java.util.Random rand=new java.util.Random(598);
        for(int j=0;j<h;j++)for(int i=0;i<w;i++){
            double x=i/(w-1.0),z=j/(h-1.0);
            if(x>.13&&x<.87&&z>.11&&z<.89)y[j*w+i]=rand.nextBoolean()?225:70;
        }
        check(!LivePageGateV593.surfaceV598(y,null,null,w,h,q),"rough surface");
        float[] plain=LivePageGateV593Test.picture(q),cb=new float[w*h],cr=new float[w*h];
        for(int j=0;j<h;j++)for(int i=0;i<w;i++){
            if(j<h/2){cb[j*w+i]=55;cr[j*w+i]=-25;}
        }
        check(!LivePageGateV593.surfaceV598(plain,cb,cr,w,h,q),"mixed color seam");
        System.out.println("LiveScanV598Test PASS");
    }
}
