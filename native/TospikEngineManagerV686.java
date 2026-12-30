import java.util.*;

/** First shared document routing policy. No Android objects or document logging. */
public final class TospikEngineManagerV686 {
    private TospikEngineManagerV686() {}
    public static List<OfficeDocuments.PositionedText> chooseWords(List<OcrFusionV679.Word> primary,List<OcrFusionV679.Word> alternate){
        // A whole-page confidence comparison alone is not safe: it can omit fields.
        // Keep the conservative spatial fusion as the default.
        return OcrFusionV679.merge(primary,alternate);
    }
    static double ruleLength(TableGridV674.Grid grid){
        if(grid==null)return 0;
        double total=0;
        for(var c:grid.cells){
            double w=(grid.x[c.col+c.cols]-grid.x[c.col])*grid.sx;
            double h=(grid.y[c.row+c.rows]-grid.y[c.row])*grid.sy;
            if((c.borders&1)!=0)total+=h;
            if((c.borders&2)!=0)total+=h;
            if((c.borders&4)!=0)total+=w;
            if((c.borders&8)!=0)total+=w;
        }
        return total;
    }
    public static TableGridV674.Grid chooseGrid(TableGridV674.Grid first,TableGridV674.Grid second,List<OfficeDocuments.PositionedText> words){
        boolean a=DocumentEngineV685.preserves(first,words),b=DocumentEngineV685.preserves(second,words);
        if(!a)return b?second:null;
        if(!b)return first;
        if(second.cols()>=first.cols()*.80)return first;
        // Do not discard most measured form rules just to reduce column count.
        if(ruleLength(second)<ruleLength(first)*.70)return first;
        return second;
    }
    // Open forms are not closed ruled tables. Prefer fewer columns only after
    // validating content; retain the classic grid when the candidate loses text.
    public static TableGridV674.Grid chooseOpenForm(TableGridV674.Grid classic,TableGridV674.Grid textFirst,List<OfficeDocuments.PositionedText> words){
        boolean a=DocumentEngineV685.preserves(classic,words), b=DocumentEngineV685.preserves(textFirst,words);
        if(!a)return b?textFirst:null;
        if(!b)return classic;
        return textFirst.cols()<classic.cols() && ruleLength(textFirst)>=ruleLength(classic)*.70 ? textFirst:classic;
    }
    private static final java.util.concurrent.Semaphore secondarySlot=new java.util.concurrent.Semaphore(1);
    public static boolean acquireSecondary(){return secondarySlot.tryAcquire();}
    public static void releaseSecondary(){secondarySlot.release();}
    public static boolean needsAlternative(TableGridV674.Grid grid){return grid==null||grid.cols()>12;}
}
