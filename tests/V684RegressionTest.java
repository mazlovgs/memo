import java.util.*;
public class V684RegressionTest {
    static void require(boolean ok,String m){if(!ok)throw new AssertionError(m);}
    static OfficeDocuments.PositionedText word(String s,int x,int y,int w){return new OfficeDocuments.PositionedText(s,x,y,w,12,10,"Arial",false,false);}
    public static void main(String[] args){
        require(OcrQualityV684.score("Registration form personal information",.94)>OcrQualityV684.score("!|I ? ///",.3),"readable orientation ranks higher");
        require(!OcrQualityV684.reliable("one word",.99,2),"short result needs fallback");
        require(OcrQualityV684.reliable("one two three four five six seven eight nine ten",.95,10),"strong result");
        int w=500,h=400;int[] p=new int[w*h];Arrays.fill(p,0xffffffff);
        List<OfficeDocuments.PositionedText> words=new ArrayList<>();
        for(int i=0;i<8;i++){int y=30+i*40;words.add(word("Field "+i,30,y,35+i*6));words.add(word("Value "+i,300,y,65+i*3));
            for(int x=150;x<280;x++)p[(y+13)*w+x]=0xffaaaaaa;
        }
        TableGridV674.Grid old=TableGridV674.detectForm683(p,w,h,500,400,words,true);
        TableGridV674.Grid g=TableGridV674.detectForm684(p,w,h,500,400,words,true,true);
        require(g!=null&&old!=null,"form geometry");
        require(g.cols()<old.cols(),"fewer arbitrary columns");
        require(g.cells.stream().filter(c->!c.text.isEmpty()).count()==16,"all text retained");
        System.out.println("V684 OCR quality and compact form regression PASS");
    }
}
