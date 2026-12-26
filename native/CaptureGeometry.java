// Independent geometry for transferring a fresh camera quad into a captured JPEG.
public final class CaptureGeometry {
    private CaptureGeometry() {}
    public static boolean valid(double[][] q) {
        if(q==null||q.length!=4)return false;
        double area=0;
        for(int i=0;i<4;i++) {
            if(q[i]==null||q[i].length!=2)return false;
            for(double v:q[i])if(!Double.isFinite(v)||v<0||v>1)return false;
        }
        for(int i=0;i<4;i++) {
            double[] a=q[i],b=q[(i+1)%4],c=q[(i+2)%4];
            double cross=(b[0]-a[0])*(c[1]-b[1])-(b[1]-a[1])*(c[0]-b[0]);
            if(cross<=.00005||Math.hypot(b[0]-a[0],b[1]-a[1])<.008)return false;
            area+=a[0]*b[1]-b[0]*a[1];
        }
        return area>.02;
    }
    public static boolean usableHint(double[][] q,long ageMs,int previewW,int previewH,int photoW,int photoH) {
        if(!valid(q)||ageMs<0||ageMs>650||previewW<=0||previewH<=0||photoW<=0||photoH<=0)return false;
        double preview=(double)previewW/previewH, photo=(double)photoW/photoH;
        // The CameraX ViewPort guarantees matching visible crops; do not transfer
        // geometry if the oriented JPEG and preview aspect ratios contradict it.
        return Math.abs(photo/preview-1.0)<=.06;
    }
    public static boolean usableSeed(double[][] q,long ageMs,int stableCount,int previewW,int previewH,int photoW,int photoH) {
        return stableCount>=3 && usableHint(q,ageMs,previewW,previewH,photoW,photoH);
    }
    public static double maxDelta(double[][] a,double[][] b) {
        if(!valid(a)||!valid(b))return Double.POSITIVE_INFINITY;
        double max=0;for(int i=0;i<4;i++)max=Math.max(max,Math.hypot(a[i][0]-b[i][0],a[i][1]-b[i][1]));
        return max;
    }
    private static double area(double[][] p) {
        double a=0;for(int i=0;i<4;i++)a+=p[i][0]*p[(i+1)%4][1]-p[(i+1)%4][0]*p[i][1];
        return Math.abs(a)*.5;
    }
    private static double pixel(float[] img,int w,int h,double x,double y) {
        int ix=(int)Math.floor(x),iy=(int)Math.floor(y);
        if(ix<0||iy<0||ix>=w-1||iy>=h-1)return Double.NaN;
        double u=x-ix,v=y-iy;
        return (1-v)*(img[iy*w+ix]*(1-u)+img[iy*w+ix+1]*u)+v*(img[(iy+1)*w+ix]*(1-u)+img[(iy+1)*w+ix+1]*u);
    }
    private static final class Line {
        final double ax,ay,bx,by,score;
        final boolean supported;
        Line(double ax,double ay,double bx,double by,double score,boolean supported) {
            this.ax=ax;this.ay=ay;this.bx=bx;this.by=by;this.score=score;this.supported=supported;
        }
    }
    private static double edgeScore(float[] image,int w,int h,double ax,double ay,double bx,double by) {
        final int samples=26;
        double len=Math.hypot(bx-ax,by-ay);if(len<12)return -1;
        double nx=-(by-ay)/len,ny=(bx-ax)/len;
        int pos=0,neg=0;double strength=0;
        for(int j=0;j<samples;j++) {
            double t=.10+.80*(j+.5)/samples;
            double x=ax+(bx-ax)*t,y=ay+(by-ay)*t;
            double d0=pixel(image,w,h,x+nx*2,y+ny*2)-pixel(image,w,h,x-nx*2,y-ny*2);
            double d1=pixel(image,w,h,x+nx*4,y+ny*4)-pixel(image,w,h,x-nx*4,y-ny*4);
            double d2=pixel(image,w,h,x+nx*8,y+ny*8)-pixel(image,w,h,x-nx*8,y-ny*8);
            double d3=pixel(image,w,h,x+nx*11,y+ny*11)-pixel(image,w,h,x-nx*11,y-ny*11);
            if(!Double.isFinite(d0)||!Double.isFinite(d1)||!Double.isFinite(d2)||!Double.isFinite(d3))continue;
            double distant=(d2+d3)*.5;
            double d=(d0*.35+d1*.30+distant*.35);
            // Real surface transitions persist across the edge; thin wood grain
            // often reverses contrast over a wider sampling band.
            if(Math.abs(d)<6||Math.abs(distant)<5||d*distant<=0)continue;
            if(d>0)pos++;else neg++;
            strength+=Math.min(40,Math.abs(d));
        }
        int hits=pos+neg;
        if(hits<samples*.50||Math.max(pos,neg)<hits*.71)return -1;
        return (double)hits/samples*1.25+strength/(samples*40.0)*.75;
    }
    private static Line search(float[] luma,float[] neutral,int w,int h,double[] a,double[] b) {
        double ax=a[0]*(w-1),ay=a[1]*(h-1),bx=b[0]*(w-1),by=b[1]*(h-1);
        double len=Math.hypot(bx-ax,by-ay),nx=-(by-ay)/len,ny=(bx-ax)/len;
        if(len<12)return new Line(ax,ay,bx,by,-1,false);
        int radius=Math.max(4,Math.min(24,(int)Math.round(Math.min(w,h)*.065)));
        int step=Math.max(1,radius/8);
        Line best=new Line(ax,ay,bx,by,-1,false);
        for(int da=-radius;da<=radius;da+=step)for(int db=-radius;db<=radius;db+=step) {
            // The guided edge may shift or tilt slightly, never jump across the frame.
            if(Math.abs(da-db)>radius*.75)continue;
            double x1=ax+nx*da,y1=ay+ny*da,x2=bx+nx*db,y2=by+ny*db;
            double score=edgeScore(luma,w,h,x1,y1,x2,y2);
            if(neutral!=null)score=Math.max(score,edgeScore(neutral,w,h,x1,y1,x2,y2));
            if(score<0)continue;
            score-=.25*(Math.abs(da)+Math.abs(db))/(2.0*radius)+.13*Math.abs(da-db)/radius;
            if(score>best.score)best=new Line(x1,y1,x2,y2,score,true);
        }
        // Refine the coarse search to pixel precision only around the winning line.
        if(best.supported&&step>1) {
            double da=(best.ax-ax)*nx+(best.ay-ay)*ny,db=(best.bx-bx)*nx+(best.by-by)*ny;
            for(int ia=-step;ia<=step;ia++)for(int ib=-step;ib<=step;ib++) {
                double oa=da+ia,ob=db+ib;
                if(Math.abs(oa)>radius||Math.abs(ob)>radius||Math.abs(oa-ob)>radius*.75)continue;
                double x1=ax+nx*oa,y1=ay+ny*oa,x2=bx+nx*ob,y2=by+ny*ob;
                double score=edgeScore(luma,w,h,x1,y1,x2,y2);
                if(neutral!=null)score=Math.max(score,edgeScore(neutral,w,h,x1,y1,x2,y2));
                if(score<0)continue;
                score-=.25*(Math.abs(oa)+Math.abs(ob))/(2.0*radius)+.13*Math.abs(oa-ob)/radius;
                if(score>best.score)best=new Line(x1,y1,x2,y2,score,true);
            }
        }
        return best;
    }
    private static double[] intersect(Line a,Line b) {
        double ux=a.bx-a.ax,uy=a.by-a.ay,vx=b.bx-b.ax,vy=b.by-b.ay;
        double det=ux*vy-uy*vx;
        if(Math.abs(det)<1e-6)return null;
        double t=((b.ax-a.ax)*vy-(b.ay-a.ay)*vx)/det;
        return new double[]{a.ax+t*ux,a.ay+t*uy};
    }
    /**
     * Refine a known valid live outline against the saved image. Three or four
     * independent sides must have coherent edge contrast. A folded or weak
     * side retains its original line rather than expanding into the background.
     * Returns zero points if there is not enough image evidence.
     */
    public static double[][] refine(float[] luma,float[] neutral,int w,int h,double[][] seed) {
        if(!valid(seed)||w<32||h<32||luma.length!=w*h||(neutral!=null&&neutral.length!=w*h))return new double[0][];
        Line[] lines=new Line[4];int support=0;
        for(int i=0;i<4;i++) {
            lines[i]=search(luma,neutral,w,h,seed[i],seed[(i+1)%4]);
            if(lines[i].supported)support++;
        }
        if(support<3)return new double[0][];
        double[][] out=new double[4][2];
        for(int i=0;i<4;i++) {
            double[] p=intersect(lines[(i+3)%4],lines[i]);
            if(p==null)return new double[0][];
            out[i][0]=p[0]/(w-1);out[i][1]=p[1]/(h-1);
        }
        if(!valid(out)||maxDelta(out,seed)>.085)return new double[0][];
        double ratio=area(out)/area(seed);
        if(ratio<.72||ratio>1.30)return new double[0][];
        return out;
    }
    public static boolean matchesTrustedSeed(double[][] seed,double[][] candidate) {
        if(!valid(seed)||!valid(candidate)||maxDelta(seed,candidate)>.055)return false;
        double ratio=area(candidate)/area(seed);
        return ratio>=.82&&ratio<=1.20;
    }
    /** Prefer matching photo detections, then a guided contour; never replace a
        fresh camera outline with an unrelated background rectangle. */
    public static double[][] choose(double[][] seed,double[][] refined,double[][] photo) {
        return choose(seed,refined,photo,true);
    }
    public static double[][] choose(double[][] seed,double[][] refined,double[][] photo,boolean allowFallback) {
        if(!valid(seed))return valid(photo)?photo:new double[0][];
        if(valid(refined)&&(allowFallback?matchesTrustedSeed(seed,refined):maxDelta(seed,refined)<=.085))return refined;
        if(valid(photo)&&(allowFallback?matchesTrustedSeed(seed,photo):maxDelta(seed,photo)<=.085))return photo;
        // An unstable or pre-focus hint may guide photo edge detection but
        // must never become the final crop without independent image evidence.
        if(!allowFallback)return valid(photo)?photo:new double[0][];
        // The crop screen requires user confirmation; a verified fresh seed
        // remains editable even under glare or a damaged/folded edge.
        return seed;
    }
}
