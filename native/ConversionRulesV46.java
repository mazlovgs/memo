import java.util.*;

/** Deterministic sizing and position-based table extraction. */
public final class ConversionRulesV46 {
    private ConversionRulesV46(){}
    public static int[] size(int w,int h,int tw,int th,boolean keep,boolean upscale){
        if(w<1||h<1||tw<1||th<1||tw>4096||th>4096)throw new IllegalArgumentException("Boyut 1–4096 piksel olmalı.");
        if(!keep)return new int[]{upscale?tw:Math.min(tw,w),upscale?th:Math.min(th,h)};
        double scale=Math.min((double)tw/w,(double)th/h);
        if(!upscale)scale=Math.min(1,scale);
        return new int[]{Math.max(1,(int)Math.round(w*scale)),Math.max(1,(int)Math.round(h*scale))};
    }
    public static List<Integer> pages(int count,String range){
        if(count<1)throw new IllegalArgumentException("Sayfa yok.");
        if(range==null||range.trim().isEmpty()){
            List<Integer> result=new ArrayList<>();for(int i=0;i<count;i++)result.add(i);return result;
        }
        return PdfPagePlan.plan(count,"ranges",range,1,true,Collections.emptyList()).get(0);
    }
    public static final class Fragment {
        public final String text; public final double x,y,w,h;
        public Fragment(String t,double x,double y,double w,double h){text=t;this.x=x;this.y=y;this.w=w;this.h=h;}
    }
    private static boolean aligned(Fragment a,Fragment b){
        double tol=Math.max(4,Math.min(a.h,b.h)*.75);
        return Math.abs(a.x-b.x)<=tol||Math.abs(a.x+a.w-b.x-b.w)<=tol;
    }
    public static List<List<String>> table(List<Fragment> input){
        List<Fragment> sorted=new ArrayList<>();
        for(Fragment f:input)if(f.text!=null&&!f.text.trim().isEmpty()&&Double.isFinite(f.x)&&Double.isFinite(f.y)&&Double.isFinite(f.w)&&Double.isFinite(f.h))sorted.add(f);
        sorted.sort(Comparator.comparingDouble(f->f.y));
        List<List<Fragment>> lines=new ArrayList<>();
        for(Fragment f:sorted){
            if(lines.isEmpty()||Math.abs(lines.get(lines.size()-1).get(0).y-f.y)>Math.max(2,f.h*.5))lines.add(new ArrayList<>());
            lines.get(lines.size()-1).add(f);
        }
        List<List<Fragment>> cells=new ArrayList<>();
        for(List<Fragment> line:lines){
            line.sort(Comparator.comparingDouble(f->f.x));List<Fragment> row=new ArrayList<>();
            for(Fragment f:line){
                if(row.isEmpty()){row.add(f);continue;}
                Fragment p=row.get(row.size()-1);double gap=f.x-(p.x+p.w);
                if(gap>Math.max(4,Math.max(f.h,p.h)*1.45)){row.add(f);continue;}
                row.set(row.size()-1,new Fragment(p.text+(gap>Math.max(1,f.h*.22)?" ":"")+f.text,p.x,p.y,Math.max(p.w,f.x+f.w-p.x),Math.max(p.h,f.h)));
            }
            cells.add(row);
        }
        // Seed with the fullest row, then recognize aligned left OR right edges
        // (right-aligned prices often have different left positions).
        List<Fragment> anchors=new ArrayList<>();
        cells.stream().max(Comparator.comparingInt(List::size)).ifPresent(anchors::addAll);
        for(List<Fragment> row:cells)for(Fragment f:row){
            if(anchors.stream().noneMatch(a->aligned(a,f)))anchors.add(f);
        }
        anchors.sort(Comparator.comparingDouble(a->a.x));
        List<List<String>> result=new ArrayList<>();
        for(List<Fragment> row:cells){
            List<String> values=new ArrayList<>();
            Set<Integer> used=new HashSet<>();
            for(Fragment f:row){
                int best=-1;double distance=Double.MAX_VALUE;
                for(int i=0;i<anchors.size();i++){
                    if(used.contains(i))continue;
                    Fragment a=anchors.get(i);
                    double d=Math.min(Math.abs(a.x-f.x),Math.abs(a.x+a.w-f.x-f.w));
                    if(d<distance){distance=d;best=i;}
                }
                if(best<0)continue;
                used.add(best);
                while(values.size()<=best)values.add("");
                values.set(best,(values.get(best)+" "+f.text).trim());
            }
            result.add(values);
        }
        return result;
    }
}
