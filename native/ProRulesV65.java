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
    private static final String AMOUNT="[0-9]+(?:[., \\u00a0][0-9]{3})*[.,][0-9]{2}";
    private static final Pattern MONEY=Pattern.compile("(?<![0-9])("+AMOUNT+")(?![0-9%])");
    private static final Pattern TOTAL_LABEL=Pattern.compile("(?iu)^\\s*(?:grand\\s+total|amount\\s+due|total(?:\\s+(?:due|amount|to\\s+pay))?|gesamt(?:betrag|summe)?|endbetrag|zahlbetrag|zu\\s+zahlen|summe|genel\\s+toplam|ödenecek(?:\\s+tutar)?|toplam(?:\\s+tutar)?)\\b");
    private static final Pattern NON_TOTAL=Pattern.compile("(?iu)\\b(?:subtotal|sub\\s+total|zwischen(?:summe|betrag)|teilsumme|ara\\s+toplam|netto|net|mwst|ust|vat|kdv|steuer|vergi|discount|rabatt|indirim|cashback|change|rückgeld|para\\s+üstü|gegeben|tendered)\\b");
    private static final Pattern HEADER=Pattern.compile("(?iu)^(?:rechnung(?:snummer)?|kassenbon|beleg|quittung|receipt|invoice|tax\\s+invoice|fatura|fiş|tarih|date|datum|telefon|tel\\.?|www\\.|https?://|uid|ust-id|vat|kdv|steuernummer|filiale|kasse|terminal|bon\\s*nr|thanks|thank\\s+you|danke|willkommen|hoş\\s+geldiniz)(?:\\b|\\s|:|$)");
    private static String seller(String[] lines){
        String candidate="";
        for(int i=0;i<Math.min(lines.length,10);i++){
            String l=lines[i].trim();
            if(l.length()<3||!l.matches(".*\\p{L}.*")||HEADER.matcher(l).find()||
                DATE.matcher(l).find()||MONEY.matcher(l).find()||l.contains("@")||
                l.matches("(?iu).*(?:straße|strasse|street|mahalle|caddesi|sokak|gasse)\\b.*")||
                l.matches("^\\d{4,5}\\s+.*")||l.matches(".*\\d{5,}.*"))continue;
            if(l.matches("(?iu).*\\b(?:gmbh|ag|kg|ltd|limited|inc|a\\.ş\\.|gesmbh)\\s*\\.?$"))return l.substring(0,Math.min(l.length(),100));
            if(candidate.isEmpty())candidate=l.substring(0,Math.min(l.length(),100));
        }
        return candidate;
    }
    private static String total(String[] lines){
        String chosen="";int best=-1;
        for(int i=0;i<lines.length;i++){
            String l=lines[i].trim();Matcher label=TOTAL_LABEL.matcher(l);
            if(!label.find()||NON_TOTAL.matcher(l).find())continue;
            String after=l.substring(label.end());Matcher m=MONEY.matcher(after);
            String found="";
            while(m.find())found=m.group(1);
            if(found.isEmpty()&&i+1<lines.length){
                String next=lines[i+1].trim();
                if(next.matches("(?iu)(?:EUR|USD|CHF|GBP|TRY|€|₺|£)?\\s*"+AMOUNT+"\\s*(?:EUR|USD|CHF|GBP|TRY|€|₺|£)?")){
                    Matcher nm=MONEY.matcher(next);if(nm.find())found=nm.group(1);
                }
            }
            int priority=label.group().toLowerCase(Locale.ROOT).matches(".*(?:grand|due|endbetrag|zahlbetrag|zahlen|ödenecek|genel|gesamtbetrag).*")?2:1;
            if(!found.isEmpty()&&priority>=best){chosen=found;best=priority;}
        }
        return chosen;
    }
    public static Map<String,String> receipt(String text){
        Map<String,String> r=new LinkedHashMap<>();
        String[] lines=text.split("\\R");
        Matcher date=DATE.matcher(text);
        r.put("seller",seller(lines));r.put("date",date.find()?date.group():"");r.put("total",total(lines));
        r.put("time",first(text,"(?<![0-9])(?:[01]?[0-9]|2[0-3]):[0-5][0-9](?::[0-5][0-9])?(?![0-9])",0));
        r.put("currency",first(text,"(?iu)(?:\\b(?:EUR|USD|CHF|GBP|TRY)\\b|€|₺|£)",0));
        r.put("tax",first(text,"(?iu)(?:mwst|ust|vat|kdv|steuer|vergi)[^\\d\\n]{0,20}(?:[0-9]+[.,][0-9]+%?[^\\d\\n]{1,12})?([0-9]+[.,][0-9]{2})(?![0-9%])",1));
        r.put("number",first(text,"(?iu)(?:rechnungsnummer|rechnungsnr\\.?|invoice\\s*(?:no\\.?|number)|fatura\\s*(?:no\\.?|numarası))\\s*[:#]?\\s*([A-Z0-9][A-Z0-9/-]{1,40})",1));
        boolean card=Pattern.compile("(?imu)^\\s*(?:kart(?:la)?|kredi\\s+kartı|bankomat|kartenzahlung|ec-karte|visa|mastercard|card(?:\\s+payment)?)(?:\\b|:)").matcher(text).find();
        boolean cash=Pattern.compile("(?imu)^\\s*(?:nakit|barzahlung|bar|cash)(?:\\b|:)").matcher(text).find();
        r.put("payment",card==cash?"":card?"card":"cash");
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
