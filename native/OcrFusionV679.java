import java.util.*;

/** Merge independently recognized words conservatively in page space. */
public final class OcrFusionV679 {
    private OcrFusionV679(){}
    public static final class Word {
        public final OfficeDocuments.PositionedText region;
        public final double confidence;
        public Word(OfficeDocuments.PositionedText region,double confidence){this.region=region;this.confidence=confidence;}
    }
    private static double overlap(OfficeDocuments.PositionedText a,OfficeDocuments.PositionedText b){
        double w=Math.max(0,Math.min(a.x+a.w,b.x+b.w)-Math.max(a.x,b.x));
        double h=Math.max(0,Math.min(a.y+a.h,b.y+b.h)-Math.max(a.y,b.y));
        return w*h/Math.max(1,Math.min(a.w*a.h,b.w*b.h));
    }
    public static List<OfficeDocuments.PositionedText> merge(List<Word> primary,List<Word> secondary){
        List<Word> output=new ArrayList<>(primary);
        if(primary.isEmpty()){
            for(Word w:secondary)if(w.confidence>=45)output.add(w);
        }else if(primary.size()<=5000&&secondary.size()<=5000){
            for(Word candidate:secondary){
                if(candidate.confidence<86||candidate.region.text.trim().isEmpty())continue;
                int index=-1,count=0;
                for(int i=0;i<output.size();i++)if(overlap(output.get(i).region,candidate.region)>.18){index=i;count++;}
                if(count==0){
                    if(candidate.confidence>=94&&candidate.region.text.codePoints().anyMatch(Character::isLetterOrDigit))output.add(candidate);
                }else if(count==1&&index<primary.size()){
                    Word prior=output.get(index);
                    double ratio=candidate.region.w/prior.region.w;
                    if(prior.confidence>0&&prior.confidence<68&&candidate.confidence>prior.confidence+20&&
                        ratio>.65&&ratio<1.5&&overlap(prior.region,candidate.region)>.8)output.set(index,candidate);
                }
            }
        }
        List<OfficeDocuments.PositionedText> result=new ArrayList<>();
        for(Word word:output)result.add(word.region);
        return result;
    }
    /** A second page segmentation is selected only if it has comparable
     * lexical coverage and materially better confidence. No text is fabricated. */
    public static boolean preferAlternateV685(List<Word> first,List<Word> second){
        if(second.isEmpty())return false;
        if(first.isEmpty())return second.stream().mapToDouble(w->w.confidence).average().orElse(0)>=45;
        int a=first.stream().mapToInt(w->(int)w.region.text.codePoints().filter(Character::isLetterOrDigit).count()).sum();
        int b=second.stream().mapToInt(w->(int)w.region.text.codePoints().filter(Character::isLetterOrDigit).count()).sum();
        double ca=first.stream().mapToDouble(w->w.confidence).average().orElse(0),cb=second.stream().mapToDouble(w->w.confidence).average().orElse(0);
        return b>=a*.93&&cb>=ca+5;
    }
    /** Use a verified empty-primary column plan for reading order, retaining
     * absolute page coordinates. Any crossing word or missing column falls
     * back to the existing layout. */
    public static OfficeDocuments.LayoutPage columnLayoutV704(int width,int height,List<OfficeDocuments.PositionedText> words,int split){
        if(split<=0||split>=width)return layout(width,height,words);
        List<OfficeDocuments.PositionedText> left=new ArrayList<>(),right=new ArrayList<>();
        for(var t:words){if(t.x+t.w<=split)left.add(t);else if(t.x>=split)right.add(t);else return layout(width,height,words);}
        if(left.isEmpty()||right.isEmpty())return layout(width,height,words);
        List<OfficeDocuments.PositionedText> rows=new ArrayList<>(layout(width,height,left).text);
        rows.addAll(layout(width,height,right).text);
        return new OfficeDocuments.LayoutPage(width,height,rows);
    }
    /** Layout groups words on the same baseline but not across distant columns. */
    public static OfficeDocuments.LayoutPage layout(int width,int height,List<OfficeDocuments.PositionedText> source){
        List<OfficeDocuments.PositionedText> words=new ArrayList<>(source),out=new ArrayList<>();
        words.sort(Comparator.comparingDouble(t->t.y+t.h/2));
        List<List<OfficeDocuments.PositionedText>> lines=new ArrayList<>();
        for(OfficeDocuments.PositionedText t:words){
            if(lines.isEmpty()||Math.abs(lines.get(lines.size()-1).get(0).y+lines.get(lines.size()-1).get(0).h/2-t.y-t.h/2)>Math.max(3,t.h*.5))
                lines.add(new ArrayList<>());
            lines.get(lines.size()-1).add(t);
        }
        for(List<OfficeDocuments.PositionedText> row:lines){
            row.sort(Comparator.comparingDouble(t->t.x));
            OfficeDocuments.PositionedText a=null;
            for(OfficeDocuments.PositionedText t:row){
                if(a!=null&&t.x-a.x-a.w<=Math.max(5,Math.min(a.h,t.h)*.9)){
                    double x=Math.min(a.x,t.x),y=Math.min(a.y,t.y),r=Math.max(a.x+a.w,t.x+t.w),b=Math.max(a.y+a.h,t.y+t.h);
                    a=new OfficeDocuments.PositionedText(a.text+" "+t.text,x,y,r-x,b-y,a.size,a.family,a.bold,a.italic);
                }else{if(a!=null)out.add(a);a=t;}
            }
            if(a!=null)out.add(a);
        }
        return new OfficeDocuments.LayoutPage(width,height,out);
    }
}
