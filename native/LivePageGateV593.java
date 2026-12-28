// Conservative auto-capture evidence. Manual capture/gallery remain unrestricted.
public final class LivePageGateV593 {
    private LivePageGateV593(){}
    private static double px(float[] p,int w,int h,double x,double y){
        if(p==null)return 0;
        int a=(int)Math.round(x),b=(int)Math.round(y);
        if(a<0||b<0||a>=w||b>=h)return Double.NaN;
        return p[b*w+a];
    }
    private static double contrast(float[] y,float[] cb,float[] cr,int w,int h,double x,double z,double nx,double ny,double r){
        double a=px(y,w,h,x+nx*r,z+ny*r)-px(y,w,h,x-nx*r,z-ny*r);
        double b=px(cb,w,h,x+nx*r,z+ny*r)-px(cb,w,h,x-nx*r,z-ny*r);
        double c=px(cr,w,h,x+nx*r,z+ny*r)-px(cr,w,h,x-nx*r,z-ny*r);
        return Math.sqrt(a*a+b*b+c*c);
    }
    public static boolean accepts(float[] y,float[] cb,float[] cr,int w,int h,double[][] q){
        if(w<32||h<32||y==null||y.length!=w*h||(cb!=null&&cb.length!=y.length)||(cr!=null&&cr.length!=y.length)||!CaptureGeometry.valid(q))return false;
        double area=0,minX=1,minY=1,maxX=0,maxY=0;
        double[] lens=new double[4];
        for(int i=0;i<4;i++){
            double[] a=q[i],b=q[(i+1)%4];
            area+=a[0]*b[1]-b[0]*a[1];
            minX=Math.min(minX,a[0]);maxX=Math.max(maxX,a[0]);minY=Math.min(minY,a[1]);maxY=Math.max(maxY,a[1]);
            lens[i]=Math.hypot((a[0]-b[0])*(w-1),(a[1]-b[1])*(h-1));
        }
        // Tiny labels, elongated fragments and incomplete sheets should not auto-lock.
        double size=Math.abs(area)*.5;
        if(size<.205||maxX-minX<.34||maxY-minY<.34||minX<.012||minY<.012||maxX>.988||maxY>.988)return false;
        // A smaller screen or package needs stronger continuous edge evidence.
        boolean compact=size<.28;
        double a=(lens[0]+lens[2])/2,b=(lens[1]+lens[3])/2;
        if(Math.max(a/b,b/a)>3.2)return false;
        for(int i=0;i<4;i++){
            if(lens[i]<Math.min(w,h)*.20)return false;
            double[] p=q[i],n=q[(i+1)%4];
            double x=p[0]*(w-1),z=p[1]*(h-1),dx=n[0]*(w-1)-x,dz=n[1]*(h-1)-z;
            double nx=-dz/lens[i],ny=dx/lens[i];
            int hits=0,quarter=0,strongHits=0;
            for(int j=0;j<28;j++){
                double t=.055+.89*(j+.5)/28,xx=x+dx*t,zz=z+dz*t;
                boolean supported=false,strong=false;
                // Small alignment tolerance, but no search for a different edge.
                for(int d=-2;d<=2;d++){
                    double cx=xx+d*nx,cy=zz+d*ny;
                    double near=contrast(y,cb,cr,w,h,cx,cy,nx,ny,2);
                    double far=contrast(y,cb,cr,w,h,cx,cy,nx,ny,5);
                    if(near>=3.5&&far>=5&&near>=far*.25)supported=true;
                    if(near>=6&&far>=8&&near>=far*.22){supported=true;strong=true;break;}
                }
                if(supported){hits++;quarter++;}if(strong)strongHits++;
                if(j%7==6){if(quarter<(compact?4:3))return false;quarter=0;}
            }
            // Weak seams must be more continuous than high-contrast seams.
            if(compact ? (hits<24 || strongHits<22) : (hits<20 || (strongHits<20 && hits<23)))return false;
        }
        return surfaceV598(y,cb,cr,w,h,q);
    }
    // A real page generally has a coherent perimeter. Rough carpet/wood has
    // short-distance texture across multiple edge strips; a composite outline
    // crossing two colored sheets has inconsistent inward perimeter colors.
    static boolean surfaceV598(float[] y,float[] cb,float[] cr,int w,int h,double[][] q){
        double[] meanCb=new double[4], meanCr=new double[4],spread=new double[4];
        int roughSides=0;
        for(int i=0;i<4;i++){
            double[] a=q[i],b=q[(i+1)%4];
            double cx=0,cy=0;
            for(double[] p:q){cx+=p[0]/4;cy+=p[1]/4;}
            int rough=0,valid=0;
            double sumB=0,sumR=0,sq=0;
            for(int j=0;j<20;j++){
                double t=.12+.76*(j+.5)/20;
                double ex=a[0]+(b[0]-a[0])*t,ey=a[1]+(b[1]-a[1])*t;
                double x=(ex*.94+cx*.06)*(w-1),z=(ey*.94+cy*.06)*(h-1);
                double l=px(y,w,h,x,z), bl=px(cb,w,h,x,z),rl=px(cr,w,h,x,z);
                if(!Double.isFinite(l+bl+rl))continue;
                double variation=Math.abs(px(y,w,h,x+2,z)-px(y,w,h,x-2,z))+
                    Math.abs(px(y,w,h,x,z+2)-px(y,w,h,x,z-2));
                if(variation>65)rough++;
                sumB+=bl;sumR+=rl;sq+=bl*bl+rl*rl;valid++;
            }
            if(valid<16)return false;
            if(rough>=valid*.60)roughSides++;
            meanCb[i]=sumB/valid;meanCr[i]=sumR/valid;
            spread[i]=Math.sqrt(Math.max(0,sq/valid-meanCb[i]*meanCb[i]-meanCr[i]*meanCr[i]));
        }
        if(roughSides>=3)return false;
        int split=0;double maxGap=0;
        for(int i=0;i<4;i++){
            if(spread[i]>19)split++;
            for(int j=i+1;j<4;j++)maxGap=Math.max(maxGap,Math.hypot(meanCb[i]-meanCb[j],meanCr[i]-meanCr[j]));
        }
        // Do not reject a photo/screen merely because it has different colors:
        // require both uneven edge strips and a large cross-side chroma gap.
        if(split>=2 && maxGap>48)return false;
        return interiorCoherenceV599(y,cb,cr,w,h,q);
    }
    // A colored page is valid; reject combinations of a saturated object and
    // unrelated neutral carpet/floor sampled inside the same proposed outline.
    static boolean interiorCoherenceV599(float[] y,float[] cb,float[] cr,int w,int h,double[][] q){
        if(cb==null||cr==null)return true;
        int n=0,saturated=0,neutral=0,rough=0;
        for(int i=1;i<=9;i++)for(int j=1;j<=9;j++){
            double u=i/10.0,v=j/10.0;
            double x=((1-v)*((1-u)*q[0][0]+u*q[1][0])+v*((1-u)*q[3][0]+u*q[2][0]))*(w-1);
            double z=((1-v)*((1-u)*q[0][1]+u*q[1][1])+v*((1-u)*q[3][1]+u*q[2][1]))*(h-1);
            double b=px(cb,w,h,x,z),r=px(cr,w,h,x,z);
            if(!Double.isFinite(b+r))continue;
            double chroma=Math.hypot(b,r);
            if(chroma>72)saturated++;
            if(chroma<24)neutral++;
            double variation=Math.abs(px(y,w,h,x+2,z)-px(y,w,h,x-2,z))+Math.abs(px(y,w,h,x,z+2)-px(y,w,h,x,z-2));
            if(variation>72)rough++;
            n++;
        }
        return n<50||!(saturated>n*.19&&neutral>n*.30&&rough>n*.14);
    }
}
