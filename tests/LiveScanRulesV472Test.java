public class LiveScanRulesV472Test {
    private static void check(boolean value, String message) {
        if (!value) throw new AssertionError(message);
    }
    public static void main(String[] args) {
        check(!LiveScanRulesV472.stable(2, 1000, 1450, 1470), "need three detections");
        check(!LiveScanRulesV472.stable(4, 1000, 1300, 1320), "need elapsed hold");
        check(LiveScanRulesV472.stable(3, 1000, 1350, 1400), "stable document accepted");
        check(!LiveScanRulesV472.stable(6, 1000, 1400, 2050), "stale frame rejected");
        check(!LiveScanRulesV472.stable(0, 0, 1400, 1450), "missing document rejected");
        check(!LiveScanRulesV472.stable(2, 1500, 1800, 1810), "movement resets evidence");
        System.out.println("LiveScanRulesV472Test PASS");
    }
}
