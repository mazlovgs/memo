// Device-independent timing gate. No automatic capture from stale or missing outlines.
public final class LiveScanRulesV472 {
    private LiveScanRulesV472() {}
    public static boolean stable(int count, long since, long frame, long now) {
        return count >= 3 && since > 0 && frame >= since
            && frame-since >= 350 && now >= frame && now-frame < 650;
    }
}
