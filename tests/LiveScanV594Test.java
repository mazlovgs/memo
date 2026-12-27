public class LiveScanV594Test {
    private static void check(boolean b,String m){if(!b)throw new AssertionError(m);}
    private static final double[][] PAGE={{.12,.15},{.85,.15},{.85,.85},{.12,.85}};
    private static final double[][] EMPTY=new double[0][];
    private static double[][] shift(double d){return LiveQuadTrackerV475Test.shift(PAGE,d,0);}
    public static void main(String[] args){
        LiveQuadTrackerV475 t=new LiveQuadTrackerV475();
        LiveQuadTrackerV475.State s=t.update(PAGE,1000);
        s=t.update(shift(.018),1120);
        s=t.update(shift(-.018),1240);
        check(LiveQuadTrackerV475.canCapture(s,1250),"mild jitter must not restart");
        s=t.update(EMPTY,1340);
        check(!LiveQuadTrackerV475.canCapture(s,1340),"missing frame never captures");
        s=t.update(shift(.015),1440);
        check(LiveQuadTrackerV475.canCapture(s,1450),"single short dropout preserves evidence on return");
        s=t.update(EMPTY,1550);s=t.update(EMPTY,1660);
        s=t.update(PAGE,1770);
        check(!LiveQuadTrackerV475.canCapture(s,1770),"repeated misses expire evidence");
        check(!LiveQuadTrackerV475.canCapture(s,2500),"stale evidence");
        check(LiveScanRulesV472.shutterAfterLockV594(true,true,4,1500,1600,.055),"mild shutter drift");
        check(!LiveScanRulesV472.shutterAfterLockV594(true,true,4,1500,1600,.085),"large drift");
        check(!LiveScanRulesV472.shutterAfterLockV594(true,false,4,1500,1600,.01),"stale/held edge");
        check(!LiveScanRulesV472.shutterAfterLockV594(false,true,4,1500,1600,.01),"auto disabled");
        check(!LiveScanRulesV472.shutterAfterLockV594(true,true,4,1500,2200,.01),"old frame");
        float[] pale=LivePageGateV593Test.picture(PAGE);
        for(int i=0;i<pale.length;i++) pale[i]=pale[i]>100?213:207;
        check(LivePageGateV593.accepts(pale,null,null,240,320,PAGE),"weak but continuous page boundary");
        float[] flat=new float[240*320];java.util.Arrays.fill(flat,213);
        check(!LivePageGateV593.accepts(flat,null,null,240,320,PAGE),"flat background");
        System.out.println("LiveScanV594Test PASS");
    }
}
