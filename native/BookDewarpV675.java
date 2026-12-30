/** Conservative text-line based vertical dewarp. No adjustment unless several
 * independent horizontal projection strips agree on a smooth curved baseline.
 * Coordinates are normalized and never extrapolated outside the page. */
public final class BookDewarpV675 {
    private BookDewarpV675() {}
    public static double[] estimate(int[] pixels,int w,int h) {
        if(w<80||h<100||pixels.length!=w*h)return null;
        final int strips=9,limit=Math.max(2,Math.min(32,h/20));
        double[][] profile=new double[strips][h];
        for(int s=0;s<strips;s++){
            int cx=(int)((.12+.76*s/(strips-1))*w);
            int half=Math.max(3,w/22);
            for(int y=1;y<h-1;y++){
                double sum=0;
                for(int x=Math.max(1,cx-half);x<Math.min(w-1,cx+half);x++){
                    int p=pixels[y*w+x],a=pixels[(y-1)*w+x],b=pixels[(y+1)*w+x];
                    int g=luma(p),edge=Math.abs(luma(a)-luma(b));
                    if(g<200)sum+=Math.min(100,edge);
                }
                profile[s][y]=sum;
            }
        }
        double[] shifts=new double[strips];
        double[] ref=profile[strips/2];
        int low=h/8+limit,high=h-h/8-limit;
        if(high-low<40)return null;
        for(int s=0;s<strips;s++){
            if(s==strips/2)continue;
            double best=-1,zero=0;int shift=0;
            for(int d=-limit;d<=limit;d++){
                double a=0,b=0,ab=0,aa=0,bb=0;int n=high-low;
                for(int y=low;y<high;y++){double u=ref[y],v=profile[s][y+d];a+=u;b+=v;ab+=u*v;aa+=u*u;bb+=v*v;}
                double denom=Math.sqrt(Math.max(0,aa-a*a/n)*Math.max(0,bb-b*b/n));
                double score=denom>1e-8?(ab-a*b/n)/denom:-1;
                if(d==0)zero=score;
                if(score>best){best=score;shift=d;}
            }
            if(best<.38 || Math.abs(shift)>=limit-1)return null;
            shifts[s]=(double)shift/h;
        }
        // Remove linear tilt; perspective correction already handles slant.
        double l=shifts[0],r=shifts[strips-1],peak=0,sign=0;
        for(int s=0;s<strips;s++){
            shifts[s]-=l+(r-l)*s/(strips-1);
            peak=Math.max(peak,Math.abs(shifts[s]));
            sign+=shifts[s];
        }
        if(peak<.004||peak>.045||Math.abs(sign)<peak*2)return null;
        for(int s=1;s<strips-1;s++){
            if(Math.abs(shifts[s+1]-2*shifts[s]+shifts[s-1])>.014)return null;
            if(shifts[s]*sign<-.002)return null;
        }
        return shifts;
    }
    private static int luma(int p){return (77*((p>>16)&255)+150*((p>>8)&255)+29*(p&255))>>8;}
    public static double offset(double[] offsets,double x){
        if(offsets==null||offsets.length<2)return 0;
        double pos=Math.max(0,Math.min(1,(x-.12)/.76))*(offsets.length-1);
        int i=Math.min(offsets.length-2,(int)pos);double t=pos-i;
        return offsets[i]*(1-t)+offsets[i+1]*t;
    }
}
