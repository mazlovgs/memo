import java.util.*;
public class V7197PaddlePolicyTest {
    static void ok(boolean b,String m){if(!b)throw new AssertionError(m);}
    static OcrFusionV679.Word w(String s,int x,int y,int c){return new OcrFusionV679.Word(new OfficeDocuments.PositionedText(s,x,y,60,20,12,"Arial",false,false),c);}
    public static void main(String[] args){
        var baseline=List.of(w("Helo",100,100,30),w("1234",100,160,20),w("World",100,220,95),w("EUR",100,280,0),w("İsim",100,340,50));
        var regions=PaddleOcrPolicyV7197.regions(baseline,600,800);
        ok(regions.size()==2,"bounded only lexical weak words");
        ok(PaddleOcrPolicyV7197.regions(baseline,3000,3000).isEmpty(),"large bitmap blocked");
        var many=new ArrayList<OcrFusionV679.Word>();for(int i=0;i<20;i++)many.add(w("Helo",100,30*i+5,35));
        ok(PaddleOcrPolicyV7197.regions(many,600,800).size()==4,"maximum four regions");
        var overlap=List.of(w("Helo",100,100,30),w("Other",159,100,95),w("World",100,220,95));
        ok(PaddleOcrPolicyV7197.regions(overlap,600,800).isEmpty(),"neighboring text protected");
        List<String> labels=List.of("","a","b");
        var reading=PaddleOcrPolicyV7197.decode(new float[][]{{.01f,.98f,.01f},{.01f,.98f,.01f},{.98f,.01f,.01f},{.01f,.98f,.01f},{.01f,.01f,.98f}},labels);
        ok(reading.text.equals("aab")&&reading.confidence>97,"CTC repeated letters separated by blank");
        ok(PaddleOcrPolicyV7197.decode(new float[][]{{0,1}},labels).text.isEmpty(),"dictionary mismatch");
        ok(PaddleOcrPolicyV7197.decode(new float[][]{{1,1,1}},labels).text.isEmpty(),"invalid probabilities");
        var candidate=w("Hello",100,100,95);
        ok(PaddleOcrPolicyV7197.agrees(new PaddleOcrPolicyV7197.Reading("Hello",98),candidate),"independent exact agreement");
        ok(!PaddleOcrPolicyV7197.agrees(new PaddleOcrPolicyV7197.Reading("Helle",99),candidate),"disagreement rejected");
        ok(!PaddleOcrPolicyV7197.agrees(new PaddleOcrPolicyV7197.Reading("Hello",89),candidate),"weak recognition rejected");
        ok(!PaddleOcrPolicyV7197.agrees(new PaddleOcrPolicyV7197.Reading("9999",99),w("9999",100,160,99)),"numeric candidate protected");
        var merged=OcrRegionsV694.merge(baseline,List.of(candidate,w("9999",100,160,99),w("Wrong",100,220,99)));
        ok(merged.size()==baseline.size()&&merged.get(0).text.equals("Hello")&&merged.get(1).text.equals("1234")&&merged.get(2).text.equals("World"),"stable text and numbers");
        ok(merged.get(0).x==baseline.get(0).region.x&&merged.get(0).w==baseline.get(0).region.w,"unchanged page geometry");
        System.out.println("V7197 regional policy, CTC, corroboration, bounds, protected values and geometry PASS (synthetic policy test; no model inference)");
    }
}
