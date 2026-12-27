public class LiveScanV595Test {
    static void check(boolean value,String msg){if(!value)throw new AssertionError(msg);}
    public static void main(String[] args){
        double[][] page=LivePageGateV593Test.q(.12,.12,.76,.72);
        LiveQuadTrackerV475 t=new LiveQuadTrackerV475();
        t.update(page,1000);
        t.update(LiveQuadTrackerV475Test.shift(page,.022,0),1080);
        var s=t.update(LiveQuadTrackerV475Test.shift(page,-.023,0),1160);
        check(LiveQuadTrackerV475.canCapture(s,1170),"three verified frames permit rapid jitter-tolerant lock");
        s=t.update(new double[0][],1230);
        check(!LiveQuadTrackerV475.canCapture(s,1230),"missing frame never captures");
        check(!LiveScanRulesV472.stableV594(2,1000,1160,1170),"two frames insufficient");
        check(!LiveScanRulesV472.stableV594(3,1000,1160,1810),"old frames cannot capture");
        double[][] compact=LivePageGateV593Test.q(.18,.30,.64,.40);
        float[] screen=LivePageGateV593Test.picture(compact);
        check(PageOutlineV476.trackLiveOriented(screen,null,null,240,320,0,compact).verified,"current screen edges independently verified");
        float[] blank=new float[240*320];java.util.Arrays.fill(blank,100);
        check(!PageOutlineV476.trackLiveOriented(blank,null,null,240,320,0,compact).verified,"no tracking without current edges");
        check(LivePageGateV593.accepts(screen,null,null,240,320,compact),"smaller strong screen boundary accepted");
        for(int i=0;i<screen.length;i++)screen[i]=screen[i]>100?213:207;
        check(!LivePageGateV593.accepts(screen,null,null,240,320,compact),"weak compact fragment rejected");
        double[][] smaller=LivePageGateV593Test.q(.3,.30,.4,.45);
        check(!LivePageGateV593.accepts(LivePageGateV593Test.picture(smaller),null,null,240,320,smaller),"tiny labels rejected");
        t.reset();for(int i=0;i<8;i++)s=t.update(LiveQuadTrackerV475Test.shift(page,.013*i,0),2000+i*80);
        check(!LiveQuadTrackerV475.canCapture(s,2570),"continuous panning rejected");
        System.out.println("V5.9.5 live scanner PASS: rapid gate, tremor, compact screens, stale/dropout and panning.");
    }
}
