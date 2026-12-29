/** Stable preference validation, independent of Flutter and Android. */
public final class PreferencesV47 {
    private PreferencesV47(){}
    public static String theme(String raw, boolean oldDark, boolean hadOld) {
        if("system".equals(raw)||"light".equals(raw)||"dark".equals(raw))return raw;
        return hadOld?(oldDark?"dark":"light"):"system";
    }
    public static String quality(String raw){
        return "small".equals(raw)||"balanced".equals(raw)?raw:"high";
    }
    public static int maxSide(String quality){
        switch(quality(quality)){case "small":return 1800;case "balanced":return 2600;default:return 3600;}
    }
    public static int jpegQuality(String quality){
        switch(quality(quality)){case "small":return 82;case "balanced":return 92;default:return 97;}
    }
    public static String format(String raw){
        return "JPG".equals(raw)||"PNG".equals(raw)?raw:"PDF";
    }
    public static int pdfMaxSide(String quality) {
        return "small".equals(quality) ? 1600 : "high".equals(quality) ? 3000 : 2200;
    }
    public static int pdfJpegQuality(String quality) {
        return "small".equals(quality) ? 72 : "high".equals(quality) ? 92 : 82;
    }
}
