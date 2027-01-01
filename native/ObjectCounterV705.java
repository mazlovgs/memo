import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;
import java.util.PriorityQueue;

/** Bounded offline exemplar matcher for regularly shaped, similarly oriented objects.
 * It is NOT a general semantic detector. A human must review the suggested count.
 * Rectangles use pixel coordinates, right/bottom exclusive. */
public final class ObjectCounterV705 {
    private ObjectCounterV705() {}
    public static final int MAX_SIDE=720, MAX_MARKS=500;
    private static final int SAMPLES=12, N=SAMPLES*SAMPLES, MAX_CANDIDATES=3200;
    private static final long MAX_NS=5_000_000_000L;
    public static final class Match {
        public final int x,y,w,h; public final double score;
        Match(int x,int y,int w,int h,double score){this.x=x;this.y=y;this.w=w;this.h=h;this.score=score;}
        public double cx(){return x+w*.5;} public double cy(){return y+h*.5;}
    }
    public static final class Result {
        public final List<Match> matches; public final boolean lowTexture,limited;
        Result(List<Match> matches,boolean lowTexture,boolean limited){this.matches=matches;this.lowTexture=lowTexture;this.limited=limited;}
    }
    private static int[] offsets(int w,int h,int stride){
        int[] a=new int[N];int k=0;
        for(int y=0;y<SAMPLES;y++)for(int x=0;x<SAMPLES;x++)
            a[k++]=Math.min(h-1,(int)((y+.5)*h/SAMPLES))*stride+Math.min(w-1,(int)((x+.5)*w/SAMPLES));
        return a;
    }
    private static final class Template {
        final double[] centered=new double[N];final double norm,mean,sigma; final boolean shape; final int count;
        static boolean use(int i,boolean shape){int x=i%SAMPLES,y=i/SAMPLES;return !shape||x<3||x>=SAMPLES-3||y<3||y>=SAMPLES-3;}
        Template(byte[] gray,int base,int[] offsets,boolean shape){
            this.shape=shape;int n=0;double sum=0;for(int i=0;i<N;i++)if(use(i,shape)){sum+=gray[base+offsets[i]]&255;n++;}count=n;mean=sum/n;
            double sq=0;for(int i=0;i<N;i++)if(use(i,shape)){double d=(gray[base+offsets[i]]&255)-mean;centered[i]=d;sq+=d*d;}
            norm=Math.sqrt(sq);sigma=norm/Math.sqrt(n);
        }
        double score(byte[] gray,int base,int[] offsets){
            double dot=0,sum=0,sq=0;
            for(int i=0;i<N;i++)if(use(i,shape)){int v=gray[base+offsets[i]]&255;dot+=v*centered[i];sum+=v;sq+=v*v;}
            double variance=sq-sum*sum/count;
            if(variance< count*20 || Math.abs(sum/count-mean)>64)return -1;
            double candidateNorm=Math.sqrt(variance),ratio=candidateNorm/norm;
            if(ratio<.40||ratio>2.5)return -1;
            return Math.max(-1,Math.min(1,dot/(norm*candidateNorm)));
        }
    }
    private static boolean overlaps(Match a,Match b){
        // Adjacent objects with a small gap survive; duplicate scales and shifted peaks do not.
        double dx=Math.abs(a.cx()-b.cx()),dy=Math.abs(a.cy()-b.cy());
        return dx<.60*Math.min(a.w,b.w)&&dy<.60*Math.min(a.h,b.h);
    }
    private static boolean duplicates(Match m,List<Match> matches){for(Match a:matches)if(overlaps(a,m))return true;return false;}
    public static Result count(int[] argb,int width,int height,int x,int y,int w,int h,double threshold){
        return count(argb,width,height,x,y,w,h,threshold,false);
    }
    public static Result count(int[] argb,int width,int height,int x,int y,int w,int h,double threshold,boolean shape){
        if(width<1||height<1||width>MAX_SIDE||height>MAX_SIDE||argb.length!=width*height)throw new IllegalArgumentException("Image bounds");
        if(w<12||h<12||x<0||y<0||x+w>width||y+h>height)throw new IllegalArgumentException("Select one complete object (min 12 pixels)");
        if(!Double.isFinite(threshold))throw new IllegalArgumentException("Threshold");
        threshold=Math.max(.82,Math.min(.97,threshold));
        byte[] gray=new byte[argb.length];
        for(int i=0;i<argb.length;i++){int p=argb[i];gray[i]=(byte)((77*((p>>>16)&255)+150*((p>>>8)&255)+29*(p&255))>>8);}
        Template t=new Template(gray,y*width+x,offsets(w,h,width),shape);
        if(t.sigma<8)return new Result(new ArrayList<>(),true,false);
        long start=System.nanoTime();boolean limited=false;
        PriorityQueue<Match> queue=new PriorityQueue<>(Comparator.comparingDouble(a->a.score));
        // Coarse phase; bounded candidates and bounded runtime. Small regions use denser search.
        double gate=Math.max(.60,threshold-.18);
        search: for(double scale:new double[]{1,.90,1.10}){
            int sw=Math.max(12,(int)Math.round(w*scale)),sh=Math.max(12,(int)Math.round(h*scale));
            if(sw>width||sh>height)continue;
            int step=Math.max(2,Math.min(6,Math.min(sw,sh)/10));int[] off=offsets(sw,sh,width);
            for(int yy=0;yy<=height-sh;yy+=step){
                if(Thread.currentThread().isInterrupted()||System.nanoTime()-start>MAX_NS){limited=true;break search;}
                for(int xx=0;xx<=width-sw;xx+=step){
                    double s=t.score(gray,yy*width+xx,off);
                    if(s<gate)continue;
                    if(queue.size()<MAX_CANDIDATES)queue.add(new Match(xx,yy,sw,sh,s));
                    else {limited=true;if(s>queue.peek().score){queue.poll();queue.add(new Match(xx,yy,sw,sh,s));}}
                }
            }
        }
        List<Match> candidates=new ArrayList<>(queue);candidates.sort(Comparator.comparingDouble((Match a)->a.score).reversed());
        List<Match> out=new ArrayList<>();out.add(new Match(x,y,w,h,1));
        for(Match seed:candidates){
            if(out.size()>=MAX_MARKS||Thread.currentThread().isInterrupted()||System.nanoTime()-start>MAX_NS){limited=true;break;}
            if(duplicates(seed,out))continue;
            int step=Math.max(2,Math.min(6,Math.min(seed.w,seed.h)/10));int[] off=offsets(seed.w,seed.h,width);
            Match best=seed;
            for(int yy=Math.max(0,seed.y-step+1);yy<=Math.min(height-seed.h,seed.y+step-1);yy++)
                for(int xx=Math.max(0,seed.x-step+1);xx<=Math.min(width-seed.w,seed.x+step-1);xx++){
                    if(Thread.currentThread().isInterrupted()||System.nanoTime()-start>MAX_NS)return new Result(out,false,true);
                    double s=t.score(gray,yy*width+xx,off);if(s>best.score)best=new Match(xx,yy,seed.w,seed.h,s);
                }
            if(best.score>=threshold&&!duplicates(best,out))out.add(best);
        }
        // Deterministic order for numbering. The scan output remains suggestions, not certified counts.
        int band=Math.max(1,h/2);
        out.sort(Comparator.comparingInt((Match a)->(int)(a.cy()/band)).thenComparingDouble(Match::cx).thenComparingDouble(Match::cy));
        return new Result(out,false,limited);
    }
}
