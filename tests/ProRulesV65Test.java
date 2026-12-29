import java.util.*;
public class ProRulesV65Test {
    static void check(boolean b,String m){if(!b)throw new AssertionError(m);}
    public static void main(String[] args){
        check(Arrays.equals(ProRulesV65.maskPixels(.101,.201,.301,.401,100,100),new int[]{10,20,41,61}),"outward rounding");
        check(Arrays.equals(ProRulesV65.maskPixels(0,0,1,1,2200,1400),new int[]{0,0,2200,1400}),"entire page");
        try{ProRulesV65.maskPixels(.9,0,.2,.4,100,100);throw new AssertionError("invalid accepted");}catch(IllegalArgumentException expected){}
        try{ProRulesV65.maskPixels(Double.NaN,0,.2,.4,100,100);throw new AssertionError("NaN accepted");}catch(IllegalArgumentException expected){}
        Map<String,String> r=ProRulesV65.receipt("Bäckerei\n28.12.2026\nGesamt EUR 12,45");
        check(r.get("seller").equals("Bäckerei"),"seller");check(r.get("date").equals("28.12.2026"),"date");check(r.get("total").equals("12,45"),"total");
        check(ProRulesV65.receipt("no amount").get("total").isEmpty(),"missing total");
        check(ProRulesV65.csv("=1+1").equals("\"'=1+1\""),"formula escaped");
        check(ProRulesV65.csv("a\"b").equals("\"a\"\"b\""),"CSV quote");
        Map<String,String> more=ProRulesV65.receipt("Shop\n12:35\nRechnungsnummer: AB-123\nGesamt EUR 12,45\nMwSt 2,10");
        check(more.get("time").equals("12:35"),"time");check(more.get("currency").equals("EUR"),"currency");check(more.get("number").equals("AB-123"),"invoice number");check(more.get("tax").equals("2,10"),"tax");
        Map<String,String> a=ProRulesV65.receipt("Kassenbon\nMarkt GmbH\nZwischensumme 9,00\nGesamtbetrag\nEUR 12,45\nRückgeld 1,00\nKartenzahlung 12,45");
        check(a.get("seller").equals("Markt GmbH"),"header skipped");
        check(a.get("total").equals("12,45"),"next line total");
        check(a.get("payment").equals("card"),"card payment");
        check(ProRulesV65.receipt("Ara toplam 4,25\nSubtotal 9.00\nToplam KDV 1,00").get("total").isEmpty(),"not a final total");
        check(ProRulesV65.receipt("Grand total 22.00\nTotal 5.00").get("total").equals("22.00"),"priority");
        check(ProRulesV65.receipt("Cash 10.00\nCard 2.00").get("payment").isEmpty(),"mixed payment unverified");
        List<Map<String,Object>> fragments=List.of(
            Map.of("x",.70,"y",.57,"height",.028,"text","3,86 EUR"),
            Map.of("x",.10,"y",.35,"height",.026,"text","Weizenmehl Glatt 1,29"),
            Map.of("x",.12,"y",.09,"height",.022,"text","Muster Markt GmbH"),
            Map.of("x",.10,"y",.57,"height",.028,"text","Gesamt"),
            Map.of("x",.10,"y",.21,"height",.027,"text","28. 12. 2026"),
            Map.of("x",.60,"y",.211,"height",.026,"text","17.40"),
            Map.of("x",.10,"y",.66,"height",.025,"text","MwSt 0,28"),
            Map.of("x",.10,"y",.71,"height",.025,"text","Netto 3,58"),
            Map.of("x",.10,"y",.76,"height",.025,"text","Bankomat 3,86"));
        String reconstructed=ProRulesV65.receiptRows(fragments);
        Map<String,String> detail=ProRulesV65.receipt(reconstructed);
        check(reconstructed.contains("Gesamt 3,86 EUR"),"spatial columns merged");
        check(detail.get("seller").equals("Muster Markt GmbH"),"merchant not product");
        check(detail.get("date").equals("28.12.2026"),"spaced date");
        check(detail.get("time").equals("17:40"),"Austrian dotted time");
        check(detail.get("total").equals("3,86"),"total from separate OCR columns");
        check(detail.get("tax").equals("0,28"),"tax");
        check(detail.get("net").equals("3,58"),"explicit net");
        check(detail.get("payment").equals("card"),"Austrian card label");
        check(ProRulesV65.receipt("Weizenmehl Glatt 1,29").get("seller").isEmpty(),"product is not merchant");
        System.out.println("ProRulesV65 PASS");
    }
}
