public class LiveScanV597Test {
    static void check(boolean b,String m){if(!b)throw new AssertionError(m);}
    public static void main(String[] args){
        int w=240,h=320;
        double[][] outer=LivePageGateV593Test.q(.08,.09,.84,.82);
        double[][] top=LivePageGateV593Test.q(.18,.20,.64,.59);
        double[][] label=LivePageGateV593Test.q(.32,.33,.32,.28);
        float[] y=LivePageGateV593Test.picture(outer), cb=new float[w*h],cr=new float[w*h];
        for(int j=0;j<h;j++)for(int i=0;i<w;i++){
            double x=i/(w-1.0),z=j/(h-1.0);
            if(x>=.18&&x<=.82&&z>=.20&&z<=.79)y[j*w+i]=250;
        }
        check(PageOutlineV476.nestedSeamsV597(y,cb,cr,w,h,outer),"stack seam probe");
        check(PageOutlineV476.foregroundEvidenceV597(y,cb,cr,w,h,outer,top)>0,"pale upper sheet");
        check(PageOutlineV476.foregroundEvidenceV597(y,cb,cr,w,h,outer,label)==0,"tiny label must not steal selection");
        var live=PageOutlineV476.analyzeLiveOriented(y,cb,cr,w,h,0);
        check(live.verified&&PageOutlineV476.sameDocument(top,live.corners),"correct top sheet on full live search");
        System.out.println("LiveScanV597Test PASS: pale stack, interior seam probe and label rejection.");
    }
}
