/** Bounded, offline scan compression policy. No OCR text or page images are logged. */
public final class ScanCompressionV703 {
    private ScanCompressionV703() {}
    public static double[] identity(){return new double[]{1,0,0,1,0,0};}
    public static double[] multiply(double[] a,double[] b){
        return new double[]{a[0]*b[0]+a[2]*b[1],a[1]*b[0]+a[3]*b[1],a[0]*b[2]+a[2]*b[3],a[1]*b[2]+a[3]*b[3],a[0]*b[4]+a[2]*b[5]+a[4],a[1]*b[4]+a[3]*b[5]+a[5]};
    }
    /** A single near-full-page image. No sheared or partially cropped image. */
    public static boolean covers(double[] m,double left,double bottom,double width,double height,double coverage){
        if(m==null||m.length!=6||!(width>0&&height>0)||!(coverage>0&&coverage<=1))return false;
        for(double v:m)if(!Double.isFinite(v))return false;
        double tolerance=Math.max(width,height)*.0001;
        if(!(Math.abs(m[1])<=tolerance&&Math.abs(m[2])<=tolerance||Math.abs(m[0])<=tolerance&&Math.abs(m[3])<=tolerance))return false;
        double x0=m[4]+Math.min(0,m[0])+Math.min(0,m[2]), x1=m[4]+Math.max(0,m[0])+Math.max(0,m[2]);
        double y0=m[5]+Math.min(0,m[1])+Math.min(0,m[3]), y1=m[5]+Math.max(0,m[1])+Math.max(0,m[3]);
        double a=(x1-x0)*(y1-y0),page=width*height;
        double intersection=Math.max(0,Math.min(x1,left+width)-Math.max(x0,left))*Math.max(0,Math.min(y1,bottom+height)-Math.max(y0,bottom));
        return a>0 && intersection>=coverage*page && intersection>=.97*a;
    }
    private static int luminance(int c){return (77*(c>>16&255)+150*(c>>8&255)+29*(c&255))>>8;}
    /** A textured page scan, rather than a binary/flat-color graphic. Geometry
     * is separately required. This is a conservative heuristic, not OCR. */
    public static boolean scanLike(int[] pixels,int w,int h){
        if(w<32||h<32||pixels==null||pixels.length!=(long)w*h)return false;
        boolean[] bins=new boolean[256];int distinct=0,mid=0,light=0,dark=0,edge=0,texture=0,pairs=0;
        for(int y=0;y<h;y++)for(int x=0;x<w;x++){
            int c=pixels[y*w+x];if(c>>>24!=255)return false;int l=luminance(c);
            if(!bins[l]){bins[l]=true;distinct++;}
            if(l>=32&&l<=230)mid++;
            if(l>=115)light++;if(l<=100)dark++;
            if(x>0){int d=Math.abs(l-luminance(pixels[y*w+x-1]));pairs++;if(d>=22)edge++;if(d>=4)texture++;}
            if(y>0){int d=Math.abs(l-luminance(pixels[(y-1)*w+x]));pairs++;if(d>=22)edge++;if(d>=4)texture++;}
        }
        int n=pixels.length;
        return distinct>=64 && mid>=.18*n && light>=.45*n && dark>=.002*n && edge>=.012*pairs && edge<=.45*pairs && texture>=.08*pairs;
    }
    /** For text-bearing scans, preserve all original pixels in resolution.
     * Even a strong profile uses a high-quality JPEG candidate, and may fall
     * back to a higher quality or the original after decoded-image checks. */
    public static int quality(String level,int requested){
        if("lossless".equals(level))return 100;
        if("low".equals(level))return 94;
        if("medium".equals(level))return 90;
        if("custom".equals(level))return Math.min(98,Math.max(82,requested));
        return 84;
    }
    /** Streaming row-based quality comparison. Avoid full-frame int copies.
     * Checks color error and strong luminance edges in both directions. */
    public static final class Quality {
        private long count,absError,severe,edges,retained,colorCount,colorError;
        private boolean opaque=true;
        private void edge(int a,int b,int x,int y){
            int d=luminance(b)-luminance(a);if(Math.abs(d)<32)return;
            int e=luminance(y)-luminance(x);edges++;
            if((d>0&&e>0||d<0&&e<0)&&Math.abs(e)>=Math.max(20,(int)(Math.abs(d)*.62)))retained++;
        }
        public void rows(int[] a,int[] b,int[] nextA,int[] nextB,int stride){
            if(a==null||b==null||nextA==null||nextB==null||a.length!=b.length||a.length!=nextA.length||a.length!=nextB.length||stride<1)throw new IllegalArgumentException("rows");
            for(int i=0;i<a.length;i+=stride){
                int p=a[i],q=b[i];if(p>>>24!=255||q>>>24!=255)opaque=false;
                int r=p>>16&255,g=p>>8&255,bl=p&255;
                int dr=Math.abs(r-(q>>16&255)),dg=Math.abs(g-(q>>8&255)),db=Math.abs(bl-(q&255));
                count++;absError+=dr+dg+db;if(Math.max(dr,Math.max(dg,db))>40)severe++;
                if(Math.max(r,Math.max(g,bl))-Math.min(r,Math.min(g,bl))>=35){colorCount++;colorError+=dr+dg+db;}
                if(i+1<a.length)edge(p,a[i+1],q,b[i+1]);edge(p,nextA[i],q,nextB[i]);
            }
        }
        public double mae(){return count==0?Double.POSITIVE_INFINITY:absError/(3.0*count);}
        public double severeFraction(){return count==0?1:severe/(double)count;}
        public double edgeRetention(){return edges==0?0:retained/(double)edges;}
        public double colorMae(){return colorCount==0?0:colorError/(3.0*colorCount);}
        public long edgeCount(){return edges;}
        public boolean accepted(){return opaque&&count>=1024&&edges>=24&&mae()<=5.0&&severeFraction()<=.012&&edgeRetention()>=.92&&colorMae()<=9.0;}
    }
}
