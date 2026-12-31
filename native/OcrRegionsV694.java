import java.util.*;
/** Select bounded low-confidence regions in page coordinates, without document-specific text. */
public final class OcrRegionsV694 {
    public static final class Region {
        public final int x,y,w,h,psm;
        Region(int x,int y,int w,int h,int psm){this.x=x;this.y=y;this.w=w;this.h=h;this.psm=psm;}
    }
    public static List<Region> select(List<OcrFusionV679.Word> words,int width,int height){
        if(width<=0||height<=0||words.size()>5000)return List.of();
        if(words.isEmpty())return List.of(new Region(0,0,width,height,11));
        List<OcrFusionV679.Word> uncertain=new ArrayList<>();
        for(var a:words){var t=a.region;if(a.confidence>=0&&a.confidence<68&&t.w>0&&t.h>0&&Double.isFinite(t.x+t.y+t.w+t.h)&&t.x>=0&&t.y>=0&&t.x+t.w<=width&&t.y+t.h<=height&&!protectedText(t.text))uncertain.add(a);}
        uncertain.sort(Comparator.comparingDouble(a->a.confidence));
        List<Region> out=new ArrayList<>();long total=0,budget=(long)width*height/4;
        for(var a:uncertain){
            var t=a.region;int pad=Math.max(3,(int)Math.ceil(t.h*.25));
            int l=Math.max(0,(int)Math.floor(t.x)-pad),top=Math.max(0,(int)Math.floor(t.y)-pad);
            int r=Math.min(width,(int)Math.ceil(t.x+t.w)+pad),b=Math.min(height,(int)Math.ceil(t.y+t.h)+pad);
            if(r<=l||b<=top)continue;
            boolean duplicate=false;for(var q:out)if(Math.min(r,q.x+q.w)>Math.max(l,q.x)&&Math.min(b,q.y+q.h)>Math.max(top,q.y)){duplicate=true;break;}
            long area=(long)(r-l)*(b-top);
            if(duplicate||total+area>budget)continue;
            out.add(new Region(l,top,r-l,b-top,7));total+=area;
            if(out.size()==8)break;
        }
        return out;
    }
    private static boolean protectedText(String s){return s==null||s.isBlank()||s.codePoints().anyMatch(Character::isDigit)||s.indexOf('@')>=0;}
    /** Only replace a low-confidence word with a clearly overlapping, one-to-one
     * high-confidence candidate. No invented numbers, new words or dictionary guesses. */
    public static List<OfficeDocuments.PositionedText> merge(List<OcrFusionV679.Word> baseline,List<OcrFusionV679.Word> candidates){
        if(baseline.isEmpty())return TospikEngineManagerV686.chooseWords(baseline,candidates);
        List<OfficeDocuments.PositionedText> out=new ArrayList<>();
        for(var a:baseline){
            var t=a.region;var best=t;double confidence=a.confidence;
            if(a.confidence>=0&&a.confidence<68&&!protectedText(t.text)){
                for(var b:candidates){
                    var q=b.region;if(protectedText(q.text)||b.confidence<90||b.confidence<confidence+22||q.text.trim().contains(" "))continue;
                    double iw=Math.max(0,Math.min(t.x+t.w,q.x+q.w)-Math.max(t.x,q.x)),ih=Math.max(0,Math.min(t.y+t.h,q.y+q.h)-Math.max(t.y,q.y));
                    if(iw*ih<.65*Math.max(t.w*t.h,q.w*q.h))continue;
                    int overlaps=0;for(var other:baseline){var u=other.region;
                        if(Math.max(0,Math.min(u.x+u.w,q.x+q.w)-Math.max(u.x,q.x))*Math.max(0,Math.min(u.y+u.h,q.y+q.h)-Math.max(u.y,q.y))>.2*q.w*q.h)overlaps++;
                    }
                    if(overlaps!=1)continue;
                    // retain original geometry and style (prevent layout regression)
                    best=new OfficeDocuments.PositionedText(q.text,t.x,t.y,t.w,t.h,t.size,t.family,t.bold,t.italic);confidence=b.confidence;
                }
            }
            out.add(best);
        }
        return out;
    }
}
