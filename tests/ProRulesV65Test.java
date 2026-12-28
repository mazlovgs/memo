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
        System.out.println("ProRulesV65 PASS");
    }
}
