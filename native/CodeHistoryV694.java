import java.net.URI;
import java.util.Set;
import java.util.regex.Pattern;
/** Data minimization rule shared with the scanner; never persists authentication codes. */
public final class CodeHistoryV694 {
    private static final Pattern SECRET=Pattern.compile("token|password|passwd|secret|auth|session|access[_-]?key|login|otp",Pattern.CASE_INSENSITIVE);
    public static boolean sensitive(String raw){
        if(raw==null||raw.length()>8192||SECRET.matcher(raw).find()||raw.regionMatches(true,0,"WIFI:",0,5))return true;
        try{URI u=URI.create(raw.trim());String s=u.getScheme();if(u.getRawFragment()!=null||u.getRawUserInfo()!=null||SECRET.matcher(u.getPath()==null?"":u.getPath()).find()||SECRET.matcher(u.getQuery()==null?"":u.getQuery()).find()||Pattern.compile("linked[_/-]?devices|device[_/-]?link|pairing",Pattern.CASE_INSENSITIVE).matcher(u.getPath()==null?"":u.getPath()).find())return true;return s!=null&&!Set.of("http","https","tel","mailto","sms","smsto","geo").contains(s.toLowerCase(java.util.Locale.ROOT));}
        catch(IllegalArgumentException e){return raw.contains(":");}
    }
    public static boolean persistable(String raw,String format){
        if(sensitive(raw))return false;
        if(Set.of("EAN_8","EAN_13","UPC_A","UPC_E","ITF").contains(format)&&raw.matches("[0-9]{8}|[0-9]{12,14}")&&BarcodeRulesV695.valid(raw,format))return true;
        try{URI u=URI.create(raw);return Set.of("http","https").contains(u.getScheme())&&u.getHost()!=null&&u.getUserInfo()==null&&u.getQuery()==null&&u.getFragment()==null&&(u.getPath().isEmpty()||u.getPath().equals("/"));}
        catch(Exception e){return false;}
    }
}
