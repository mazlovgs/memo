import java.net.URI;
import java.util.Set;
import java.util.regex.Pattern;
/** Data minimization rule shared with the scanner; never persists authentication codes. */
public final class CodeHistoryV694 {
    private static final Pattern SECRET=Pattern.compile("token|password|passwd|secret|auth|session|access[_-]?key|login|otp",Pattern.CASE_INSENSITIVE);
    // Opaque pairing-shaped payloads are private, but do not prove a provider.
    private static final Pattern OPAQUE_PAIRING=Pattern.compile("^[0-9]{1,3}@[A-Za-z0-9+/_=-]{16,}(?:,[A-Za-z0-9+/_=-]{12,}){2,5}$");
    /** Provider name only when protocol/host AND pairing evidence are explicit. */
    public static String pairingProviderV697(String raw){
        if(raw==null||raw.length()>8192)return "";
        try{URI u=URI.create(raw.trim());String scheme=u.getScheme()==null?"":u.getScheme().toLowerCase(java.util.Locale.ROOT);
            String host=u.getHost()==null?"":u.getHost().toLowerCase(java.util.Locale.ROOT);
            String path=u.getPath()==null?"":u.getPath().toLowerCase(java.util.Locale.ROOT);
            boolean pairing=Pattern.compile("(?:login|linked[_/-]?devices|device[_/-]?(?:link|pair)|pairing|link[_/-]?device)").matcher(path+"/"+host).find();
            if(scheme.equals("tg")&&(host.equals("login")||path.equals("/login")))return "Telegram";
            if((scheme.equals("whatsapp")&&(host.equals("linkdevice")||host.equals("pairing")||pairing))||((scheme.equals("https")||scheme.equals("http"))&&(host.equals("web.whatsapp.com")||host.equals("wa.me")||host.equals("whatsapp.com")||host.equals("www.whatsapp.com"))&&pairing))return "WhatsApp";
        }catch(IllegalArgumentException ignored){}
        return "";
    }
    public static boolean sensitive(String raw){
        if(raw==null||raw.length()>8192||OPAQUE_PAIRING.matcher(raw.trim()).matches()||!pairingProviderV697(raw).isEmpty()||SECRET.matcher(raw).find()||raw.regionMatches(true,0,"WIFI:",0,5))return true;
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
