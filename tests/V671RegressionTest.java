import java.util.*;
public class V671RegressionTest {
    private static void check(boolean b,String m){if(!b)throw new AssertionError(m);}
    public static void main(String[] args) {
        String receipt="Lidl Österreich GmbH\nWEIZENMEHL 0,71\nZU ZAHLEN 3, 86\nBar 10,00\nB 20% 0,15 0,77 0,92\nE 0% 0,00 0,25 0,25\nA 5% 0,13 2,56 2,69\n28.12.2026";
        Map<String,Object> fields=SmartRulesV669.receipt(receipt);
        check("3,86".equals(fields.get("total")),"spaced total");
        check("0.28".equals(fields.get("tax")),"tax-first VAT layout");
        check("3.58".equals(fields.get("net")),"tax-first net");
        check("28.12.2026".equals(fields.get("date")),"calendar date");
        check("".equals(SmartRulesV669.receipt("SUMME 0, 28\nRückgeld 6,14").get("date")),"change is not a date");
        Map<String,Object> merged=SmartRulesV669.mergeReceiptsV671(List.of(SmartRulesV669.receipt("Unclear\nZU ZAHLEN 3, 86"),SmartRulesV669.receipt("Lidl Österreich GmbH\n28.12.26")));
        check("3,86".equals(merged.get("total"))&&"Lidl Österreich GmbH".equals(merged.get("seller"))&&"28.12.26".equals(merged.get("date")),"multi pass complementary evidence");
        check("".equals(SmartRulesV669.mergeReceiptsV671(List.of(SmartRulesV669.receipt("Total 3,86"),SmartRulesV669.receipt("Total 4,86"))).get("total")),"conflicting totals unverified");
        int w=100,h=100;int[] px=new int[w*h];Arrays.fill(px,0xffdddddd);
        for(int y=0;y<h;y++){int x=45+y/10;for(int dx=-2;dx<=2;dx++)px[y*w+x+dx]=0xff333333;}
        double[] line=SmartRulesV669.gutterLineV671(px,w,h);
        check(line[1]-line[0]>.05,"gutter direction");
        Arrays.fill(px,0xffbbbbbb);
        for(int y=35;y<65;y++)for(int x=35;x<65;x++)px[y*w+x]=0xffffffff;
        check(SmartRulesV669.glareV671(px,w,h),"bright patch");
        Arrays.fill(px,0xffffffff);
        check(!SmartRulesV669.glareV671(px,w,h),"white document not glare");
        System.out.println("V6.7.1 receipt/gutter/glare regression PASS");
    }
}
