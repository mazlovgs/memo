import java.util.*;

/** A bounded second opinion, not a document-specific spelling dictionary. */
public final class PaddleOcrPolicyV7197 {
    private PaddleOcrPolicyV7197(){}
    public static final int MAX_REGIONS=4;
    public static final long MAX_PIXELS=6_000_000L;
    public static boolean lexical(String s){
        if(s==null||s.length()<3||s.length()>40)return false;
        return s.codePoints().allMatch(c->(Character.isLetter(c)&&((c>=0x0041&&c<=0x007A)||(c>=0x00C0&&c<=0x024F)||(c>=0x1E00&&c<=0x1EFF)))||c=='\''||c==0x2019||c=='-')&&s.codePoints().filter(Character::isLetter).count()>=3;
    }
    public static List<OcrRegionsV694.Region> regions(List<OcrFusionV679.Word> primary,int w,int h){
        if(w<=0||h<=0||(long)w*h>MAX_PIXELS||primary.size()<3||primary.size()>1200)return List.of();
        var ordered=new ArrayList<>(primary);ordered.sort(Comparator.comparingDouble(a->a.confidence));
        var out=new ArrayList<OcrRegionsV694.Region>();
        for(var a:ordered){var t=a.region;
            if(!Double.isFinite(a.confidence)||a.confidence<=0||a.confidence>=60||!lexical(t.text)||!Double.isFinite(t.x+t.y+t.w+t.h)||t.h<8||t.w<t.h*.5||t.w>t.h*6)continue;
            if(t.x<0||t.y<0||t.x+t.w>w||t.y+t.h>h)continue;
            int l=Math.max(0,(int)Math.floor(t.x)-2),u=Math.max(0,(int)Math.floor(t.y)-2),r=Math.min(w,(int)Math.ceil(t.x+t.w)+2),b=Math.min(h,(int)Math.ceil(t.y+t.h)+2);
            if(r-l<6||b-u<6||r-l>800||b-u>150)continue;
            boolean conflict=false;
            for(var other:primary){if(other==a)continue;var p=other.region;if(Math.min(r,p.x+p.w)>Math.max(l,p.x)&&Math.min(b,p.y+p.h)>Math.max(u,p.y)){conflict=true;break;}}
            if(!conflict)out.add(new OcrRegionsV694.Region(l,u,r-l,b-u,7));
            if(out.size()>=MAX_REGIONS)break;
        }
        return out;
    }
    public static final class Reading { public final String text; public final double confidence; public Reading(String text,double confidence){this.text=text;this.confidence=confidence;} }
    /** Greedy CTC; class 0 is blank. Reject unexpected logits or dictionary mismatch. */
    public static Reading decode(float[][] steps,List<String> labels){
        if(steps==null||steps.length==0||steps.length>512||labels.size()<2||labels.size()>4096)return new Reading("",0);
        StringBuilder text=new StringBuilder();int previous=-1;double minimum=1;
        for(float[] row:steps){
            if(row.length!=labels.size())return new Reading("",0);
            int best=0;double sum=0;
            for(int j=0;j<row.length;j++){float v=row[j];if(!Float.isFinite(v)||v<0||v>1.00001f)return new Reading("",0);sum+=v;if(v>row[best])best=j;}
            if(Math.abs(sum-1)>.05)return new Reading("",0);
            if(best!=0&&best!=previous){text.append(labels.get(best));minimum=Math.min(minimum,row[best]);}
            previous=best;
        }
        return text.length()==0?new Reading("",0):new Reading(text.toString(),minimum*100);
    }
    /** Cross-model confidence is not calibrated; require literal agreement with a
     * separately recognized Tesseract word before allowing existing geometry-safe merge. */
    public static boolean agrees(Reading paddle,OcrFusionV679.Word tess){
        return paddle!=null&&tess!=null&&paddle.confidence>=90&&tess.confidence>=90&&lexical(paddle.text)&&paddle.text.equals(tess.region.text);
    }
}
