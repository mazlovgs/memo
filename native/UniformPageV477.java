// A second, independent detector for a nearly uniform page on a textured
// background. It requires a closed region, clean four-sided geometry and
// evidence on every exterior edge; it never completes a clipped page.
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Comparator;
import java.util.List;

public final class UniformPageV477 {
    private UniformPageV477(){}
    static final double[][] EMPTY=new double[0][];
    private static double cross(int a,int b,int c,int w){
        return (double)(b%w-a%w)*(c/w-a/w)-(double)(b/w-a/w)*(c%w-a%w);
    }
    private static double distance(int a,int b,int w){
        return Math.hypot(a%w-b%w,a/w-b/w);
    }
    static double[][] candidate(float[] y,float[] cb,float[] cr,int w,int h){
        if(y==null||w<32||h<32||y.length!=w*h||(cb!=null&&cb.length!=y.length)||(cr!=null&&cr.length!=y.length))return EMPTY;
        float[] yy=new float[25],bb=new float[25],rr=new float[25];int k=0;
        for(int j=-2;j<=2;j++)for(int i=-2;i<=2;i++){
            int p=(h/2+j*h/22)*w+w/2+i*w/22;
            yy[k]=y[p];bb[k]=cb==null?0:cb[p];rr[k]=cr==null?0:cr[p];k++;
        }
        Arrays.sort(yy);Arrays.sort(bb);Arrays.sort(rr);
        if(yy[22]-yy[2]>15||bb[22]-bb[2]>9||rr[22]-rr[2]>9)return EMPTY;
        double my=yy[12],mb=bb[12],mr=rr[12];
        int n=w*h,center=h/2*w+w/2;
        boolean[] allowed=new boolean[n],seen=new boolean[n];
        for(int i=0;i<n;i++){
            double d=y[i]-my,b=(cb==null?0:cb[i])-mb,r=(cr==null?0:cr[i])-mr;
            allowed[i]=Math.abs(d)<=24&&b*b+r*r<=13*13;
        }
        if(!allowed[center])return EMPTY;
        int[] queue=new int[n];int head=0,tail=0;queue[tail++]=center;seen[center]=true;
        int[] minX=new int[h],maxX=new int[h];Arrays.fill(minX,w);Arrays.fill(maxX,-1);
        while(head<tail){
            int p=queue[head++],x=p%w,j=p/w;
            if(x<=2||j<=2||x>=w-3||j>=h-3)return EMPTY;
            minX[j]=Math.min(minX[j],x);maxX[j]=Math.max(maxX[j],x);
            int q=p-1;if(!seen[q]&&allowed[q]){seen[q]=true;queue[tail++]=q;}
            q=p+1;if(!seen[q]&&allowed[q]){seen[q]=true;queue[tail++]=q;}
            q=p-w;if(!seen[q]&&allowed[q]){seen[q]=true;queue[tail++]=q;}
            q=p+w;if(!seen[q]&&allowed[q]){seen[q]=true;queue[tail++]=q;}
        }
        if(tail<n*.30||tail>n*.88)return EMPTY;
        List<Integer> points=new ArrayList<>();
        for(int j=0;j<h;j++)if(maxX[j]>=0){points.add(j*w+minX[j]);if(maxX[j]!=minX[j])points.add(j*w+maxX[j]);}
        points.sort(Comparator.comparingInt((Integer a)->a%w).thenComparingInt(a->a/w));
        ArrayList<Integer> hull=new ArrayList<>();
        for(int p:points){while(hull.size()>1&&cross(hull.get(hull.size()-2),hull.get(hull.size()-1),p,w)<=0)hull.remove(hull.size()-1);hull.add(p);}
        int lower=hull.size();
        for(int i=points.size()-2;i>=0;i--){int p=points.get(i);while(hull.size()>lower&&cross(hull.get(hull.size()-2),hull.get(hull.size()-1),p,w)<=0)hull.remove(hull.size()-1);hull.add(p);}
        if(hull.size()>1)hull.remove(hull.size()-1);
        if(hull.size()<4)return EMPTY;
        while(hull.size()>4){double min=Double.MAX_VALUE;int at=0;for(int i=0;i<hull.size();i++){double d=Math.abs(cross(hull.get((i+hull.size()-1)%hull.size()),hull.get(i),hull.get((i+1)%hull.size()),w));if(d<min){min=d;at=i;}}hull.remove(at);}
        int first=0;for(int i=1;i<4;i++){int p=hull.get(i),q=hull.get(first);if((double)(p%w)/w+(double)(p/w)/h<(double)(q%w)/w+(double)(q/w)/h)first=i;}
        double[][] corners=new double[4][2];double area=0;
        for(int i=0;i<4;i++){int p=hull.get((first+i)%4),q=hull.get((first+i+1)%4),r=hull.get((first+i+2)%4);
            double len=distance(p,q,w),next=distance(q,r,w);
            if(len<Math.min(w,h)*.17||cross(p,q,r,w)/(len*next)<.35)return EMPTY;
            area+=(double)(p%w)*(q/w)-(double)(p/w)*(q%w);
            corners[i][0]=(double)(p%w)/(w-1);corners[i][1]=(double)(p/w)/(h-1);
        }
        area*=.5;
        if(tail/area<.92||tail/area>1.08||!CaptureGeometry.valid(corners))return EMPTY;
        // A window inside a coloured document, a circle, and a mixed stack
        // cannot pass merely because the centre has a smooth colour.
        int textured=0,textureSamples=0;
        for(int i=0;i<4;i++){
            int p=hull.get((first+i)%4),q=hull.get((first+i+1)%4);
            double dx=q%w-p%w,dy=q/w-p/w,len=Math.hypot(dx,dy),nx=-dy/len,ny=dx/len;
            int in=0,out=0,edge=0;
            for(int j=0;j<32;j++){
                double t=.055+.89*(j+.5)/32,x=p%w+dx*t,z=p/w+dy*t;
                int ax=(int)Math.round(x+nx*4),ay=(int)Math.round(z+ny*4);
                int bx=(int)Math.round(x-nx*5),by=(int)Math.round(z-ny*5);
                if(ax<0||ax>=w||ay<0||ay>=h||bx<0||bx>=w||by<0||by>=h)continue;
                int a=ay*w+ax,b=by*w+bx;
                if(seen[a])in++;if(!allowed[b])out++;if(seen[a]&&!allowed[b])edge++;
                // Bypass the line detector only if the surrounding surface
                // is actually textured. A large smooth address-window on
                // a flat coloured envelope must still compete with its
                // outer edges in the line detector.
                int tx=(int)Math.round(x-nx*11),ty=(int)Math.round(z-ny*11);
                if(tx>=0&&tx<w&&ty>=0&&ty<h){
                    int c=ty*w+tx;textureSamples++;
                    double dy0=y[b]-y[c],du=(cb==null?0:cb[b]-cb[c]),dv=(cr==null?0:cr[b]-cr[c]);
                    if(dy0*dy0+du*du+dv*dv>100)textured++;
                }
            }
            if(in<29||out<24||edge<23)return EMPTY;
        }
        return textureSamples>=60&&textured>=textureSamples*.20?corners:EMPTY;
    }
}
