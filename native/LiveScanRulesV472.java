// Device-independent timing gate. No automatic capture from stale or missing outlines.
public final class LiveScanRulesV472 {
    private LiveScanRulesV472() {}
    public static boolean stable(int count, long since, long frame, long now) {
        return count >= 3 && since > 0 && frame >= since
            && frame-since >= 350 && now >= frame && now-frame < 650;
    }
    // A verified, fresh frame matching the already locked quad is enough at
    // shutter time. AF can briefly reset consecutive-frame counting.
    public static boolean shutterAfterLock(boolean enabled, boolean fresh,
            int corners, long frame, long now, double drift) {
        return enabled && fresh && corners == 4 && frame > 0 && now >= frame
            && now-frame < 650 && Double.isFinite(drift) && drift <= .040;
    }
    // V5.9.4: shorter lock, but still requires three verified observations
    // and a current frame; an overlay held while tracking is never enough.
    public static boolean stableV594(int count,long since,long frame,long now) {
        return count>=3 && since>0 && frame>=since && frame-since>=240
            && now>=frame && now-frame<650;
    }
    public static boolean shutterAfterLockV594(boolean enabled,boolean fresh,int corners,
            long frame,long now,double drift) {
        return enabled && fresh && corners==4 && frame>0 && now>=frame
            && now-frame<650 && Double.isFinite(drift) && drift<=.065;
    }
}

