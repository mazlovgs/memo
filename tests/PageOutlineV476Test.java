import java.util.Arrays;
public class PageOutlineV476Test {
    static final int W=240,H=320;
    static void check(boolean yes,String s){if(!yes)throw new AssertionError(s);}
    static double[][] norm(double[][] q){double[][] n=new double[4][2];for(int i=0;i<4;i++){n[i][0]=q[i][0]/(W-1);n[i][1]=q[i][1]/(H-1);}return n;}
    static void expect(String name,float[] y,float[] cb,float[] cr,double[][] actual,double max){
        double[][] found=PageOutlineV476.detect(y,cb,cr,W,H);
        double error=CaptureGeometry.maxDelta(found,norm(actual));
        check(error<=max,name+" max normalized corner error "+error+" "+Arrays.deepToString(found));
        System.out.printf("%s: %.4f max normalized corner error%n",name,error);
    }
    static void reject(String name,float[] y){
        check(PageOutlineV476.detect(y,null,null,W,H).length==0,name+" incorrectly detected");
    }
    public static void main(String[] args){
        double[][] q={{36,44},{201,57},{187,279},{45,264}};
        expect("white/dark",DocumentDetectorTest.image(q,60,225,true),null,null,q,.035);
        expect("pale background",DocumentDetectorTest.image(q,205,232,false),null,null,q,.035);
        expect("dark card",DocumentDetectorTest.image(q,218,58,false),null,null,q,.035);
        double[][] perspective={{66,42},{196,82},{218,266},{28,285}};
        expect("perspective",DocumentDetectorTest.image(perspective,65,245,true),null,null,perspective,.04);
        double[][] large={{9,14},{230,18},{229,303},{12,300}};
        expect("large page",DocumentDetectorTest.image(large,155,228,false),null,null,large,.035);
        float[] textured=DocumentDetectorTest.image(q,130,221,true);
        for(int y=0;y<H;y++)for(int x=0;x<W;x++){int k=y*W+x;if(textured[k]<160&&textured[k]>90)textured[k]+=18*Math.sin(y*.23+x*.035)+9*Math.sin(y*.7+x*.13);}
        expect("textured",textured,null,null,q,.04);
        float[] textureCb=new float[W*H],textureCr=new float[W*H];
        for(int i=0;i<textured.length;i++){if(textured[i]<170){textureCb[i]=-22;textureCr[i]=32;}}
        expect("colored textured",textured,textureCb,textureCr,q,.04);
        double[][] top={{36,44},{201,57},{195,200},{42,190}};
        double[][] lower={{18,135},{183,100},{222,264},{55,293}};
        for(int fg:new int[]{220,216}){
            float[] base=DocumentDetectorTest.image(lower,110,210,false),overlay=DocumentDetectorTest.image(top,0,fg,false);
            for(int i=0;i<base.length;i++)if(overlay[i]>100)base[i]=overlay[i];
            expect("stacked "+fg,base,null,null,top,.04);
            float[] stackCb=new float[W*H],stackCr=new float[W*H];
            for(int i=0;i<base.length;i++) if(base[i]<150){stackCb[i]=-35;stackCr[i]=35;}
            expect("colored stacked "+fg,base,stackCb,stackCr,top,.04);
        }
        // Colour-only edge (the same Y inside and outside) and large high
        // contrast address window must not trick the detector into cropping the window.
        float[] y=DocumentDetectorTest.image(top,115,115,false), cb=new float[W*H],cr=new float[W*H];
        float[] mask=DocumentDetectorTest.image(top,0,220,false);
        for(int i=0;i<y.length;i++){
            boolean in=mask[i]>100;
            cb[i]=in?38:-24;cr[i]=in?-25:36;
            int x=i%W,row=i/W;
            if(in&&x>=55&&x<=182&&row>=85&&row<=145){y[i]=231;cb[i]=0;cr[i]=0;}
        }
        expect("colour document with address window",y,cb,cr,top,.035);
        PageOutlineV476.Result original=PageOutlineV476.analyze(y,cb,cr,W,H);
        check(original.verified,"colour outer outline must be shutter eligible");
        // CameraX stores portrait frames in a landscape-oriented sensor buffer.
        float[] yr=new float[y.length],ur=new float[y.length],vr=new float[y.length];
        for(int row=0;row<H;row++)for(int x=0;x<W;x++){
            int old=row*W+x,rot=(W-1-x)*H+row;
            yr[rot]=y[old];ur[rot]=cb[old];vr[rot]=cr[old];
        }
        PageOutlineV476.Result rotated=PageOutlineV476.analyzeOriented(yr,ur,vr,H,W,90);
        check(rotated.verified&&CaptureGeometry.maxDelta(rotated.corners,original.corners)<1e-10,"sensor rotation must match photo");
        // A disagreement with the legacy detector on a colour scene is a
        // review hint only; no automatic shutter may rely on that hint.
        float[] weakBase=DocumentDetectorTest.image(lower,110,210,false),weakTop=DocumentDetectorTest.image(top,0,216,false);
        float[] weakCb=new float[y.length],weakCr=new float[y.length];
        for(int i=0;i<weakBase.length;i++){
            if(weakTop[i]>100)weakBase[i]=weakTop[i];
            if(weakBase[i]<150){weakCb[i]=-35;weakCr[i]=35;}
        }
        PageOutlineV476.Result fallback=PageOutlineV476.analyze(weakBase,weakCb,weakCr,W,H);
        check(CaptureGeometry.valid(fallback.corners)&&!fallback.verified,"inconclusive colour fallback must not auto-capture");

        reject("clipped page",DocumentDetectorTest.image(new double[][]{{-25,44},{201,57},{187,279},{-16,264}},60,225,true));
        float[] blank=new float[W*H];Arrays.fill(blank,205);reject("flat",blank);
        for(int row=0;row<H;row++)for(int x=0;x<W;x++)blank[row*W+x]=Math.hypot(x-120,row-160)<86?230:70;
        reject("circle",blank);
        double[][] stable={{.15,.25},{.85,.25},{.85,.75},{.15,.75}};
        double[][] folded={{.15,.25},{.90,.25},{.90,.75},{.15,.75}};
        double[][] different={{.10,.10},{.95,.10},{.95,.90},{.10,.90}};
        check(PageOutlineV476.sameDocument(stable,folded),"same page fold can be refined in JPEG");
        check(!PageOutlineV476.sameDocument(stable,different),"unrelated lower sheet cannot replace live crop");
        LiveQuadTrackerV475 motion=new LiveQuadTrackerV475();
        LiveQuadTrackerV475.State state=null;
        for(int i=0;i<5;i++)state=motion.update(original.corners,1000+i*100);
        check(LiveQuadTrackerV475.canCapture(state,1450),"verified color page reaches capture lock");
        state=motion.update(fallback.verified?fallback.corners:new double[0][],1500);
        check(!LiveQuadTrackerV475.canCapture(state,1500),"unverified fallback breaks capture lock");
        System.out.println("PageOutlineV476Test PASS");
    }
}
