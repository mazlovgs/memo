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
    private static final Pattern DATE=Pattern.compile("(?<![0-9])(?:[0-9]{1,2}\\s*[./-]\\s*[0-9]{1,2}\\s*[./-]\\s*[0-9]{2,4}|[0-9]{4}\\s*-\\s*[0-9]{2}\\s*-\\s*[0-9]{2})(?![0-9])");
    private static final Pattern CLOCK=Pattern.compile("(?<![0-9.,])(?:[01]?[0-9]|2[0-3])\\s*:\\s*[0-5][0-9](?::[0-5][0-9])?(?![0-9.,])");
    /** Reassemble fragments from OCR blocks into physical receipt rows. */
    public static String receiptRows(List<? extends Map<String,?>> regions){
        final class Cell {
            final double x,y,h; final String text;
            Cell(Map<String,?> m){x=((Number)m.get("x")).doubleValue();y=((Number)m.get("y")).doubleValue();h=((Number)m.get("height")).doubleValue();text=String.valueOf(m.get("text")).trim();}
            double center(){return y+h/2;}
        }
        List<Cell> cells=new ArrayList<>();
        for(Map<String,?> m:regions)try{Cell c=new Cell(m);if(!c.text.isEmpty()&&Double.isFinite(c.x)&&Double.isFinite(c.y)&&Double.isFinite(c.h)&&c.h>0)cells.add(c);}catch(RuntimeException ignored){}
        cells.sort(Comparator.comparingDouble(Cell::center));
        List<List<Cell>> rows=new ArrayList<>();
        for(Cell cell:cells){
            List<Cell> row=rows.isEmpty()?null:rows.get(rows.size()-1);
            if(row==null||Math.abs(row.get(0).center()-cell.center())>Math.min(row.get(0).h,cell.h)*.50){row=new ArrayList<>();rows.add(row);}
            row.add(cell);
        }
        StringJoiner text=new StringJoiner("\n");
        for(List<Cell> row:rows){row.sort(Comparator.comparingDouble(c->c.x));StringJoiner line=new StringJoiner(" ");for(Cell c:row)line.add(c.text);text.add(line.toString());}
        return text.toString();
    }
    private static final String AMOUNT="[0-9]+(?:[., \\u00a0][0-9]{3})*[.,][0-9]{2}";
    private static final Pattern MONEY=Pattern.compile("(?<![0-9])("+AMOUNT+")(?![0-9%])");
    private static final Pattern TOTAL_LABEL=Pattern.compile("(?iu)^\\s*(?:grand\\s+total|amount\\s+due|total(?:\\s+(?:due|amount|to\\s+pay))?|gesamt(?:betrag|summe)?|endbetrag|zahlbetrag|zu\\s+zahlen|summe|genel\\s+toplam|ödenecek(?:\\s+tutar)?|toplam(?:\\s+tutar)?)\\b");
    private static final Pattern NON_TOTAL=Pattern.compile("(?iu)\\b(?:subtotal|sub\\s+total|zwischen(?:summe|betrag)|teilsumme|ara\\s+toplam|netto|net|mwst|ust|vat|kdv|steuer|vergi|discount|rabatt|indirim|cashback|change|rückgeld|para\\s+üstü|gegeben|tendered)\\b");
    private static final Pattern HEADER=Pattern.compile("(?iu)^(?:rechnung(?:snummer)?|kassenbon|beleg|quittung|receipt|invoice|tax\\s+invoice|fatura|fiş|tarih|date|datum|telefon|tel\\.?|www\\.|https?://|uid|ust-id|vat|kdv|steuernummer|filiale|kasse|terminal|bon\\s*nr|thanks|thank\\s+you|danke|willkommen|hoş\\s+geldiniz)(?:\\b|\\s|:|$)");
    private static String seller(String[] lines){
        String candidate="";boolean header=true;
        for(int i=0;i<Math.min(lines.length,18);i++){
            String l=lines[i].trim();
            if(i<10&&l.matches("(?iu)^(?:LIDL|ALDI|HOFER|BILLA(?: PLUS)?|SPAR|INTERSPAR|MIGROS)(?:\\s+(?:Österreich|Austria|GmbH|AG))?\\s*$"))return l;
            if(DATE.matcher(l).find()||MONEY.matcher(l).find()||l.matches("(?iu)^(?:artikel|bezeichnung|menge|produkt|amount|preis|qty|product|ürün)\\b.*")) header=false;
            if(l.length()<3||!l.matches(".*\\p{L}.*")||HEADER.matcher(l).find()||
                DATE.matcher(l).find()||MONEY.matcher(l).find()||l.contains("@")||
                l.matches("(?iu).*(?:straße|strasse|street|mahalle|caddesi|sokak|gasse)\\b.*")||
                l.matches("^\\d{4,5}\\s+.*")||l.matches(".*\\d{5,}.*"))continue;
            if(l.matches("(?iu).*\\b(?:gmbh|ag|kg|ltd|limited|inc|a\\.ş\\.|gesmbh)\\s*\\.?$")){
                if(l.matches("(?iu)^(?:gmbh|ag|kg|ltd|limited|inc|gesmbh)$")&&i>0){
                    String prev=lines[i-1].trim();if(prev.matches(".*\\p{L}.*")&&!MONEY.matcher(prev).find()&&!HEADER.matcher(prev).find())l=prev+" "+l;
                }
                return l.substring(0,Math.min(l.length(),100));
            }
            if(header&&candidate.isEmpty()&&i<5&&l.replaceAll("[^\\p{L}]","").length()>=4) candidate=l.substring(0,Math.min(l.length(),100));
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
    private static String validDate(String text){
        Matcher m=DATE.matcher(text);
        while(m.find()){
            String value=m.group().replaceAll("\\s+","");
            String[] parts=value.split("[./-]");
            try{
                int a=Integer.parseInt(parts[0]),b=Integer.parseInt(parts[1]),c=Integer.parseInt(parts[2]);
                int year=parts[0].length()==4?a:(c<100?2000+c:c);
                int day=parts[0].length()==4?c:a;
                if(year<1900||year>2100)continue;
                GregorianCalendar calendar=new GregorianCalendar();calendar.clear();calendar.setLenient(false);calendar.set(year,b-1,day);calendar.getTime();
                return value;
            }catch(RuntimeException ignored){}
        }
        return "";
    }
    public static String normalizeReceiptSpacingV671(String text){
        // OCR token separation within a monetary decimal, not across rows.
        return text.replaceAll("(?<=\\d)([,.])[ \t]+(?=\\d{2}(?!\\d))","$1");
    }
    public static Map<String,String> receipt(String text){
        Map<String,String> r=new LinkedHashMap<>();
        String[] lines=normalizeReceiptSpacingV671(text).split("\\R");
        String dateValue=validDate(text);
        r.put("seller",seller(lines));r.put("date",dateValue);r.put("total",total(lines));
        Matcher clock=CLOCK.matcher(text);String time=clock.find()?clock.group().replaceAll("\\s+",""):"";
        // Period separators are common on Austrian receipts, but only admit
        // them next to a date or explicit time label, not a product price.
        if(time.isEmpty())for(String line:lines){
            Matcher d=DATE.matcher(line);String tail=null;
            if(d.find())tail=line.substring(d.end());
            else if(line.matches("(?iu)^\\s*(?:uhrzeit|time|saat|zeit)\\s*[:.]?.*"))tail=line.replaceFirst("(?iu)^\\s*(?:uhrzeit|time|saat|zeit)\\s*[:.]?","");
            if(tail!=null){String raw=first(tail,"(?<![0-9])(?:[01]?[0-9]|2[0-3])\\s*\\.\\s*[0-5][0-9](?![0-9,.])",0);if(!raw.isEmpty()){time=raw.replaceAll("\\s+","").replace('.',':');break;}}
        }
        r.put("time",time);
        r.put("currency",first(text,"(?iu)(?:\\b(?:EUR|USD|CHF|GBP|TRY)\\b|€|₺|£)",0));
        r.put("tax",first(text,"(?iu)(?:mwst|ust|vat|kdv|steuer|vergi)[^\\d\\n]{0,20}(?:[0-9]+[.,][0-9]+%?[^\\d\\n]{1,12})?([0-9]+[.,][0-9]{2})(?![0-9%])",1));
        r.put("number",first(text,"(?iu)(?:rechnungsnummer|rechnungsnr\\.?|invoice\\s*(?:no\\.?|number)|fatura\\s*(?:no\\.?|numarası))\\s*[:#]?\\s*([A-Z0-9][A-Z0-9/-]{1,40})",1));
        boolean card=Pattern.compile("(?imu)^\\s*(?:kart(?:la)?|kredi\\s+kartı|bankomat|kartenzahlung|ec-karte|visa|mastercard|card(?:\\s+payment)?)(?:\\b|:)").matcher(text).find();
        boolean cash=Pattern.compile("(?imu)^\\s*(?:nakit|barzahlung|bar|cash)(?:\\b|:)").matcher(text).find();
        r.put("payment",card==cash?"":card?"card":"cash");
        // Net and gross are suggestions only, never inferred from unknown rates.
        r.put("net",first(text,"(?imu)^\\s*(?:netto|net(?: amount)?|matrah|net tutar)\\b[^\\d\\n]{0,20}("+AMOUNT+")",1));
        r.put("gross",r.get("total"));
        r.put("rawText",text);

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
