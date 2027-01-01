import java.util.ArrayList;
import java.util.List;

/** Conservative, automatic two-column OCR rescue plan. Geometry is derived
 * from a small page raster, not from language-specific words or templates.
 * An ambiguous page stays one complete sparse-text region. Splits always
 * cover the entire original page, without overlap or dropped margins. */
public final class OcrColumnPlanV704 {
    private OcrColumnPlanV704() {}
    private static int lum(int p){return (77*((p>>>16)&255)+150*((p>>>8)&255)+29*(p&255))>>8;}
    public static int[][] whole(int w,int h){return new int[][]{{0,0,w,h,11}};}
    public static int[][] plan(int[] sample,int w,int h,int pageW,int pageH){
        if(w<80||h<80||w>720||h>720||sample.length!=(long)w*h||pageW<w||pageH<h)return whole(pageW,pageH);
        int[] hist=new int[256];int opaque=0;
        for(int p:sample){if((p>>>24)<250)continue;hist[lum(p)]++;opaque++;}
        if(opaque<sample.length*.95)return whole(pageW,pageH);
        int paper=0,sum=0;while(paper<255&&(sum+=hist[paper])<opaque*.82)paper++;
        if(paper<160)return whole(pageW,pageH);
        int threshold=Math.min(180,paper-42);
        boolean[] ink=new boolean[sample.length];int[] col=new int[w];
        int left=w,right=0,top=h,bottom=0,n=0;
        for(int y=0;y<h;y++)for(int x=0;x<w;x++){
            int k=y*w+x;
            if((sample[k]>>>24)<250||lum(sample[k])>=threshold)continue;
            ink[k]=true;col[x]++;n++;left=Math.min(left,x);right=Math.max(right,x+1);top=Math.min(top,y);bottom=Math.max(bottom,y+1);
        }
        if(n<sample.length*.003||n>sample.length*.30||right-left<w*.44||bottom-top<h*.17)return whole(pageW,pageH);
        // Require a genuine empty or near-empty vertical gutter. A title,
        // table line or photograph crossing it invalidates a column split.
        List<int[]> gaps=new ArrayList<>();int start=-1;
        int span=right-left;int noise=Math.max(0,(bottom-top)/400);
        for(int x=left;x<=right;x++){
            if(x<right&&col[x]<=noise){if(start<0)start=x;}
            else if(start>=0){
                double center=((start+x)*.5-left)/span;
                if(center>=.30&&center<=.70&&x-start>=Math.max(9,span*.045))gaps.add(new int[]{start,x});
                start=-1;
            }
        }
        if(gaps.isEmpty()||hasFaintRules(sample,w,h,paper))return whole(pageW,pageH);
        gaps.sort((a,b)->Integer.compare(b[1]-b[0],a[1]-a[0]));
        for(int[] gap:gaps){
            int split=(gap[0]+gap[1])/2;
            Bands a=bands(ink,w,h,left,gap[0]),b=bands(ink,w,h,gap[1],right);
            if(!a.ok||!b.ok)continue;
            double shared=Math.max(0,Math.min(a.bottom,b.bottom)-Math.max(a.top,b.top));
            if(shared<Math.min(a.bottom-a.top,b.bottom-b.top)*.60)continue;
            if(Math.min(a.ink,b.ink)<Math.max(a.ink,b.ink)*.23)continue;
            int x=(int)Math.round(split*(double)pageW/w);
            if(x<1||x>=pageW)return whole(pageW,pageH);
            return new int[][]{{0,0,x,pageH,6},{x,0,pageW-x,pageH,6}};
        }
        return whole(pageW,pageH);
    }
    /** Repeated thin horizontal rules are form/table evidence, even when
     * their faint anti-aliased pixels are lighter than the ink threshold.
     * Compare above and below to reject broad gray header fills. */
    private static boolean hasFaintRules(int[] p,int w,int h,int paper){
        int minimum=Math.max(24,(int)(w*.17)),bands=0,last=-20;
        for(int y=3;y<h-3;y++){
            int run=0,best=0;
            for(int x=0;x<w;x++){
                int v=lum(p[y*w+x]);
                int above=lum(p[(y-3)*w+x]),below=lum(p[(y+3)*w+x]);
                if(v<=paper-16&&Math.min(above,below)-v>=10){run++;best=Math.max(best,run);}else run=0;
            }
            if(best>=minimum){if(y-last>3)bands++;last=y;if(bands>=3)return true;}
        }
        return false;
    }
    private static final class Bands{boolean ok;int top,bottom,ink;}
    private static Bands bands(boolean[] ink,int w,int h,int left,int right){
        Bands result=new Bands();result.top=h;int span=right-left;
        if(span<w*.18)return result;
        int runs=0,start=-1,small=0,maxBand=0,heavyRows=0;
        for(int y=0;y<=h;y++){
            int n=0;if(y<h)for(int x=left;x<right;x++)if(ink[y*w+x])n++;
            result.ink+=n;
            if(n>span*.80)heavyRows++;
            if(n>=Math.max(2,span*.012)){if(start<0)start=y;result.top=Math.min(result.top,y);result.bottom=y+1;}
            else if(start>=0){int height=y-start;if(height>=2){runs++;maxBand=Math.max(maxBand,height);if(height<=Math.max(5,h*.055))small++;}start=-1;}
        }
        result.ok=runs>=4&&small>=runs*.8&&maxBand<=Math.max(7,h*.08)&&heavyRows<Math.max(2,(result.bottom-result.top)*.08);
        return result;
    }
}
