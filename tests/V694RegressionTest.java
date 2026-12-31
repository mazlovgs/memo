import java.util.*;
public class V694RegressionTest {
    static OcrFusionV679.Word word(String s,int x,int y,int c){return new OcrFusionV679.Word(new OfficeDocuments.PositionedText(s,x,y,60,20,12,"Arial",false,false),c);}
    public static void main(String[] args){
        var words=List.of(word("Helo",100,100,30),word("1234",100,160,20),word("World",100,220,95));
        var regions=OcrRegionsV694.select(words,600,800);
        if(regions.size()!=1||regions.get(0).psm!=7||regions.get(0).x>100)throw new AssertionError("regional selection");
        var result=OcrRegionsV694.merge(words,List.of(word("Hello",100,100,95),word("9999",100,160,99),word("Wrong",100,220,99)));
        if(!result.get(0).text.equals("Hello")||!result.get(1).text.equals("1234")||!result.get(2).text.equals("World"))throw new AssertionError("safe merge");
        if(OcrRegionsV694.select(List.of(),600,800).get(0).psm!=11)throw new AssertionError("empty fallback");
        for(String v:List.of("tg://login?token=redacted","WIFI:S:X;P:Y;","https://example.com/?token=x","https://example.com/private"))if(CodeHistoryV694.persistable(v,"QR_CODE"))throw new AssertionError("sensitive persistence");
        if(!CodeHistoryV694.persistable("https://example.com","QR_CODE")||!CodeHistoryV694.persistable("4006381333931","EAN_13"))throw new AssertionError("safe persistence");
        System.out.println("V694 regression PASS");
    }
}
