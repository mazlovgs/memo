import java.util.regex.*;
import java.util.*;

/** Deterministic local rules; OCR candidates are never treated as verified data. */
public final class ProRulesV65 {
    private ProRulesV65(){}
    public static int[] maskPixels(double x,double y,double w,double h,int width,int height){
        if(!Double.isFinite(x)||!Double.isFinite(y)||!Double.isFinite(w)||!Double.isFinite(h)||
            x<0||y<0||w<=0||h<=0||x+w>1.000001||y+h>1.000001||width<1||height<1)
            throw new IllegalArgumentException("Invalid rectangle");
        return new int[]{Math.max(0,(int)Math.floor(x*width)),Math.max(0,(int)Math.floor(y*height)),
            Math.min(width,(int)Math.ceil((x+w)*width)),Math.min(height,(int)Math.ceil((y+h)*height))};
    }
    private static final Pattern DATE=Pattern.compile("(?<![0-9])(?:[0-9]{1,2}[./-][0-9]{1,2}[./-][0-9]{2,4}|[0-9]{4}-[0-9]{2}-[0-9]{2})(?![0-9])");
    private static final Pattern TOTAL=Pattern.compile("(?iu)\\b(?:gesamt(?:betrag)?|endbetrag|summe|total|toplam|ödenecek)\\b[^0-9\\n]*([0-9]+(?:[., ][0-9]{3})*[.,][0-9]{2})");
    public static Map<String,String> receipt(String text){
        Map<String,String> r=new LinkedHashMap<>();
        String[] lines=text.split("\\R");
        String seller="";
        for(String line:lines){String l=line.trim();if(l.length()>2&&l.matches(".*\\p{L}.*")){seller=l.substring(0,Math.min(l.length(),100));break;}}
        Matcher date=DATE.matcher(text),total=TOTAL.matcher(text);
        String amount="";
        while(total.find())amount=total.group(1);
        r.put("seller",seller);r.put("date",date.find()?date.group():"");r.put("total",amount);
        r.put("time",first(text,"(?<![0-9])(?:[01]?[0-9]|2[0-3]):[0-5][0-9](?::[0-5][0-9])?(?![0-9])",0));
        r.put("currency",first(text,"(?iu)(?:EUR|USD|CHF|GBP|TRY|€|₺|£)",0));
        r.put("tax",first(text,"(?iu)(?:mwst|ust|vat|kdv|steuer|vergi)[^\\d\\n]{0,20}(?:[0-9]+[.,][0-9]+%?[^\\d\\n]{1,12})?([0-9]+[.,][0-9]{2})(?![0-9%])",1));
        r.put("number",first(text,"(?iu)(?:rechnungsnummer|rechnungsnr\\.?|invoice\\s*(?:no\\.?|number)|fatura\\s*(?:no\\.?|numarası))\\s*[:#]?\\s*([A-Z0-9][A-Z0-9/-]{1,40})",1));
        return r;
    }
    private static String first(String text,String pattern,int group){Matcher m=Pattern.compile(pattern).matcher(text);return m.find()?m.group(group):"";}
    public static String csv(String input){
        String value=input==null?"":input;
        // Treat user/OCR text as data, never as spreadsheet formula.
        if(value.trim().matches("(?s)^[=+@-].*")||value.startsWith("\t")||value.startsWith("\r")||value.startsWith("\n"))value="'"+value;
        return "\""+value.replace("\"","\"\"")+"\"";
    }
}
