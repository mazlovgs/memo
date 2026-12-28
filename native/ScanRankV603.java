// Original device-independent scoring of closed physical page proposals.
public final class ScanRankV603 {
    private ScanRankV603(){}
    static double area(double[][] q){
        double s=0;for(int i=0;i<4;i++){double[] a=q[i],b=q[(i+1)%4];s+=a[0]*b[1]-b[0]*a[1];}
        return Math.abs(s)*.5;
    }
    static double px(float[] a,int w,int h,double x,double y){
        if(a==null)return 0;
        return a[Math.max(0,Math.min(h-1,(int)Math.round(y)))*w+Math.max(0,Math.min(w-1,(int)Math.round(x)))];
    }
    static double shadow(float[] l,int w,int h,double[][] q){
        int n=0,hit=0;
        for(int i=0;i<4;i++){
            double[] a=q[i],b=q[(i+1)%4];
            double dx=(b[0]-a[0])*(w-1),dy=(b[1]-a[1])*(h-1),len=Math.hypot(dx,dy);
            if(len<1)continue;
            double nx=-dy/len,ny=dx/len;
            for(int j=0;j<20;j++){
                double t=.1+.8*(j+.5)/20,x=a[0]*(w-1)+dx*t,y=a[1]*(h-1)+dy*t;
                double inside=px(l,w,h,x+nx*5,y+ny*5),near=px(l,w,h,x-nx*3,y-ny*3),far=px(l,w,h,x-nx*9,y-ny*9);
                if(inside-near>8&&far-near>7)hit++;
                n++;
            }
        }
        return hit/(double)Math.max(1,n);
    }
    static double ink(float[] l,int w,int h,double[][] q){
        int n=0,hit=0;
        for(int i=2;i<18;i++)for(int j=2;j<18;j++){
            double u=i/20.0,v=j/20.0;
            double x=((1-v)*((1-u)*q[0][0]+u*q[1][0])+v*((1-u)*q[3][0]+u*q[2][0]))*(w-1);
            double y=((1-v)*((1-u)*q[0][1]+u*q[1][1])+v*((1-u)*q[3][1]+u*q[2][1]))*(h-1);
            double a=px(l,w,h,x,y);
            double d=Math.max(Math.abs(a-px(l,w,h,x+2,y)),Math.abs(a-px(l,w,h,x,y+2)));
            if(d>22)hit++;n++;
        }
        return hit/(double)n;
    }
    static boolean contains(double[][] outer,double[][] inner){
        for(double[] p:inner)for(int j=0;j<4;j++){
            double[] a=outer[j],b=outer[(j+1)%4];
            if((b[0]-a[0])*(p[1]-a[1])-(b[1]-a[1])*(p[0]-a[0])<-.008)return false;
        }
        return true;
    }
    static double[][] choose(float[] y,float[] cb,float[] cr,int w,int h,java.util.List<double[][]> proposals){
        double[][] best=null;double score=-1;
        for(double[][] q:proposals){
            if(!LivePageGateV593.accepts(y,cb,cr,w,h,q))continue;
            double a=area(q),s=shadow(y,w,h,q),i=ink(y,w,h,q);
            double value=.60*a+.80*s+.18*Math.min(i,.30);
            if(best!=null){
                // Physical enclosure (monitor bezel / envelope) beats printed interior.
                if(DocumentPriorityV602.preferOuter(y,cb,cr,w,h,best,q))continue;
                if(DocumentPriorityV602.preferOuter(y,cb,cr,w,h,q,best)){best=q;score=value;continue;}
                // A raised, complete foreground sheet wins over its backing only
                // with observable shadow, not merely because its area is smaller.
                double bs=shadow(y,w,h,best);
                if(contains(best,q)&&a<area(best)*.9&&s>.20&&s>bs+.10){best=q;score=value;continue;}
                if(contains(q,best)&&area(best)<a*.9&&bs>.20&&bs>s+.10)continue;
            }
            if(value>score){best=q;score=value;}
        }
        return best;
    }
}
