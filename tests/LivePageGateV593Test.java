public class LivePageGateV593Test {
    static final int W=240,H=320;
    static double[][] q(double x,double y,double w,double h){return new double[][]{{x,y},{x+w,y},{x+w,y+h},{x,y+h}};}
    static float[] picture(double[][] q){
        float[] p=new float[W*H];
        for(int j=0;j<H;j++)for(int i=0;i<W;i++){
            boolean in=i/(W-1.0)>=q[0][0]&&i/(W-1.0)<=q[2][0]&&j/(H-1.0)>=q[0][1]&&j/(H-1.0)<=q[2][1];
            p[j*W+i]=in?220:65;
        }
        return p;
    }
    static void check(boolean b,String m){if(!b)throw new AssertionError(m);}
    public static void main(String[] args){
        double[][] full=q(.12,.10,.76,.80),small=q(.30,.30,.40,.45);
        float[] image=picture(full);
        check(LivePageGateV593.accepts(image,null,null,W,H,full),"full page");
        check(!LivePageGateV593.accepts(picture(small),null,null,W,H,small),"small label");
        check(!LivePageGateV593.accepts(image,null,null,W,H,q(.02,.02,.72,.72)),"unrelated edges");
        // Break the paper boundary completely above the centre: hand/curved edge.
        for(int y=20;y<100;y++)for(int x=20;x<90;x++)image[y*W+x]=220;
        check(!LivePageGateV593.accepts(image,null,null,W,H,full),"occluded edge");
        check(!LivePageGateV593.accepts(picture(q(.005,.1,.78,.8)),null,null,W,H,q(.005,.1,.78,.8)),"clipped page");
        check(PageOutlineV476.analyzeLiveOriented(picture(full),null,null,W,H,0).verified,"live entry accepts full paper");
        check(PageOutlineV476.analyzeLiveOriented(picture(full),null,null,W,H,90).verified,"live entry accepts rotated full paper");
        check(!PageOutlineV476.analyzeLiveOriented(picture(small),null,null,W,H,0).verified,"live entry rejects small label");
        double[][] angled={{35,42},{194,66},{215,261},{20,248}};
        check(PageOutlineV476.analyzeLiveOriented(DocumentDetectorTest.image(angled,55,218,false),null,null,W,H,0).verified,"live entry accepts angled paper");
        System.out.println("LivePageGateV593Test PASS");
    }
}
