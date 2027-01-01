import java.util.ArrayList;
import java.util.List;

/** Evidence-only OCR font/style approximation. Compares a recognized line
 * against locally rendered generic font templates. No font identity claim,
 * no text correction, no image mutation. Ambiguous attributes are null. */
public final class RasterFontV704 {
    private RasterFontV704(){}
    static final int MW=144,MH=32;
    public static final class Mask {
        final float[] ink; final double aspect,area;
        Mask(float[] ink,double aspect,double area){this.ink=ink;this.aspect=aspect;this.area=area;}
    }
    public static final class Candidate {
        public final String family;public final boolean bold,italic;public final Mask mask;
        public Candidate(String family,boolean bold,boolean italic,Mask mask){this.family=family;this.bold=bold;this.italic=italic;this.mask=mask;}
    }
    public static final class Hint {
        public final String family;public final Boolean bold,italic;public final double score;
        Hint(String family,Boolean bold,Boolean italic,double score){this.family=family;this.bold=bold;this.italic=italic;this.score=score;}
        public boolean useful(){return family!=null||bold!=null||italic!=null;}
    }
    private static int lum(int p){return (77*((p>>>16)&255)+150*((p>>>8)&255)+29*(p&255))>>8;}
    private static int percentile(int[] h,int n,double q){int count=0,target=(int)Math.ceil(n*q);for(int i=0;i<256;i++)if((count+=h[i])>=target)return i;return 255;}
    public static Mask mask(int[] pixels,int w,int h){
        if(w<12||h<8||w>1500||h>200||pixels.length!=(long)w*h||pixels.length>160000)return null;
        int[] hist=new int[256];int n=0;for(int p:pixels){if((p>>>24)<250)continue;hist[lum(p)]++;n++;}
        if(n<pixels.length*.98)return null;
        int paper=percentile(hist,n,.86),dark=percentile(hist,n,.06);
        if(paper<165||paper-dark<40)return null;
        int strong=0,light=0,l=w,r=0,t=h,b=0;
        float[] raw=new float[pixels.length];double span=Math.max(32,paper-dark-12);
        for(int y=0;y<h;y++)for(int x=0;x<w;x++){
            int k=y*w+x;int v=lum(pixels[k]);
            float ink=(float)Math.max(0,Math.min(1,(paper-v-12)/span));raw[k]=ink;
            if(ink>.35){strong++;l=Math.min(l,x);r=Math.max(r,x+1);t=Math.min(t,y);b=Math.max(b,y+1);}
            if(ink<.08)light++;
        }
        if(strong<n*.015||strong>n*.65||light<n*.30||r-l<10||b-t<7)return null;
        // A text sample must have several separated ink runs horizontally.
        int runs=0;boolean in=false;
        for(int x=l;x<r;x++){boolean active=false;for(int y=t;y<b;y++)if(raw[y*w+x]>.35){active=true;break;}if(active&&!in)runs++;in=active;}
        if(runs<2)return null;
        float[] out=new float[MW*MH];double total=0;
        // Integrate small sub-samples rather than comparing raw pixel sizes.
        for(int y=0;y<MH;y++)for(int x=0;x<MW;x++){
            double sum=0;for(int yy=0;yy<3;yy++)for(int xx=0;xx<3;xx++){
                int sx=Math.min(r-1,l+(int)((x+(xx+.5)/3)*(r-l)/MW));
                int sy=Math.min(b-1,t+(int)((y+(yy+.5)/3)*(b-t)/MH));sum+=raw[sy*w+sx];
            }
            float v=(float)(sum/9);out[y*MW+x]=v;total+=v;
        }
        return new Mask(out,(r-l)/(double)(b-t),total/out.length);
    }
    static double similarity(Mask a,Mask b){
        if(a==null||b==null)return -1;
        double ratio=Math.abs(Math.log(a.aspect/b.aspect));
        if(ratio>.46)return -1;
        double best=0;
        for(int dy=-1;dy<=1;dy++)for(int dx=-2;dx<=2;dx++){
            double ab=0,aa=0,bb=0;
            for(int y=0;y<MH;y++)for(int x=0;x<MW;x++){
                float u=a.ink[y*MW+x],v=(x+dx>=0&&x+dx<MW&&y+dy>=0&&y+dy<MH)?b.ink[(y+dy)*MW+x+dx]:0;
                ab+=u*v;aa+=u*u;bb+=v*v;
            }
            if(aa+bb>0)best=Math.max(best,2*ab/(aa+bb));
        }
        return best-.12*ratio-.20*Math.abs(a.area-b.area);
    }
    public static Hint estimate(Mask actual,List<Candidate> candidates){
        if(actual==null||candidates.size()!=8)return new Hint(null,null,null,0);
        Candidate best=null;double score=-1;double[] scores=new double[candidates.size()];int i=0;
        for(Candidate c:candidates){double v=similarity(actual,c.mask);scores[i++]=v;if(v>score){best=c;score=v;}}
        if(best==null||score<.72)return new Hint(null,null,null,Math.max(0,score));
        // Require full template coverage. A failed rendering must not make an
        // attribute look more certain simply by removing its competitor.
        for(Candidate c:candidates)if(c.mask==null)return new Hint(null,null,null,score);
        double family=-1,bold=-1,italic=-1;i=0;
        for(Candidate c:candidates){double v=scores[i++];if(!c.family.equals(best.family))family=Math.max(family,v);if(c.bold!=best.bold)bold=Math.max(bold,v);if(c.italic!=best.italic)italic=Math.max(italic,v);}
        return new Hint(score-family>=.075?best.family:null,score-bold>=.065?best.bold:null,score-italic>=.075?best.italic:null,score);
    }
}
