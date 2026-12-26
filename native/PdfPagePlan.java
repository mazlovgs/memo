import java.util.*;
import java.util.regex.*;

/** Strict, zero-based PDF page planning, independent of Android/PDFBox. */
public final class PdfPagePlan {
    private PdfPagePlan() {}
    private static final Pattern RANGE = Pattern.compile("^([0-9]+)(?:\\s*[-–]\\s*([0-9]+))?$");

    public static List<List<Integer>> plan(int count, String mode, String range, int chunk,
            boolean combine, List<Integer> selected) {
        if(count<=0)throw new IllegalArgumentException("PDF içinde sayfa yok.");
        if("all".equals(mode))return fixed(count,1);
        if("fixed".equals(mode))return fixed(count,chunk);
        if("ranges".equals(mode)){
            List<List<Integer>> groups=parse(count,range);
            if(!combine)return groups;
            List<Integer> merged=new ArrayList<>();
            for(List<Integer> group:groups)merged.addAll(group);
            return Collections.singletonList(merged);
        }
        if("extract".equals(mode)||"remove".equals(mode)){
            if(selected==null||selected.isEmpty())throw new IllegalArgumentException("En az bir sayfa seçin.");
            Set<Integer> unique=new HashSet<>();
            for(Integer page:selected){
                if(page==null||page<0||page>=count||!unique.add(page))
                    throw new IllegalArgumentException("Geçersiz veya yinelenen sayfa seçimi.");
            }
            List<Integer> pages=new ArrayList<>();
            for(int i=0;i<count;i++)if("remove".equals(mode)?!unique.contains(i):unique.contains(i))pages.add(i);
            if(pages.isEmpty())throw new IllegalArgumentException("Belgenin tüm sayfaları silinemez.");
            if("remove".equals(mode)||combine)return Collections.singletonList(pages);
            List<List<Integer>> result=new ArrayList<>();
            for(int page:pages)result.add(Collections.singletonList(page));
            return result;
        }
        throw new IllegalArgumentException("Ayırma yöntemi geçersiz.");
    }

    private static List<List<Integer>> parse(int count,String expression){
        if(expression==null||expression.trim().isEmpty())throw new IllegalArgumentException("Sayfa aralığı girin.");
        List<List<Integer>> result=new ArrayList<>();
        Set<Integer> used=new HashSet<>();
        for(String raw:expression.split(",",-1)){
            Matcher m=RANGE.matcher(raw.trim());
            if(!m.matches())throw new IllegalArgumentException("Aralık biçimi: 1-3,5,7-9.");
            int start,end;
            try{start=Integer.parseInt(m.group(1));end=m.group(2)==null?start:Integer.parseInt(m.group(2));}
            catch(NumberFormatException e){throw new IllegalArgumentException("Geçersiz sayfa numarası.");}
            if(start<1||start>end||end>count)
                throw new IllegalArgumentException("Sayfa aralığı 1-"+count+" içinde ve artan sırada olmalı.");
            List<Integer> pages=new ArrayList<>();
            for(int p=start-1;p<end;p++){
                if(!used.add(p))throw new IllegalArgumentException("Aralıklar çakışıyor: sayfa "+(p+1));
                pages.add(p);
            }
            result.add(pages);
        }
        return result;
    }

    private static List<List<Integer>> fixed(int count,int chunk){
        if(chunk<=0||chunk>count)throw new IllegalArgumentException("Parça başına 1-"+count+" sayfa girin.");
        List<List<Integer>> result=new ArrayList<>();
        for(int start=0;start<count;){
            int end=(int)Math.min((long)count,(long)start+chunk);
            List<Integer> pages=new ArrayList<>();
            for(int i=start;i<end;i++)pages.add(i);
            result.add(pages);start=end;
        }
        return result;
    }

    @FunctionalInterface public interface SizeProbe { long bytes(int start,int endExclusive) throws Exception; }
    /** Returns an actually measured fitting end (not an estimate). No pages are skipped. */
    public static int fittingEnd(int start,int count,long cap,SizeProbe probe)throws Exception {
        if(start<0||start>=count||cap<=0)throw new IllegalArgumentException("Geçersiz dosya boyutu.");
        int good=start+1;
        if(!fits(probe.bytes(start,good),cap))
            throw new IllegalArgumentException("Sayfa "+(start+1)+" tek başına hedef boyutu aşıyor. Hedefi büyütün veya önce sıkıştırın.");
        if(good==count)return good;
        int bad=count;
        long step=2;
        while(good<count){
            int candidate=(int)Math.min((long)count,start+step);
            if(fits(probe.bytes(start,candidate),cap)){
                good=candidate;if(good==count)return good;
                step=Math.min((long)count,step*2);
            }else{bad=candidate;break;}
        }
        while((long)bad-good>1){
            int middle=good+(bad-good)/2;
            if(fits(probe.bytes(start,middle),cap))good=middle;else bad=middle;
        }
        return good;
    }
    private static boolean fits(long bytes,long cap){return bytes>0&&bytes<=cap;}
}
