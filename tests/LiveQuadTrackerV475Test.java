import java.util.Random;
public class LiveQuadTrackerV475Test {
    static final double[][] PAGE={{.15,.20},{.82,.20},{.82,.73},{.15,.73}};
    static final double[][] OUTER={{.07,.10},{.92,.10},{.92,.86},{.07,.86}};
    static final double[][] NONE=new double[0][];
    static void check(boolean b,String m){if(!b)throw new AssertionError(m);}
    static double[][] shift(double[][] q,double dx,double dy){
        double[][] out=new double[4][2];
        for(int i=0;i<4;i++){out[i][0]=q[i][0]+dx;out[i][1]=q[i][1]+dy;}return out;
    }
    static LiveQuadTrackerV475.State lock(LiveQuadTrackerV475 t,long start){
        LiveQuadTrackerV475.State s=null;
        for(int i=0;i<5;i++)s=t.update(PAGE,start+100*i);
        check(LiveQuadTrackerV475.canCapture(s,start+420),"stable page eligible");
        return s;
    }
    public static void main(String[] args){
        LiveQuadTrackerV475 t=new LiveQuadTrackerV475();
        LiveQuadTrackerV475.State s=lock(t,1000);
        Random rand=new Random(475);double max=0;
        for(int i=0;i<15;i++){
            double[][] noisy=shift(PAGE,(rand.nextDouble()-.5)*.021,(rand.nextDouble()-.5)*.021);
            s=t.update(noisy,1500+i*100);
            check(LiveQuadTrackerV475.canCapture(s,1520+i*100),"subpixel jitter doesn't reset lock");
            max=Math.max(max,CaptureGeometry.maxDelta(PAGE,s.corners));
        }
        check(max<.010,"filtered jitter "+max);
        long now=3000;
        s=t.update(OUTER,now);
        check(!s.fresh&&LiveQuadTrackerV475.visible(s,now)&&!LiveQuadTrackerV475.canCapture(s,now),"one outer detection held but not eligible");
        check(CaptureGeometry.maxDelta(s.corners,PAGE)<.010,"no jump from inner to outer");
        s=t.update(PAGE,now+=100);
        check(s.fresh&&s.count==1&&!LiveQuadTrackerV475.canCapture(s,now),"return to inner requires fresh stability");
        s=t.update(OUTER,now+=100);
        s=t.update(PAGE,now+=100);
        check(!LiveQuadTrackerV475.canCapture(s,now),"alternating pages never capture");
        s=t.update(OUTER,now+=100);
        s=t.update(OUTER,now+=100);
        check(s.fresh&&s.count==1&&CaptureGeometry.maxDelta(s.corners,OUTER)<1e-8,"confirmed new page switches without blending");
        for(int i=0;i<4;i++)s=t.update(OUTER,now+=100);
        check(LiveQuadTrackerV475.canCapture(s,now),"new page gets own stability");
        s=t.update(NONE,now+=100);
        check(!s.fresh&&LiveQuadTrackerV475.visible(s,now)&&!LiveQuadTrackerV475.canCapture(s,now),"missed frame holds outline only");
        s=t.update(NONE,now+=400);
        check(!LiveQuadTrackerV475.visible(s,now)&&s.corners.length==0,"missing page outline expires");
        t.reset();s=lock(t,6000);
        check(!LiveQuadTrackerV475.canCapture(s,7050),"stale lock expires");
        s=t.update(PAGE,7050);
        check(s.count==1&&!LiveQuadTrackerV475.canCapture(s,7050),"long frame gap resets");
        t.reset();s=lock(t,8000);
        for(int i=1;i<=8;i++){
            s=t.update(shift(PAGE,.012*i,0),8400+i*100);
            if(i>=4)check(!LiveQuadTrackerV475.canCapture(s,8400+i*100),"continuous drift must not capture");
        }
        // State does not share mutable input or effect of following analyzer calls.
        t.reset();double[][] input=shift(PAGE,0,0);
        LiveQuadTrackerV475.State first=t.update(input,10000);
        input[0][0]=0;
        check(first.corners[0][0]==PAGE[0][0],"snapshot independent of analyzer input");
        System.out.printf("LiveQuadTrackerV475Test PASS: jitter %.4f, outer/inner switch, missing/stale frames, deliberate movement.%n",max);
    }
}
