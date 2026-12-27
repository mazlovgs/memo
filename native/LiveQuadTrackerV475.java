// Temporal tracking of ordered normalized document corners. Single analyzer thread.
// A held outline is ONLY a visual hint: it is never fresh capture evidence.
public final class LiveQuadTrackerV475 {
    public static final long HOLD_MS = 420;
    private static final long MAX_GAP_MS = 650;
    private static final double SWITCH_DISTANCE = .075;
    private static final double STABLE_STEP = .058;
    private static final double STABLE_DRIFT = .055;
    private static final double DEAD_BAND = .004;
    private static final double[][] EMPTY = new double[0][];
    public static final class State {
        public final double[][] corners;
        public final int count;
        public final long since, timestamp, observedAt;
        public final boolean fresh;
        State(double[][] corners,int count,long since,long timestamp,long observedAt,boolean fresh) {
            this.corners=copy(corners);this.count=count;this.since=since;
            this.timestamp=timestamp;this.observedAt=observedAt;this.fresh=fresh;
        }
    }
    private double[][] shown=EMPTY, raw=EMPTY, anchor=EMPTY, pending=EMPTY;
    private long timestamp=0, observedAt=0, since=0;
    private int count=0, misses=0;
    private double lastDx=0,lastDy=0;
    public void reset() {
        shown=raw=anchor=pending=EMPTY;
        timestamp=observedAt=since=0;count=0;misses=0;lastDx=lastDy=0;
    }
    private static double[][] copy(double[][] q) {
        double[][] c=new double[q.length][];
        for(int i=0;i<q.length;i++)c[i]=q[i].clone();
        return c;
    }
    private void resetEvidence() {count=0;since=0;anchor=EMPTY;raw=EMPTY;lastDx=lastDy=0;}
    private State state(boolean fresh) {return new State(shown,count,since,timestamp,observedAt,fresh);}
    public State update(double[][] candidate,long now) {
        if(observedAt>0&&(now<=observedAt||now-observedAt>=MAX_GAP_MS))reset();
        observedAt=now;
        if(!CaptureGeometry.valid(candidate)) {
            // Allow one short dropout to preserve the timer on re-acquisition.
            // No capture permission is returned during the missing frame.
            if(++misses>1||now-timestamp>220||CaptureGeometry.valid(pending))resetEvidence();
            pending=EMPTY;
            if(now-timestamp>HOLD_MS)shown=EMPTY;
            return state(false);
        }
        // Keep the existing document through one contradictory frame. If the
        // alternative is confirmed, switch the whole quad, never mix its corners.
        if(CaptureGeometry.valid(shown)&&CaptureGeometry.maxDelta(shown,candidate)>SWITCH_DISTANCE) {
            if(!CaptureGeometry.valid(pending)||CaptureGeometry.maxDelta(pending,candidate)>STABLE_STEP) {
                pending=copy(candidate);resetEvidence();
                if(now-timestamp>HOLD_MS)shown=EMPTY;
                return state(false);
            }
            shown=copy(candidate);resetEvidence();
        }
        if(misses>0&&now-timestamp>320)resetEvidence();
        pending=EMPTY;misses=0;
        double dx=0,dy=0;
        if(CaptureGeometry.valid(raw))for(int i=0;i<4;i++){dx+=(candidate[i][0]-raw[i][0])*.25;dy+=(candidate[i][1]-raw[i][1])*.25;}
        double step=Math.hypot(dx,dy),previous=Math.hypot(lastDx,lastDy);
        // Two coherent translations are different from alternating hand tremor.
        boolean panning=step>.007&&previous>.007&&dx*lastDx+dy*lastDy>step*previous*.65
            &&Math.hypot(dx+lastDx,dy+lastDy)>.020;
        lastDx=dx;lastDy=dy;
        boolean steady=!panning&&count>0&&CaptureGeometry.maxDelta(raw,candidate)<=STABLE_STEP
            &&CaptureGeometry.maxDelta(anchor,candidate)<=STABLE_DRIFT;
        if(!steady) {count=1;since=now;anchor=copy(candidate);}
        else count=Math.min(10,count+1);
        if(!CaptureGeometry.valid(shown))shown=copy(candidate);
        else {
            double delta=CaptureGeometry.maxDelta(shown,candidate);
            if(delta>DEAD_BAND) {
                double alpha=delta>.022?.70:.32;
                double[][] filtered=new double[4][2];
                for(int i=0;i<4;i++)for(int j=0;j<2;j++)
                    filtered[i][j]=shown[i][j]+alpha*(candidate[i][j]-shown[i][j]);
                shown=CaptureGeometry.valid(filtered)?filtered:copy(candidate);
            }
        }
        raw=copy(candidate);timestamp=now;
        return state(true);
    }
    public static boolean visible(State state,long now) {
        return CaptureGeometry.valid(state.corners)&&now>=state.timestamp
            &&now-state.timestamp<(state.fresh?MAX_GAP_MS:HOLD_MS);
    }
    public static boolean canCapture(State state,long now) {
        return state.fresh&&visible(state,now)&&LiveScanRulesV472.stableV594(state.count,state.since,state.timestamp,now);
    }
}
