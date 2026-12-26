import java.util.Arrays;

// Refines a proposed four-sided page against real local pixel transitions.
// Inward fold selection is limited to a thin near-edge strip; never select
// a distant window, text box or unrelated rectangle.
public final class EdgeRefineV477 {
    private EdgeRefineV477(){}
    static double sample(float[] p,int w,int h,double x,double y){
        if(p==null)return 0;
        int ix=(int)Math.floor(x),iy=(int)Math.floor(y);
        if(ix<0||iy<0||ix>=w-1||iy>=h-1)return Double.NaN;
        double a=x-ix,b=y-iy;int i=iy*w+ix;
        return (1-b)*((1-a)*p[i]+a*p[i+1])+b*((1-a)*p[i+w]+a*p[i+w+1]);
    }
    static double contrast(float[][] planes,int w,int h,double x,double z,double nx,double ny,double d){
        double g=0;for(float[] p:planes){double a=sample(p,w,h,x+nx*d,z+ny*d)-sample(p,w,h,x-nx*d,z-ny*d);g+=a*a;}return Math.sqrt(g);
    }
    static final class Edge {
        double x,z,dx,dz,len,nx,nz;
        Edge(double[] a,double[] b,int w,int h){
            x=a[0]*(w-1);z=a[1]*(h-1);dx=b[0]*(w-1)-x;dz=b[1]*(h-1)-z;
            len=Math.hypot(dx,dz);nx=-dz/len;nz=dx/len;
        }
        double[] line(double p,double q){
            double ax=x+nx*p,az=z+nz*p,bx=x+dx+nx*q,bz=z+dz+nz*q;
            double vx=bx-ax,vz=bz-az,l=Math.hypot(vx,vz);
            double aa=-vz/l,bb=vx/l;return new double[]{aa,bb,aa*ax+bb*az};
        }
    }
    static double[] intersect(double[] a,double[] b,int w,int h){
        double d=a[0]*b[1]-a[1]*b[0];if(Math.abs(d)<.32)return null;
        return new double[]{(a[2]*b[1]-a[1]*b[2])/d/(w-1),(a[0]*b[2]-a[2]*b[0])/d/(h-1)};
    }
    private static double median(double[] a){Arrays.sort(a);return (a[a.length/2]+a[(a.length-1)/2])*.5;}
    static double[][] refine(float[] y,float[] cb,float[] cr,int w,int h,double[][] corners,boolean fold){
        if(!CaptureGeometry.valid(corners))return corners;
        float[][] planes={y,cb,cr};
        double[][] lines=new double[4][];
        double unit=Math.max(1,Math.min(w,h)/240.0);
        // Exposure-normalised thresholds, derived from the interior of this
        // candidate rather than from the global white point or device ISO.
        double[] inside=new double[25];int ii=0;
        for(int j=1;j<=5;j++)for(int k=1;k<=5;k++){
            double u=k/6.0,v=j/6.0;
            double xx=((1-v)*((1-u)*corners[0][0]+u*corners[1][0])+v*((1-u)*corners[3][0]+u*corners[2][0]))*(w-1);
            double zz=((1-v)*((1-u)*corners[0][1]+u*corners[1][1])+v*((1-u)*corners[3][1]+u*corners[2][1]))*(h-1);
            inside[ii++]=sample(y,w,h,xx,zz);
        }
        double exposure=Math.max(.55,Math.min(1.15,median(inside)/205));
        for(int i=0;i<4;i++){
            Edge e=new Edge(corners[i],corners[(i+1)%4],w,h);
            double a=0,b=0;
            // Each sampled local normal selects the nearest strong gradient.
            // Robust line regression rejects irregular/torn portions.
            int n=36;double[] offs=new double[n],ts=new double[n],weights=new double[n];int count=0;
            for(int j=0;j<n;j++){
                double t=.06+.88*(j+.5)/n,x=e.x+e.dx*t,z=e.z+e.dz*t,best=0,offset=0;
                for(double d=-3*unit;d<=3*unit+.01;d+=.5*unit){
                    double g=contrast(planes,w,h,x+e.nx*d,z+e.nz*d,e.nx,e.nz,1.4*unit);
                    double score=g/(1+.08*Math.abs(d)/unit);
                    if(score>best){best=score;offset=d;}
                }
                if(best>=3){offs[count]=offset;ts[count]=t;weights[count]=Math.min(1,best/12);count++;}
            }
            if(count>=n*.65){
                double m=median(Arrays.copyOf(offs,count));
                double sw=0,st=0,sd=0,stt=0,std=0;
                for(int j=0;j<count;j++)if(Math.abs(offs[j]-m)<=2.4*unit){
                    double t=ts[j],d=offs[j],v=weights[j];sw+=v;st+=v*t;sd+=v*d;stt+=v*t*t;std+=v*t*d;
                }
                double den=sw*stt-st*st;
                if(sw>=n*.25&&den>1){
                    double slope=(sw*std-st*sd)/den;
                    a=(sd-slope*st)/sw;b=a+slope;
                    if(Math.abs(a)>4*unit||Math.abs(b)>4*unit){a=0;b=0;}
                }
            }
            if(fold){
                // Meet conservative geometric and material tests before moving
                // a crease inward. Outer outline remains valid otherwise.
                double best=0,bestA=a,bestB=b;
                for(double p=4*unit;p<=15*unit;p+=unit)for(double q=4*unit;q<=15*unit;q+=unit){
                    if(Math.abs(p-q)>8*unit||Math.max(p,q)>e.len*.13)continue;
                    int good=0,quarters=0;double sum=0;int[] section=new int[4];
                    for(int j=0;j<28;j++){
                        double t=.04+.92*(j+.5)/28,d=p+(q-p)*t;
                        double x=e.x+e.dx*t+e.nx*d,z=e.z+e.dz*t+e.nz*d;
                        double in=sample(y,w,h,x+e.nx*2.2*unit,z+e.nz*2.2*unit);
                        double out=sample(y,w,h,x-e.nx*2.2*unit,z-e.nz*2.2*unit);
                        if(!(in>140*exposure&&out>100*exposure&&in-out>2.6*exposure&&in-out<55*exposure))continue;
                        double db=sample(cb,w,h,x+e.nx*2.2*unit,z+e.nz*2.2*unit)-sample(cb,w,h,x-e.nx*2.2*unit,z-e.nz*2.2*unit);
                        double dr=sample(cr,w,h,x+e.nx*2.2*unit,z+e.nz*2.2*unit)-sample(cr,w,h,x-e.nx*2.2*unit,z-e.nz*2.2*unit);
                        // Crease: same mostly light material on both sides,
                        // a narrow darker fold, not printed bars or a window.
                        if(db*db+dr*dr<100*exposure*exposure){
                            good++;section[j/7]++;sum+=Math.min(18,in-out);
                        }
                    }
                    for(int v:section)if(v>=5)quarters++;
                    double score=good+sum/18*.25;
                    if(good>=23&&quarters==4&&score>best){best=score;bestA=p;bestB=q;}
                }
                if(best>0){a=bestA;b=bestB;}
            }
            lines[i]=e.line(a,b);
        }
        double[][] out=new double[4][];
        for(int i=0;i<4;i++){out[i]=intersect(lines[(i+3)%4],lines[i],w,h);if(out[i]==null)return corners;}
        if(!CaptureGeometry.valid(out)||CaptureGeometry.maxDelta(corners,out)>.084)return corners;
        return out;
    }
}
