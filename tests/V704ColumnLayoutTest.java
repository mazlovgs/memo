import java.util.*;
public class V704ColumnLayoutTest{
    static OfficeDocuments.PositionedText t(String value,int x,int y,int w){return new OfficeDocuments.PositionedText(value,x,y,w,12,10,"Arial",false,false);}
    public static void main(String[] args){
        var words=List.of(t("Left one",20,40,90),t("Right one",260,40,100),t("Left two",20,80,95),t("Right two",260,80,100));
        var layout=OcrFusionV679.columnLayoutV704(500,500,words,230);
        if(!layout.text.stream().map(a->a.text).toList().equals(List.of("Left one","Left two","Right one","Right two")))throw new AssertionError("column reading order");
        for(var text:layout.text)if(!words.contains(text))throw new AssertionError("geometry changed");
        var mixed=new ArrayList<>(words);mixed.add(t("Spanning heading",100,10,250));
        var fallback=OcrFusionV679.columnLayoutV704(500,500,mixed,230);
        if(!fallback.text.stream().map(a->a.text).toList().equals(OcrFusionV679.layout(500,500,mixed).text.stream().map(a->a.text).toList()))throw new AssertionError("crossing fallback");
        System.out.println("V704 shared OCR layout order / geometry / ambiguous fallback PASS");
    }
}
