import java.util.Arrays;

public final class PageOutlineV477Test {
    private static final int W=240,H=320;
    private static void check(boolean b,String message){if(!b)throw new AssertionError(message);}
    private static double[][] norm(double[][] p){double[][] q=new double[p.length][2];for(int i=0;i<p.length;i++){q[i][0]=p[i][0]/(W-1);q[i][1]=p[i][1]/(H-1);}return q;}
    private static float[] texturedPage(double[][] q){
        float[] y=DocumentDetectorTest.image(q,55,218,false);
        for(int i=0;i<y.length;i++)if(y[i]<100){
            int x=i%W,r=i/W;
            y[i]=(float)(95+38*Math.sin(x*.31+r*.23)+28*Math.cos(r*.17-x*.25));
        }
        return y;
    }
    private static void verify(float[] y,double[][] q,String name){
        PageOutlineV476.Result a=PageOutlineV476.analyze(y,null,null,W,H);
        check(a.verified&&CaptureGeometry.valid(a.corners),name+" missing credible outline");
        double e=CaptureGeometry.maxDelta(a.corners,norm(q));
        check(e<.027,name+" corner error "+e);
        System.out.printf(java.util.Locale.US,"%s: %.4f normalized corner error%n",name,e);
    }
    private static float[] scale(float[] a,float gain,float bias){
        float[] b=a.clone();for(int i=0;i<b.length;i++)b[i]=Math.max(0,Math.min(255,b[i]*gain+bias));return b;
    }
    public static void main(String[] args){
        double[][] trapezoid={{62,62},{179,66},{224,228},{12,225}};
        float[] y=texturedPage(trapezoid);
        double[][] region=UniformPageV477.candidate(y,null,null,W,H);
        check(CaptureGeometry.valid(region),"textured background surface path must work");
        verify(y,trapezoid,"angled blank page on patterned floor");
        verify(scale(y,.66f,0),trapezoid,"dark patterned floor");
        verify(scale(y,1.15f,0),trapezoid,"bright patterned floor");
        verify(scale(y,.858f,16),trapezoid,"limited-range YUV patterned floor");
        // A broad white address window must not bypass the outer-edge scorer.
        double[][] outer={{14,40},{225,45},{225,280},{14,282}},window={{30,89},{207,89},{207,235},{30,235}};
        float[] env=DocumentDetectorTest.image(outer,62,132,false);
        float[] mask=DocumentDetectorTest.image(window,0,234,false);
        float[] cb=new float[W*H],cr=new float[W*H];
        for(int i=0;i<env.length;i++){
            if(env[i]>100){cb[i]=32;cr[i]=-23;}
            if(mask[i]>100){env[i]=mask[i];cb[i]=-9;cr[i]=12;}
        }
        check(UniformPageV477.candidate(env,cb,cr,W,H).length==0,"address window must compete with outer outline");
        PageOutlineV476.Result full=PageOutlineV476.analyze(env,cb,cr,W,H);
        check(full.verified&&CaptureGeometry.maxDelta(full.corners,norm(outer))<.035,"outer envelope, not address window");
        float[] flat=new float[W*H];Arrays.fill(flat,208);
        check(UniformPageV477.candidate(flat,null,null,W,H).length==0,"flat background");
        check(UniformPageV477.candidate(texturedPage(new double[][]{{-16,42},{197,50},{205,280},{-20,280}}),null,null,W,H).length==0,"clipped surface must not invent corners");
        PageOutlineV476.Result clipped=PageOutlineV476.analyze(texturedPage(new double[][]{{-16,42},{197,50},{205,280},{-20,280}}),null,null,W,H);
        check(!clipped.verified,"clipped surface cannot auto-shoot");
        // Refined corners should remain close to the observed edge and
        // never leave the valid viewport.
        double[][] noisy={{65,60},{176,68},{227,225},{10,227}};
        double[][] fit=EdgeRefineV477.refine(y,null,null,W,H,norm(noisy),false);
        check(CaptureGeometry.valid(fit)&&CaptureGeometry.maxDelta(fit,norm(trapezoid))<.025,"local fit");
        System.out.println("PageOutlineV477Test PASS");
    }
}
