// Fast secondary proposals: continuous horizontal/vertical physical boundaries,
// with interior text-like contrast as a ranking cue, never as the crop itself.
public final class DocumentPriorityV602 {
    private DocumentPriorityV602(){}
    private static double px(float[] a,int w,int h,int x,int y){
        if(a==null)return 0;
        return a[Math.max(0,Math.min(h-1,y))*w+Math.max(0,Math.min(w-1,x))];
    }
    private static double diff(float[] a,float[] b,float[] c,int w,int h,int x,int y,int dx,int dy){
        double u=px(a,w,h,x+dx,y+dy)-px(a,w,h,x-dx,y-dy);
        double v=px(b,w,h,x+dx,y+dy)-px(b,w,h,x-dx,y-dy);
        double z=px(c,w,h,x+dx,y+dy)-px(c,w,h,x-dx,y-dy);
        return Math.sqrt(u*u+v*v+z*z);
    }
    private static int[] peaks(double[] p){
        int[] out=new int[9];java.util.Arrays.fill(out,-1);
        for(int i=0;i<out.length;i++){
            int best=-1;double score=.15;
            for(int j=4;j<p.length-4;j++)if(p[j]>score){score=p[j];best=j;}
            if(best<0)break;
            out[i]=best;
            for(int j=Math.max(0,best-5);j<=Math.min(p.length-1,best+5);j++)p[j]=0;
        }
        return out;
    }
    private static double side(float[] y,float[] cb,float[] cr,int w,int h,int x0,int y0,int x1,int y1){
        boolean vertical=x0==x1;int hits=0,strong=0;
        for(int i=0;i<25;i++){
            double t=.08+.84*(i+.5)/25;
            int x=(int)Math.round(x0+(x1-x0)*t),z=(int)Math.round(y0+(y1-y0)*t);
            double best=0;
            for(int offset=-2;offset<=2;offset++)
                best=Math.max(best,diff(y,cb,cr,w,h,x+(vertical?offset:0),z+(vertical?0:offset),vertical?2:0,vertical?0:2));
            if(best>=8)hits++;if(best>=22)strong++;
        }
        return hits<19?0:(hits+strong*.35)/25;
    }
    private static double area(double[][] q){
        if(!CaptureGeometry.valid(q))return 0;
        double a=0;for(int i=0;i<4;i++){double[] p=q[i],n=q[(i+1)%4];a+=p[0]*n[1]-p[1]*n[0];}return Math.abs(a)*.5;
    }
    private static boolean contains(double[][] outer,double[][] inner){
        if(!CaptureGeometry.valid(outer)||!CaptureGeometry.valid(inner))return false;
        for(double[] p:inner)for(int j=0;j<4;j++){
            double[] a=outer[j],b=outer[(j+1)%4];
            if((b[0]-a[0])*(p[1]-a[1])-(b[1]-a[1])*(p[0]-a[0])<-.009)return false;
        }
        return true;
    }
    private static double[] rim(float[] y,float[] cb,float[] cr,int w,int h,double[][] q){
        double l=0,u=0,v=0,shadow=0;int n=0;
        for(int i=0;i<4;i++){
            double[] a=q[i],b=q[(i+1)%4];double dx=(b[0]-a[0])*(w-1),dy=(b[1]-a[1])*(h-1),len=Math.hypot(dx,dy);
            double nx=-dy/len,ny=dx/len;
            for(int j=0;j<15;j++){
                double t=.12+.76*(j+.5)/15,x=a[0]*(w-1)+dx*t,z=a[1]*(h-1)+dy*t;
                int ix=(int)Math.round(x+nx*7),iz=(int)Math.round(z+ny*7);
                l+=px(y,w,h,ix,iz);u+=px(cb,w,h,ix,iz);v+=px(cr,w,h,ix,iz);
                double near=px(y,w,h,(int)Math.round(x-nx*3),(int)Math.round(z-ny*3));
                double far=px(y,w,h,(int)Math.round(x-nx*9),(int)Math.round(z-ny*9));
                if(far-near>9)shadow++;n++;
            }
        }
        return new double[]{l/n,u/n,v/n,shadow/n};
    }
    // Only replace an already accepted smaller page when the larger frame
    // encloses it and has physical color/dark-bezel evidence. White-on-white
    // and raised edges remain with the existing foreground selection.
    static boolean preferOuter(float[] y,float[] cb,float[] cr,int w,int h,double[][] outer,double[][] inner){
        double oa=area(outer),ia=area(inner);
        if(ia==0||oa<ia*1.28||!contains(outer,inner))return false;
        double[] a=rim(y,cb,cr,w,h,outer),b=rim(y,cb,cr,w,h,inner);
        if(b[3]>.20)return false;
        double chroma=Math.hypot(a[1]-b[1],a[2]-b[2]);
        // Colored envelope with bright neutral label, or dark monitor bezel.
        return (b[0]-a[0]>24&&chroma>19)||(a[0]<65&&b[0]-a[0]>95);
    }
    public static double[][] propose(float[] y,float[] cb,float[] cr,int w,int h,double[][] current){
        if(y==null||w<32||h<32||y.length!=w*h||(cb!=null&&cb.length!=y.length)||(cr!=null&&cr.length!=y.length))return new double[0][];
        double[] rows=new double[h],cols=new double[w];
        // Subsampled line votes, independent of printed characters.
        int stride=Math.max(2,Math.min(w,h)/100);
        for(int z=4;z<h-4;z++)for(int x=4;x<w-4;x+=stride)
            if(diff(y,cb,cr,w,h,x,z,0,2)>=12)rows[z]+=stride/(double)w;
        for(int x=4;x<w-4;x++)for(int z=4;z<h-4;z+=stride)
            if(diff(y,cb,cr,w,h,x,z,2,0)>=12)cols[x]+=stride/(double)h;
        int[] xs=peaks(cols),ys=peaks(rows);
        double best=-1;double[][] answer=new double[0][];
        boolean has=CaptureGeometry.valid(current);
        for(int ai=0;ai<xs.length;ai++)for(int bi=ai+1;bi<xs.length;bi++){
            if(xs[ai]<0||xs[bi]<0)continue;
            int l=Math.min(xs[ai],xs[bi]),r=Math.max(xs[ai],xs[bi]);if(r-l<w*.34)continue;
            for(int ci=0;ci<ys.length;ci++)for(int di=ci+1;di<ys.length;di++){
                if(ys[ci]<0||ys[di]<0)continue;
                int t=Math.min(ys[ci],ys[di]),b=Math.max(ys[ci],ys[di]);if(b-t<h*.34)continue;
                double ar=(r-l)*(double)(b-t)/(w*h);if(ar<.205||ar>.93)continue;
                double[][] q={{l/(double)(w-1),t/(double)(h-1)},{r/(double)(w-1),t/(double)(h-1)},{r/(double)(w-1),b/(double)(h-1)},{l/(double)(w-1),b/(double)(h-1)}};
                if(has&&!preferOuter(y,cb,cr,w,h,q,current))continue;
                double top=side(y,cb,cr,w,h,l,t,r,t),bottom=side(y,cb,cr,w,h,l,b,r,b);
                double left=side(y,cb,cr,w,h,l,t,l,b),right=side(y,cb,cr,w,h,r,t,r,b);
                if(Math.min(Math.min(top,bottom),Math.min(left,right))==0)continue;
                // Text-like local detail inside the candidate, away from border.
                int ink=0,total=0;
                for(int zz=t+(b-t)/6;zz<b-(b-t)/6;zz+=Math.max(3,(b-t)/14))
                    for(int xx=l+(r-l)/6;xx<r-(r-l)/6;xx+=Math.max(3,(r-l)/14)){
                        if(diff(y,null,null,w,h,xx,zz,1,0)>12&&diff(y,null,null,w,h,xx,zz,0,1)>10)ink++;
                        total++;
                    }
                double score=(top+bottom+left+right)/4+.42*ar+.10*ink/Math.max(1,total);
                if(score>best&&LivePageGateV593.accepts(y,cb,cr,w,h,q)){best=score;answer=q;}
            }
        }
        return answer;
    }
    static PageOutlineV476.Result prioritize(float[] y,float[] cb,float[] cr,int w,int h,PageOutlineV476.Result found){
        // Keep the existing perspective detector on large verified crops.
        if(found.verified&&area(found.corners)>.78)return found;
        double[][] q=propose(y,cb,cr,w,h,found.verified?found.corners:null);
        return CaptureGeometry.valid(q)?new PageOutlineV476.Result(q,true):found;
    }
}
