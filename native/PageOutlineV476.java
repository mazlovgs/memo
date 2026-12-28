// Device-independent document outline detector. Y and two opponent colour
// planes provide the same evidence for live YUV and saved RGB images.
// Four independently supported line segments must form a plausible page.
import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;

public final class PageOutlineV476 {
    private PageOutlineV476() {}
    private static final int ANGLES=180, LIMIT=48;
    private static final double[][] EMPTY=new double[0][];
    private static final double[] COS=new double[ANGLES], SIN=new double[ANGLES];
    static {for(int i=0;i<ANGLES;i++){COS[i]=Math.cos(i*Math.PI/ANGLES);SIN[i]=Math.sin(i*Math.PI/ANGLES);}}
    private static float[] smooth(float[] src,int w,int h){
        if(src==null)return null;
        float[] dst=src.clone();
        for(int y=1;y<h-1;y++)for(int x=1;x<w-1;x++){
            int i=y*w+x;
            dst[i]=(4*src[i]+2*(src[i-1]+src[i+1]+src[i-w]+src[i+w])+src[i-w-1]+src[i-w+1]+src[i+w-1]+src[i+w+1])/16;
        }
        return dst;
    }
    private static final class P {
        final double x,y;
        P(double x,double y){this.x=x;this.y=y;}
    }
    private static final class Line {
        final double a,b,r,v;
        double[] hits,quality,sharp;
        int offset;
        Line(double a,double b,double r,double v){this.a=a;this.b=b;this.r=r;this.v=v;}
        double dot(Line b){return a*b.a+this.b*b.b;}
        double pos(P p){return -b*p.x+a*p.y;}
        void prepare(float[][] planes,int w,int h,int radius){
            offset=radius+6;int n=2*offset+1;
            hits=new double[n+1];quality=new double[n+1];sharp=new double[n+1];
            for(int i=0;i<n;i++){
                double t=i-offset,x=a*r-b*t,y=b*r+a*t;
                double best=0,near=0;
                if(x<3||y<3||x>w-4||y>h-4){hits[i+1]=hits[i];quality[i+1]=quality[i];sharp[i+1]=sharp[i];continue;}
                for(int d=-1;d<=1;d++){
                    double px=x+a*d,py=y+b*d;
                    double strength=0,local=0;
                    for(float[] p:planes){
                        if(p==null)continue;
                        double z=sample(p,w,h,px+2.8*a,py+2.8*b)-sample(p,w,h,px-2.8*a,py-2.8*b);
                        double z2=sample(p,w,h,px+1.2*a,py+1.2*b)-sample(p,w,h,px-1.2*a,py-1.2*b);
                        if(Double.isFinite(z)&&Double.isFinite(z2)){
                            strength+=z*z;local+=z2*z2;
                        }
                    }
                    strength=Math.sqrt(strength);local=Math.sqrt(local);
                    if(strength>best){best=strength;near=local;}
                }
                // A broad lighting gradient alone is not an edge. Require both
                // a local transition and contrast away from the boundary.
                boolean edge=best>=4.0&&near>=1.8&&near>=best*.22;
                hits[i+1]=hits[i]+(edge?1:0);
                quality[i+1]=quality[i]+(edge?Math.min(1,best/22):0);
                sharp[i+1]=sharp[i]+(edge?Math.min(1,near/12):0);
            }
        }
        double mean(double[] prefix,double from,double to){
            int lo=(int)Math.ceil(Math.min(from,to))+offset,hi=(int)Math.floor(Math.max(from,to))+offset+1;
            lo=Math.max(0,Math.min(prefix.length-1,lo));hi=Math.max(0,Math.min(prefix.length-1,hi));
            return hi>lo?(prefix[hi]-prefix[lo])/(hi-lo):0;
        }
        double coverage(P p,P q){
            double t=pos(p),u=pos(q),lo=Math.min(t,u),hi=Math.max(t,u);
            double trim=(hi-lo)*.055;
            return mean(hits,lo+trim,hi-trim);
        }
        double segmentFloor(P p,P q){
            double t=pos(p),u=pos(q),lo=Math.min(t,u),hi=Math.max(t,u);
            double result=1;
            for(int i=0;i<4;i++){
                double a=lo+(hi-lo)*i/4,b=lo+(hi-lo)*(i+1)/4;
                if(i==0)a+=2;if(i==3)b-=2;
                result=Math.min(result,mean(hits,a,b));
            }
            return result;
        }
        double endpoints(P p,P q){
            double t=pos(p),u=pos(q),lo=Math.min(t,u),hi=Math.max(t,u);
            double band=Math.max(6,(hi-lo)*.125);
            return .5*(mean(hits,lo+2,lo+band)+mean(hits,hi-band,hi-2));
        }
        double extension(P p,P q){
            double t=pos(p),u=pos(q),lo=Math.min(t,u),hi=Math.max(t,u);
            double ext=Math.min(20,(hi-lo)*.17);
            return .5*(mean(hits,lo-ext,lo-4)+mean(hits,hi+4,hi+ext));
        }
        double evidence(P p,P q){
            double t=pos(p),u=pos(q),lo=Math.min(t,u),hi=Math.max(t,u);
            double trim=(hi-lo)*.055;
            double coverage=mean(hits,lo+trim,hi-trim);
            double s=mean(quality,lo+trim,hi-trim),a=mean(sharp,lo+trim,hi-trim);
            // Prefer lines that end at the page corners to long unrelated seams.
            double ext=Math.min(20,(hi-lo)*.17);
            double beyond=(mean(hits,lo-ext,lo-4)+mean(hits,hi+4,hi+ext))*.5;
            return .68*coverage+.20*s+.12*a-.16*beyond;
        }
    }
    private static double sample(float[] p,int w,int h,double x,double y){
        int ix=(int)Math.floor(x),iy=(int)Math.floor(y);
        if(ix<0||iy<0||ix>=w-1||iy>=h-1)return Double.NaN;
        double u=x-ix,v=y-iy;int i=iy*w+ix;
        return (1-v)*((1-u)*p[i]+u*p[i+1])+v*((1-u)*p[i+w]+u*p[i+w+1]);
    }
    private static P intersection(Line a,Line b){
        double d=a.a*b.b-a.b*b.a;
        if(Math.abs(d)<.48)return null;
        return new P((a.r*b.b-a.b*b.r)/d,(a.a*b.r-a.r*b.a)/d);
    }
    private static double distance(P a,P b){return Math.hypot(a.x-b.x,a.y-b.y);}
    private static double cross(P a,P b,P c){return (b.x-a.x)*(c.y-b.y)-(b.y-a.y)*(c.x-b.x);}
    private static boolean inside(P p,int w,int h){
        double m=Math.max(3,Math.min(w,h)*.014);
        return p!=null&&p.x>=m&&p.y>=m&&p.x<=w-1-m&&p.y<=h-1-m;
    }
    private static final class Pair {
        final int i,j;
        Pair(int i,int j){this.i=i;this.j=j;}
    }
    private static final class Quad {
        final P[] p; final Line[] sides; final double[] cover;
        final double value,area;
        Quad(P[] p,Line[] sides,double[] cover,double value,double area){
            this.p=p;this.sides=sides;this.cover=cover;this.value=value;this.area=area;
        }
        // A torn or folded edge may have a second, straighter inner boundary.
        // Adjust a nearby folded side only; the two opposing corners must agree.
        boolean innerFoldOf(Quad outer){
            if(area>outer.area*.975||area<outer.area*.89||value<outer.value-.25)return false;
            double diag=Math.max(distance(outer.p[0],outer.p[2]),distance(outer.p[1],outer.p[3]));
            for(int i=0;i<4;i++){
                if(Math.min(outer.cover[i],Math.min(outer.cover[(i+1)%4],outer.cover[(i+3)%4]))>=.82)continue;
                for(int start=0;start<4;start++)for(int dir:new int[]{1,-1}){
                    int j0=Math.floorMod(start+dir*i,4),j1=Math.floorMod(start+dir*(i+1),4);
                    int j2=Math.floorMod(start+dir*(i+2),4),j3=Math.floorMod(start+dir*(i+3),4);
                    int line=dir==1?j0:j1;
                    if(distance(p[j2],outer.p[(i+2)%4])>diag*.028||
                        distance(p[j3],outer.p[(i+3)%4])>diag*.028)continue;
                    double d0=distance(p[j0],outer.p[i]),d1=distance(p[j1],outer.p[(i+1)%4]);
                    if(d0<diag*.016||d1<diag*.016||d0>diag*.12||d1>diag*.12)continue;
                    if(Math.abs(sides[line].dot(outer.sides[i]))>.98&&cover[line]>=.66&&cover[line]>=outer.cover[i]-.12)return true;
                }
            }
            return false;
        }
    }
    public static final class Result {
        public final double[][] corners;
        public final boolean verified;
        Result(double[][] corners,boolean verified){this.corners=corners;this.verified=verified;}
    }
    private static float[] rotate(float[] src,int w,int h,int rotation){
        if(src==null||rotation==0)return src;
        float[] dst=new float[src.length];
        for(int y=0;y<h;y++)for(int x=0;x<w;x++){
            int i=y*w+x;
            if(rotation==90)dst[x*h+h-1-y]=src[i];
            else if(rotation==180)dst[(h-1-y)*w+w-1-x]=src[i];
            else if(rotation==270)dst[(w-1-x)*h+y]=src[i];
            else return src;
        }
        return dst;
    }
    public static Result analyzeOriented(float[] y,float[] cb,float[] cr,int w,int h,int rotation){
        if(rotation!=90&&rotation!=180&&rotation!=270)return analyze(y,cb,cr,w,h);
        return analyze(rotate(y,w,h,rotation),rotate(cb,w,h,rotation),rotate(cr,w,h,rotation),
                rotation==180?w:h,rotation==180?h:w);
    }
    public static Result analyzeLiveOriented(float[] y,float[] cb,float[] cr,int w,int h,int rotation){
        if(rotation==90||rotation==180||rotation==270){
            return analyzeLiveOriented(rotate(y,w,h,rotation),rotate(cb,w,h,rotation),rotate(cr,w,h,rotation),
                rotation==180?w:h,rotation==180?h:w,0);
        }
        Result found=analyzeInternal(y,cb,cr,w,h,false,true);
        if(found.verified&&LivePageGateV593.accepts(y,cb,cr,w,h,found.corners)){
            // Uniform detection is fast but can choose the large backing sheet.
            // Only pay for the full edge search when interior seams suggest a stack.
            if(polygonArea(found.corners)>.38&&nestedSeamsV597(y,cb,cr,w,h,found.corners)){
                Result inner=analyzeInternal(y,cb,cr,w,h,true,true);
                if(inner.verified&&foregroundCandidate(found.corners,inner.corners)
                    &&foregroundEvidenceV597(y,cb,cr,w,h,found.corners,inner.corners)>0
                    &&LivePageGateV593.accepts(y,cb,cr,w,h,inner.corners))return DocumentPriorityV602.prioritize(y,cb,cr,w,h,inner);
            }
            return DocumentPriorityV602.prioritize(y,cb,cr,w,h,found);
        }
        // A small light patch on packing or a monitor must not hide a larger edge outline.
        if(CaptureGeometry.valid(UniformPageV477.candidate(y,cb,cr,w,h))){
            Result edge=analyzeInternal(y,cb,cr,w,h,true,true);
            if(edge.verified&&LivePageGateV593.accepts(y,cb,cr,w,h,edge.corners))return DocumentPriorityV602.prioritize(y,cb,cr,w,h,edge);
        }
        return DocumentPriorityV602.prioritize(y,cb,cr,w,h,new Result(EMPTY,false));
    }
    // Fast inter-frame path: fit four edges in the CURRENT frame, not a held overlay.
    // Periodic full-frame search in the camera bridge finds newly placed documents.
    public static Result trackLiveOriented(float[] y,float[] cb,float[] cr,int w,int h,int rotation,double[][] previous){
        if(!CaptureGeometry.valid(previous))return new Result(EMPTY,false);
        if(rotation==90||rotation==180||rotation==270)
            return trackLiveOriented(rotate(y,w,h,rotation),rotate(cb,w,h,rotation),rotate(cr,w,h,rotation),
                rotation==180?w:h,rotation==180?h:w,0,previous);
        double[][] fitted=EdgeRefineV477.refine(y,cb,cr,w,h,previous,false);
        if(CaptureGeometry.valid(fitted)&&CaptureGeometry.maxDelta(fitted,previous)<=.060
            &&LivePageGateV593.accepts(y,cb,cr,w,h,fitted))return new Result(fitted,true);
        return new Result(EMPTY,false);
    }
    public static double[][] detect(float[] y,float[] cb,float[] cr,int w,int h){
        return analyze(y,cb,cr,w,h).corners;
    }
    private static double[][] ordered(P[] points,int w,int h){
        P[] p=points.clone();
        if(cross(p[0],p[1],p[2])<0){P t=p[1];p[1]=p[3];p[3]=t;}
        int first=0;for(int i=1;i<4;i++)if(p[i].x/w+p[i].y/h<p[first].x/w+p[first].y/h)first=i;
        double[][] q=new double[4][2];for(int i=0;i<4;i++){q[i][0]=p[(first+i)%4].x/(w-1);q[i][1]=p[(first+i)%4].y/(h-1);}
        return q;
    }
    static boolean foregroundCandidate(double[][] outer,double[][] inner){
        if(!CaptureGeometry.valid(outer)||!CaptureGeometry.valid(inner))return false;
        double ratio=polygonArea(inner)/polygonArea(outer);
        if(ratio<.39||ratio>.89||polygonArea(inner)<.205)return false;
        double x=0,y=0;for(double[] p:inner){x+=p[0]/4;y+=p[1]/4;}
        if(Math.hypot(x-.5,y-.5)>.22)return false;
        for(double[] p:inner)for(int j=0;j<4;j++){
            double[] a=outer[j],b=outer[(j+1)%4];
            if((b[0]-a[0])*(p[1]-a[1])-(b[1]-a[1])*(p[0]-a[0])<-.012)return false;
        }
        return true;
    }
    static double chromaBoundary(float[] cb,float[] cr,int w,int h,double[][] q){
        if(cb==null||cr==null||!CaptureGeometry.valid(q))return 0;
        double[] scores=new double[4];
        for(int i=0;i<4;i++){
            double[] a=q[i],b=q[(i+1)%4];double dx=(b[0]-a[0])*(w-1),dy=(b[1]-a[1])*(h-1),len=Math.hypot(dx,dy);
            double nx=-dy/len,ny=dx/len;int hits=0;double sum=0;
            for(int j=0;j<20;j++){
                double t=.1+.8*(j+.5)/20,x=a[0]*(w-1)+dx*t,y=a[1]*(h-1)+dy*t;
                double db=sample(cb,w,h,x+4*nx,y+4*ny)-sample(cb,w,h,x-4*nx,y-4*ny);
                double dr=sample(cr,w,h,x+4*nx,y+4*ny)-sample(cr,w,h,x-4*nx,y-4*ny);
                double v=Math.hypot(db,dr);if(Double.isFinite(v)&&v>=12){hits++;sum+=Math.min(60,v);}
            }
            scores[i]=hits>=13?sum/20:0;
        }
        java.util.Arrays.sort(scores);
        return scores[1]; // at least three consistent chromatic sides
    }
    // Signed luminance transition: lighter paper above its shadow/backing.
    // Requiring three continuous edges avoids selecting most printed rectangles.
    static double paperBoundaryV597(float[] y,int w,int h,double[][] q){
        if(y==null||!CaptureGeometry.valid(q))return 0;
        double[] scores=new double[4];
        for(int i=0;i<4;i++){
            double[] a=q[i],b=q[(i+1)%4];
            double dx=(b[0]-a[0])*(w-1),dy=(b[1]-a[1])*(h-1),len=Math.hypot(dx,dy);
            if(len<10)return 0;
            double nx=-dy/len,ny=dx/len;int hits=0;double sum=0;
            for(int j=0;j<20;j++){
                double t=.12+.76*(j+.5)/20,x=a[0]*(w-1)+dx*t,z=a[1]*(h-1)+dy*t;
                double v=sample(y,w,h,x+3.5*nx,z+3.5*ny)-sample(y,w,h,x-3.5*nx,z-3.5*ny);
                if(Double.isFinite(v)&&v>=5){hits++;sum+=Math.min(45,v);}
            }
            scores[i]=hits>=14?sum/20:0;
        }
        java.util.Arrays.sort(scores);
        return scores[1];
    }
    static double foregroundEvidenceV597(float[] y,float[] cb,float[] cr,int w,int h,double[][] base,double[][] candidate){
        if(!foregroundCandidate(base,candidate))return 0;
        double color=chromaBoundary(cb,cr,w,h,candidate);
        if(color>Math.max(14,chromaBoundary(cb,cr,w,h,base)+8))return color;
        double paper=paperBoundaryV597(y,w,h,candidate);
        return paper>=7?paper:0;
    }
    // Cheap bounded inset probe, in the perspective coordinates of the outer
    // sheet. It is only a trigger; a separate four-sided fit is still required.
    static boolean nestedSeamsV597(float[] y,float[] cb,float[] cr,int w,int h,double[][] outer){
        if(!CaptureGeometry.valid(outer))return false;
        int sides=0;
        for(int i=0;i<4;i++){
            double[] a=outer[i],b=outer[(i+1)%4],c=outer[(i+2)%4],d=outer[(i+3)%4];
            boolean hit=false;
            for(int k=2;k<=10&&!hit;k++){
                double t=k*.025;int count=0;
                for(int j=0;j<12;j++){
                    double u=.23+.54*(j+.5)/12;
                    double sx=(1-u)*a[0]+u*b[0],sy=(1-u)*a[1]+u*b[1];
                    double ex=(1-u)*d[0]+u*c[0],ey=(1-u)*d[1]+u*c[1];
                    double x1=(sx+(ex-sx)*(t-.016))*(w-1),z1=(sy+(ey-sy)*(t-.016))*(h-1);
                    double x2=(sx+(ex-sx)*(t+.016))*(w-1),z2=(sy+(ey-sy)*(t+.016))*(h-1);
                    double light=sample(y,w,h,x2,z2)-sample(y,w,h,x1,z1);
                    double color=cb==null||cr==null?0:Math.hypot(sample(cb,w,h,x2,z2)-sample(cb,w,h,x1,z1),sample(cr,w,h,x2,z2)-sample(cr,w,h,x1,z1));
                    if(light>=6||color>=14)count++;
                }
                hit=count>=8;
            }
            if(hit)sides++;
        }
        return sides>=3;
    }
    private static double polygonArea(double[][] q){
        double sum=0;for(int i=0;i<4;i++)sum+=q[i][0]*q[(i+1)%4][1]-q[(i+1)%4][0]*q[i][1];
        return Math.abs(sum)*.5;
    }
    public static boolean sameDocument(double[][] a,double[][] b){
        if(!CaptureGeometry.valid(a)||!CaptureGeometry.valid(b))return false;
        double max=CaptureGeometry.maxDelta(a,b);
        if(max<=.045)return true;
        if(max>.075)return false;
        int near=0;
        for(int i=0;i<4;i++)if(Math.hypot(a[i][0]-b[i][0],a[i][1]-b[i][1])<=.030)near++;
        double ratio=polygonArea(b)/polygonArea(a);
        return near>=2&&ratio>=.85&&ratio<=1.15;
    }
    private static boolean monochrome(float[] cb,float[] cr){
        if(cb==null&&cr==null)return true;
        float minB=Float.MAX_VALUE,maxB=-Float.MAX_VALUE,minR=Float.MAX_VALUE,maxR=-Float.MAX_VALUE;
        int n=cb!=null?cb.length:cr.length;
        for(int i=0;i<n;i+=11){
            if(cb!=null){minB=Math.min(minB,cb[i]);maxB=Math.max(maxB,cb[i]);}
            if(cr!=null){minR=Math.min(minR,cr[i]);maxR=Math.max(maxR,cr[i]);}
        }
        return maxB-minB<10&&maxR-minR<10;
    }
    private static Result fallback(float[] y,float[] cb,float[] cr,int w,int h,double[][] current){
        // The previous contour detector is helpful on textured backgrounds
        // and very faint grayscale edges. A conflicting colour-only fallback
        // is an editable hint, not automatic-shutter evidence.
        double[][] legacy=DocumentDetector.detectLive(y,w,h);
        if(!CaptureGeometry.valid(legacy))return new Result(current,false);
        if(CaptureGeometry.valid(current)){
            if(CaptureGeometry.maxDelta(current,legacy)<.045)return new Result(current,true);
            if(polygonArea(legacy)>=polygonArea(current)*.94)return new Result(current,false);
            int close=0;for(int i=0;i<4;i++)if(Math.hypot(current[i][0]-legacy[i][0],current[i][1]-legacy[i][1])<.045)close++;
            if(close<2)return new Result(current,false);
        }
        return new Result(legacy,monochrome(cb,cr));
    }
    public static Result analyze(float[] y,float[] cb,float[] cr,int w,int h){
        return DocumentPriorityV602.prioritize(y,cb,cr,w,h,analyzeInternal(y,cb,cr,w,h,false,false));
    }
    private static Result analyzeInternal(float[] y,float[] cb,float[] cr,int w,int h,boolean skipUniform,boolean live){
        if(w<32||h<32||y==null||y.length!=w*h||(cb!=null&&cb.length!=y.length)||(cr!=null&&cr.length!=y.length))return new Result(EMPTY,false);
        double[][] uniform=skipUniform?EMPTY:UniformPageV477.candidate(y,cb,cr,w,h);
        if(CaptureGeometry.valid(uniform))return new Result(EdgeRefineV477.refine(y,cb,cr,w,h,uniform,false),true);
        // A bounded exposure normalization keeps a weak seam detectable
        // when the camera exposure drops. The image itself is never changed.
        int[] hist=new int[256];int samples=0;
        for(int i=0;i<y.length;i+=7){hist[Math.max(0,Math.min(255,Math.round(y[i])))]++;samples++;}
        int p10=-1,p90=0,count=0;
        for(int i=0;i<256;i++){count+=hist[i];if(count>=samples*.10&&p10<0)p10=i;if(count>=samples*.90){p90=i;break;}}
        float gain=p90>=80&&p90-p10>=50&&p90<200?Math.min(1.38f,220f/p90):1;
        float[][] planes={smooth(y,w,h),smooth(cb,w,h),smooth(cr,w,h)};
        if(gain>1)for(float[] channel:planes)if(channel!=null)for(int i=0;i<channel.length;i++)channel[i]*=gain;
        int radius=(int)Math.ceil(Math.hypot(w,h)),bins=2*radius+1;
        float[][] votes=new float[ANGLES][bins];
        for(int row=3;row<h-3;row++)for(int col=3;col<w-3;col++){
            int k=row*w+col;
            // Pick the strongest oriented gradient, but count chromatic and
            // luminance edges equally. Weak white-on-white seams also vote.
            float dx=0,dy=0,best=0;
            for(float[] p:planes){
                if(p==null)continue;
                float gx=p[k+1]-p[k-1],gy=p[k+w]-p[k-w];
                float mag=gx*gx+gy*gy;
                if(mag>best){best=mag;dx=gx;dy=gy;}
            }
            if(best<5.0)continue;
            int angle=(int)Math.round(Math.atan2(dy,dx)*ANGLES/Math.PI);
            float weight=(float)Math.min(1.6,.65+Math.sqrt(best)/20);
            for(int d=-3;d<=3;d++){
                int t=Math.floorMod(angle+d,ANGLES);
                int r=(int)Math.round(col*COS[t]+row*SIN[t])+radius;
                votes[t][r]+=weight*(1-.09f*Math.abs(d));
            }
        }
        List<Line> peaks=new ArrayList<>();
        double minimum=Math.min(w,h)*.105;
        for(int t=0;t<ANGLES;t++)for(int r=2;r<bins-2;r++){
            float v=votes[t][r];if(v<minimum||v<votes[t][r-1]||v<votes[t][r+1])continue;
            peaks.add(new Line(COS[t],SIN[t],r-radius,v));
        }
        peaks.sort(Comparator.comparingDouble((Line l)->l.v).reversed());
        List<Line> lines=new ArrayList<>();
        for(Line a:peaks){
            boolean duplicate=false;
            for(Line b:lines){
                double dot=a.dot(b);
                // Compare perpendicular offsets at the image centre, not at
                // (0,0), so a near-identical slanted edge is suppressed too.
                double sign=Math.copySign(1,dot);
                double ar=a.r-a.a*w*.5-a.b*h*.5,br=b.r-b.a*w*.5-b.b*h*.5;
                if(Math.abs(dot)>.9976&&Math.abs(ar-sign*br)<4.0){duplicate=true;break;}
            }
            if(!duplicate){a.prepare(planes,w,h,radius);lines.add(a);}
            if(lines.size()>=LIMIT)break;
        }
        int n=lines.size(); P[][] corners=new P[n][n]; List<Pair> pairs=new ArrayList<>();
        for(int i=0;i<n;i++)for(int j=i+1;j<n;j++){
            Line a=lines.get(i),b=lines.get(j);
            P p=intersection(a,b);if(inside(p,w,h))corners[i][j]=corners[j][i]=p;
            double dot=a.dot(b),sign=Math.copySign(1,dot);
            double ar=a.r-a.a*w*.5-a.b*h*.5,br=b.r-b.a*w*.5-b.b*h*.5;
            if(Math.abs(dot)>.83&&Math.abs(ar-sign*br)>Math.min(w,h)*.12)pairs.add(new Pair(i,j));
        }
        double best=-1;Quad winning=null;List<Quad> alternatives=new ArrayList<>();
        for(int k=0;k<pairs.size();k++){
            Pair ab=pairs.get(k); Line a=lines.get(ab.i),b=lines.get(ab.j);
            for(int m=k+1;m<pairs.size();m++){
                Pair cd=pairs.get(m);Line c=lines.get(cd.i),d=lines.get(cd.j);
                if(Math.abs(a.dot(c))>.72||Math.abs(a.dot(d))>.72||Math.abs(b.dot(c))>.72||Math.abs(b.dot(d))>.72)continue;
                P p=corners[ab.i][cd.i],q=corners[ab.i][cd.j],r=corners[ab.j][cd.j],s=corners[ab.j][cd.i];
                if(p==null||q==null||r==null||s==null)continue;
                double l0=distance(p,q),l1=distance(q,r),l2=distance(r,s),l3=distance(s,p);
                double shortest=Math.min(Math.min(l0,l1),Math.min(l2,l3));
                if(shortest<Math.min(w,h)*.15||Math.max(l0/l2,l2/l0)>1.9||Math.max(l1/l3,l3/l1)>1.9)continue;
                double cr0=cross(p,q,r),cr1=cross(q,r,s),cr2=cross(r,s,p),cr3=cross(s,p,q);
                if(cr0*cr1<=0||cr0*cr2<=0||cr0*cr3<=0)continue;
                double frac=Math.abs(cr0+cr2)*.5/(w*h);
                if(frac<.075||frac>.94)continue;
                double ca=a.coverage(p,q),cbv=b.coverage(r,s),cc=c.coverage(s,p),cdv=d.coverage(q,r);
                double min=Math.min(Math.min(ca,cbv),Math.min(cc,cdv));
                if(min<.48||(ca+cbv+cc+cdv)<2.78)continue;
                double segments=Math.min(Math.min(a.segmentFloor(p,q),b.segmentFloor(r,s)),Math.min(c.segmentFloor(s,p),d.segmentFloor(q,r)));
                if(segments<.20)continue;
                double qa=a.evidence(p,q),qb=b.evidence(r,s),qc=c.evidence(s,p),qd=d.evidence(q,r);
                double parallel=(Math.abs(a.dot(b))+Math.abs(c.dot(d)))*.5;
                double rectangular=(Math.abs(a.dot(c))+Math.abs(a.dot(d))+Math.abs(b.dot(c))+Math.abs(b.dot(d)))*.25;
                double ends=(a.endpoints(p,q)+b.endpoints(r,s)+c.endpoints(s,p)+d.endpoints(q,r))*.25;
                double value=(qa+qb+qc+qd)*.8+min*.8+1.5*frac+.40*parallel-.52*rectangular+1.3*ends+.65*segments;
                if(value>=best-(live?1.15:.30)){
                    Quad candidate=new Quad(new P[]{p,q,r,s},new Line[]{a,d,b,c},new double[]{ca,cdv,cbv,cc},value,frac);
                    alternatives.add(candidate);
                    if(value>best){best=value;winning=candidate;}
                    // Keep a bounded collection of competing candidates.
                    if(alternatives.size()>128){
                        alternatives.sort(Comparator.comparingDouble((Quad z)->z.value).reversed());
                        alternatives.subList(64,alternatives.size()).clear();
                    }
                }
            }
        }
        if(winning==null)return fallback(y,cb,cr,w,h,EMPTY);
        Quad outer=winning;
        for(Quad q:alternatives)if(q.innerFoldOf(outer)&&(winning==outer||q.value>winning.value))winning=q;
        // A foreground envelope can lie entirely inside a pale backing sheet.
        // Prefer a separately closed, central, chromatically distinct perimeter;
        // never prefer a tiny address window merely because it has four edges.
        if(live){
            double[][] base=ordered(winning.p,w,h);
            double bestForeground=0;
            Quad selected=winning;
            for(Quad q:alternatives){
                if(q==winning||q.area<.205||q.area<winning.area*.39||q.area>winning.area*.89||q.value<winning.value-1.10)continue;
                double[][] candidate=ordered(q.p,w,h);
                if(!foregroundCandidate(base,candidate))continue;
                double color=foregroundEvidenceV597(y,cb,cr,w,h,base,candidate);
                if(color>bestForeground&&LivePageGateV593.accepts(y,cb,cr,w,h,candidate)){
                    selected=q;bestForeground=color;
                }
            }
            winning=selected;
            // Do not settle on an apparent rectangle that mixes several
            // surfaces. Try a bounded number of other fully verified
            // candidates from this same edge search before declaring no page.
            double[][] refined=EdgeRefineV477.refine(y,cb,cr,w,h,ordered(winning.p,w,h),true);
            if(!LivePageGateV593.accepts(y,cb,cr,w,h,refined)){
                alternatives.sort(Comparator.comparingDouble((Quad z)->z.value).reversed());
                int tries=0;
                for(Quad q:alternatives){
                    if(q==winning||q.area<.205||q.value<winning.value-.80)continue;
                    if(++tries>12)break;
                    double[][] alt=EdgeRefineV477.refine(y,cb,cr,w,h,ordered(q.p,w,h),true);
                    if(LivePageGateV593.accepts(y,cb,cr,w,h,alt)){winning=q;break;}
                }
            }
        }
        P[] winner=winning.p;
        boolean extended=false;
        for(int i=0;i<2;i++){
            double e1=winning.sides[i].extension(winner[i],winner[(i+1)%4]);
            double e2=winning.sides[i+2].extension(winner[i+2],winner[(i+3)%4]);
            if(e1>.55&&e2>.55)extended=true;
        }
        // Order clockwise and start at the upper-left in normalized space.
        if(cross(winner[0],winner[1],winner[2])<0){P t=winner[1];winner[1]=winner[3];winner[3]=t;}
        int start=0;
        for(int i=1;i<4;i++)if(winner[i].x/w+winner[i].y/h<winner[start].x/w+winner[start].y/h)start=i;
        double[][] out=new double[4][2];
        for(int i=0;i<4;i++){P p=winner[(start+i)%4];out[i][0]=p.x/(w-1);out[i][1]=p.y/(h-1);}
        if(!CaptureGeometry.valid(out))return new Result(EMPTY,false);
        if(extended)return fallback(y,cb,cr,w,h,out);
        return new Result(EdgeRefineV477.refine(y,cb,cr,w,h,out,true),true);
    }
}
