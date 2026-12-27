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
        check(LiveScanRulesV472.shutterAfterLock(true,true,4,1500,1700,.015), "focus reset can use matching recent frame");
        check(!LiveScanRulesV472.shutterAfterLock(true,false,4,1500,1700,.015), "unverified frame rejected");
        check(!LiveScanRulesV472.shutterAfterLock(true,true,4,1500,2150,.015), "stale frame rejected");
        check(!LiveScanRulesV472.shutterAfterLock(true,true,4,1500,1700,.051), "movement rejected");
        check(!LiveScanRulesV472.shutterAfterLock(false,true,4,1500,1700,.015), "user disables auto");
        check(!LiveScanRulesV472.shutterAfterLock(true,true,0,1500,1700,.015), "no corners rejected");
        System.out.println("LiveScanRulesV472Test PASS");
    }
}
