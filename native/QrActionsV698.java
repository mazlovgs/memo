import java.net.URI;
import java.util.List;
import java.util.Locale;
import java.util.Set;

/** Explicit user actions only. No raw pairing token is ever needed to launch
 * a provider, and preview pixels are limited to a verified ordinary code. */
public final class QrActionsV698 {
    private QrActionsV698(){}
    public static List<String> providerPackages(String provider){
        if("Telegram".equals(provider))return List.of("org.telegram.messenger","org.telegram.messenger.web");
        if("WhatsApp".equals(provider))return List.of("com.whatsapp","com.whatsapp.w4b");
        return List.of();
    }
    public static String webTarget(String raw){
        if(raw==null||raw.length()>8192||raw.codePoints().anyMatch(Character::isISOControl))return "";
        String s=raw.trim();
        if(s.regionMatches(true,0,"www.",0,4))s="https://"+s;
        try{URI u=URI.create(s);String scheme=u.getScheme()==null?"":u.getScheme().toLowerCase(Locale.ROOT);
            if(!Set.of("http","https").contains(scheme)||u.getHost()==null||u.getHost().isBlank()||u.getRawUserInfo()!=null||CodeHistoryV694.sensitive(s))return "";
            return scheme+s.substring(u.getScheme().length());
        }catch(IllegalArgumentException ex){return "";}
    }
    public static boolean retail(String raw,String format){
        if(raw==null||format==null||!raw.matches("[0-9]+"))return false;
        // ITF may contain arbitrary non-retail data; only checked GTIN-14.
        if(format.equals("ITF")){
            if(raw.length()!=14)return false;
            int sum=0,m=3;for(int i=12;i>=0;i--){sum+=(raw.charAt(i)-'0')*m;m=4-m;}
            return (10-sum%10)%10==raw.charAt(13)-'0';
        }
        return Set.of("EAN_8","EAN_13","UPC_A","UPC_E").contains(format)&&BarcodeRulesV695.valid(raw,format);
    }
    public static boolean previewAllowed(String raw,String format){
        if(raw==null||format==null||CodeHistoryV694.sensitive(raw))return false;
        if(retail(raw,format))return true;
        String web=webTarget(raw);if(web.isEmpty())return false;
        // Only a public URL without query/fragment/user info. No camera crops
        // of authentication, Wi-Fi, contacts or arbitrary private messages.
        try{URI u=URI.create(web);return u.getRawQuery()==null&&u.getRawFragment()==null&&u.getRawUserInfo()==null;}catch(Exception e){return false;}
    }
    /** Crop a bounded region from rotated NV21 luma. ML Kit coordinates refer
     * to the upright image. The full frame and all surrounding pixels are
     * intentionally not returned. */
    public static int[] cropLuma(byte[] data,int w,int h,int rotation,int l,int t,int r,int b,int outW,int outH){
        if(data==null||w<=0||h<=0||(long)w*h>data.length||outW<1||outH<1||(long)outW*outH>512L*512||!Set.of(0,90,180,270).contains(rotation))throw new IllegalArgumentException("Invalid crop");
        int rw=rotation%180==0?w:h,rh=rotation%180==0?h:w;
        if(l<0||t<0||r>rw||b>rh||r<=l||b<=t)throw new IllegalArgumentException("Invalid crop bounds");
        int[] pixels=new int[outW*outH];
        for(int y=0;y<outH;y++)for(int x=0;x<outW;x++){
            int u=l+(int)((long)x*(r-l)/outW),v=t+(int)((long)y*(b-t)/outH);
            int sx,sy;switch(rotation){case 90:sx=v;sy=h-1-u;break;case 180:sx=w-1-u;sy=h-1-v;break;case 270:sx=w-1-v;sy=u;break;default:sx=u;sy=v;}
            int c=data[sy*w+sx]&255;pixels[y*outW+x]=0xff000000|c*0x010101;
        }
        return pixels;
    }
}
