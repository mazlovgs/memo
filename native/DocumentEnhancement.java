public final class DocumentEnhancement {
    private DocumentEnhancement() {}
    private static int lum(int p) { return (77*((p>>>16)&255)+150*((p>>>8)&255)+29*(p&255))>>8; }
    private static int clip(int n) { return Math.min(255,Math.max(0,n)); }
    public static void sharpenRow(int[] prev,int[] mid,int[] next,int[] out) {
        int n=mid.length;
        System.arraycopy(mid,0,out,0,n);
        for(int x=1;x<n-1;x++) {
            int p=mid[x], l=lum(p);
            int blurred=(4*l+2*(lum(mid[x-1])+lum(mid[x+1])+lum(prev[x])+lum(next[x]))+
                    lum(prev[x-1])+lum(prev[x+1])+lum(next[x-1])+lum(next[x+1]))/16;
            int diff=l-blurred;
            if(Math.abs(diff)<4) continue;
            int delta=Math.max(-28,Math.min(28,(int)(diff*.65f)));
            out[x]=(p&0xff000000)|(clip(((p>>>16)&255)+delta)<<16)|(clip(((p>>>8)&255)+delta)<<8)|clip((p&255)+delta);
        }
    }

    /** Explicit detail control: local luminance unsharp mask with a noise
     * floor, bounded overshoot and a common channel delta. The pre-tone pass
     * is gentle so it cannot replace the user's contrast choice. Flat pixels,
     * saturated colors and transparent boundaries remain protected. */
    public static void detailRowV704(int[] prev,int[] mid,int[] next,int[] out,boolean preTone){
        int n=mid.length;
        System.arraycopy(mid,0,out,0,n);
        for(int x=1;x<n-1;x++){
            int p=mid[x];
            if((p>>>24)<250)continue;
            int l=lum(p),a=lum(mid[x-1]),b=lum(mid[x+1]),c=lum(prev[x]),d=lum(next[x]);
            if((mid[x-1]>>>24)<250||(mid[x+1]>>>24)<250||(prev[x]>>>24)<250||(next[x]>>>24)<250)continue;
            int e=lum(prev[x-1]),f=lum(prev[x+1]),g=lum(next[x-1]),h=lum(next[x+1]);
            if((prev[x-1]>>>24)<250||(prev[x+1]>>>24)<250||(next[x-1]>>>24)<250||(next[x+1]>>>24)<250)continue;
            int min=Math.min(l,Math.min(Math.min(Math.min(a,b),Math.min(c,d)),Math.min(Math.min(e,f),Math.min(g,h))));
            int max=Math.max(l,Math.max(Math.max(Math.max(a,b),Math.max(c,d)),Math.max(Math.max(e,f),Math.max(g,h))));
            int diff=l-(4*l+2*(a+b+c+d)+e+f+g+h+8)/16;
            if(max-min<10||Math.abs(diff)<3)continue;
            int r=(p>>>16)&255,gg=(p>>>8)&255,bb=p&255;
            int lo=Math.min(r,Math.min(gg,bb)),hi=Math.max(r,Math.max(gg,bb));
            double gain=preTone?.55:1.10;
            if(hi-lo>45)gain*=.65;
            int cap=preTone?18:40,halo=preTone?4:9;
            int delta=(int)Math.round(diff*gain);
            delta=Math.max(-cap,Math.min(cap,delta));
            delta=Math.max(min-l-halo,Math.min(max-l+halo,delta));
            delta=Math.max(-lo,Math.min(255-hi,delta));
            out[x]=(p&0xff000000)|((r+delta)<<16)|((gg+delta)<<8)|(bb+delta);
        }
    }

    /** Strengthen local dark strokes without globally darkening paper or colored marks.
     * The original three rows are immutable, so the result is independent of scan order. */
    public static void inkRow(int[] prev,int[] mid,int[] next,int[] out) {
        System.arraycopy(mid,0,out,0,mid.length);
        for(int x=1;x<mid.length-1;x++) {
            int p=mid[x], l=lum(p);
            int brightest=Math.max(l,Math.max(Math.max(lum(prev[x]),lum(next[x])),
                Math.max(lum(mid[x-1]),lum(mid[x+1]))));
            brightest=Math.max(brightest,Math.max(Math.max(lum(prev[x-1]),lum(prev[x+1])),
                Math.max(lum(next[x-1]),lum(next[x+1]))));
            int delta=brightest-l;
            if(delta<7 || l<16 || l>249 || brightest<135) continue;
            int r=(p>>>16)&255,g=(p>>>8)&255,b=p&255;
            int chroma=Math.max(r,Math.max(g,b))-Math.min(r,Math.min(g,b));
            if(chroma>45) continue;
            int dark=Math.min(64,(int)((delta-5)*1.1f));
            dark=dark*(45-chroma)/45;
            out[x]=(p&0xff000000)|(clip(r-dark)<<16)|(clip(g-dark)<<8)|clip(b-dark);
        }
    }

    /**
     * Estimate the local paper color from coarse high-percentile samples.
     * The interpolated RGB white points compensate for gradual shadows and
     * warm/cold lighting; bright-pixel estimation avoids ordinary dark text.
     * The sampled image and three small row buffers are the only extra memory.
     */
    public static final class PaperModel {
        private final int nx, ny;
        private final float[][] white;

        private PaperModel(int nx, int ny, float[][] white) {
            this.nx=nx; this.ny=ny; this.white=white;
        }

        public static PaperModel fromSample(int[] pixels, int width, int height) {
            if (width<1 || height<1 || pixels.length != width*height)
                throw new IllegalArgumentException("Invalid paper sample");
            int nx=Math.min(12,width), ny=height;
            int[][] global=new int[3][256];
            int valid=0;
            for(int p:pixels) {
                if ((p>>>24)<250) continue;
                valid++;
                global[0][(p>>>16)&255]++;
                global[1][(p>>>8)&255]++;
                global[2][p&255]++;
            }
            float[][] white=new float[3][nx*ny];
            int[] counts=new int[nx*ny];
            int[] globalWhite=new int[3];
            for(int c=0;c<3;c++) globalWhite[c]=percentile(global[c],valid,.9);
            for(int gy=0;gy<ny;gy++) for(int gx=0;gx<nx;gx++) {
                int x0=gx*width/nx, x1=(gx+1)*width/nx;
                int y0=Math.max(0,gy-1), y1=Math.min(height,gy+2);
                int[][] hist=new int[3][256];
                for(int y=y0;y<y1;y++) for(int x=x0;x<x1;x++) {
                    int p=pixels[y*width+x];
                    if ((p>>>24)<250) continue;
                    counts[gy*nx+gx]++;
                    hist[0][(p>>>16)&255]++;
                    hist[1][(p>>>8)&255]++;
                    hist[2][p&255]++;
                }
                int count=counts[gy*nx+gx];
                for(int c=0;c<3;c++) {
                    
                    int localWhite=percentile(hist[c],count,.90);
                    // Bound the contrast boost when a tile contains a photo,
                    // large letters, or no visible paper.
                    white[c][gy*nx+gx]=Math.max(Math.max(80,globalWhite[c]*.45f),localWhite);
                }
            }
            // Extend only estimated blank paper, never copy printed content.
            // Empty tiles use the closest reliable tile in the same row first.
            for(int gy=0;gy<ny;gy++) for(int gx=0;gx<nx;gx++) {
                int k=gy*nx+gx;
                if(counts[k]>=3) continue;
                int best=-1, distance=Integer.MAX_VALUE;
                for(int yy=0;yy<ny;yy++) for(int xx=0;xx<nx;xx++) {
                    int j=yy*nx+xx;
                    if(counts[j]<3) continue;
                    int d=4*Math.abs(yy-gy)+Math.abs(xx-gx);
                    if(d<distance) {distance=d;best=j;}
                }
                for(int c=0;c<3;c++) white[c][k]=best<0?globalWhite[c]:white[c][best];
            }
            return new PaperModel(nx,ny,white);
        }

        private static int percentile(int[] hist,int count,double fraction) {
            int target=Math.max(1,(int)Math.ceil(count*fraction));
            int sum=0;
            for(int i=0;i<256;i++) if((sum+=hist[i])>=target) return i;
            return 255;
        }

        private static float lerp(float f,float t,float u) {
            return f+(t-f)*u;
        }

        private int adjust(int value,float paper,float contrast,float brightness) {
            float normalized=Math.min(255f,value*250f/paper);
            // Gentle curve deepens the dark strokes without hard thresholding.
            float tone=normalized*(.80f+.20f*normalized/255f);
            return clip(Math.round((tone-128f)*contrast+128f+brightness*255f));
        }

        public void enhanceRow(int[] row,int y,int width,int height,
                               boolean gray,float contrast,float brightness) {
            if (width<1 || height<1 || row.length<width) throw new IllegalArgumentException("Invalid row");
            float fy=Math.max(0,Math.min(ny-1,((y+.5f)*ny/height)-.5f));
            int y0=(int)fy, y1=Math.min(ny-1,y0+1);
            float ty=fy-y0;
            for(int x=0;x<width;x++) {
                float fx=Math.max(0,Math.min(nx-1,((x+.5f)*nx/width)-.5f));
                int x0=(int)fx, x1=Math.min(nx-1,x0+1);
                float tx=fx-x0;
                int p=row[x];
                if ((p>>>24)<250) {
                    int r=clip(Math.round(interpolate(0,x0,x1,y0,y1,tx,ty)));
                    int g=clip(Math.round(interpolate(1,x0,x1,y0,y1,tx,ty)));
                    int b=clip(Math.round(interpolate(2,x0,x1,y0,y1,tx,ty)));
                    p=0xff000000|(r<<16)|(g<<8)|b;
                }
                int r=adjust((p>>>16)&255, interpolate(0,x0,x1,y0,y1,tx,ty),contrast,brightness);
                int g=adjust((p>>>8)&255, interpolate(1,x0,x1,y0,y1,tx,ty),contrast,brightness);
                int b=adjust(p&255, interpolate(2,x0,x1,y0,y1,tx,ty),contrast,brightness);
                if(gray) r=g=b=(77*r+150*g+29*b)>>8;
                row[x]=(p&0xff000000)|(r<<16)|(g<<8)|b;
            }
        }

        public void fillRow(int[] row,int y,int width,int height) {
            float fy=Math.max(0,Math.min(ny-1,((y+.5f)*ny/height)-.5f));
            int y0=(int)fy,y1=Math.min(ny-1,y0+1);
            for(int x=0;x<width;x++) {
                if((row[x]>>>24)>=250) continue;
                float fx=Math.max(0,Math.min(nx-1,((x+.5f)*nx/width)-.5f));
                int x0=(int)fx,x1=Math.min(nx-1,x0+1);
                int p=0xff000000;
                for(int c=0;c<3;c++) p|=clip(Math.round(interpolate(c,x0,x1,y0,y1,fx-x0,fy-y0)))<<(16-8*c);
                row[x]=p;
            }
        }

        private float interpolate(int c,int x0,int x1,int y0,int y1,float tx,float ty) {
            return lerp(lerp(white[c][y0*nx+x0],white[c][y0*nx+x1],tx),
                        lerp(white[c][y1*nx+x0],white[c][y1*nx+x1],tx),ty);
        }
    }
}
