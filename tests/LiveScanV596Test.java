public class LiveScanV596Test {
    static void check(boolean b,String m){if(!b)throw new AssertionError(m);}
    public static void main(String[] args) {
        int w=240,h=320;
        double[][] outer=LivePageGateV593Test.q(.08,.09,.84,.82);
        double[][] top=LivePageGateV593Test.q(.18,.20,.64,.59);
        double[][] label=LivePageGateV593Test.q(.32,.33,.32,.28);
        check(PageOutlineV476.foregroundCandidate(outer,top),"substantial inner page");
        check(!PageOutlineV476.foregroundCandidate(outer,label),"address label must not steal selection");
        float[] y=LivePageGateV593Test.picture(outer), cb=new float[w*h],cr=new float[w*h];
        for(int j=0;j<h;j++)for(int i=0;i<w;i++){
            double x=i/(w-1.0),z=j/(h-1.0);
            if(x>=.18&&x<=.82&&z>=.20&&z<=.79){int p=j*w+i;y[p]=145;cb[p]=54;cr[p]=-28;}
        }
        check(PageOutlineV476.chromaBoundary(cb,cr,w,h,top)>30,"four-sided foreground contrast");
        check(PageOutlineV476.chromaBoundary(cb,cr,w,h,outer)<1,"background has no color transition");
        var guided=PageOutlineV476.trackLiveOriented(y,cb,cr,w,h,0,top);
        check(guided.verified&&PageOutlineV476.sameDocument(top,guided.corners),"JPEG re-fit stays on chosen document");
        var live=PageOutlineV476.analyzeLiveOriented(y,cb,cr,w,h,0);
        check(live.verified&&PageOutlineV476.sameDocument(top,live.corners),"live detection chooses upper colored sheet");
        System.out.println("LiveScanV596Test PASS: stacked color sheet, inner label rejection and guided still-image crop.");
    }
}
