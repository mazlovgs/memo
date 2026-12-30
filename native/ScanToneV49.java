/** Local illumination-aware document contrast; bounded row memory, no Android dependency. */
public final class ScanToneV49 {
    private ScanToneV49(){}
    public interface Rows {
        void read(int y,int[] row);
        void write(int y,int[] row);
    }
    static int luma(int p){return (77*((p>>>16)&255)+150*((p>>>8)&255)+29*(p&255))>>8;}
    static int clip(double v){return (int)Math.round(Math.max(0,Math.min(255,v)));}
    public static void enhance(int w,int h,String mode,double contrast,double brightness,Rows rows){
        if(w<1||h<1||w>10000||h>10000)throw new IllegalArgumentException("Invalid image dimensions");
        if(!java.util.Arrays.asList("paper","paper_gray","document","bw","mono","whiteboard").contains(mode))throw new IllegalArgumentException("Invalid filter");
        contrast=Math.max(.6,Math.min(2,contrast)); brightness=Math.max(-.25,Math.min(.25,brightness));
        int radius=Math.max(6,Math.min(36,Math.max(w,h)/90));
        int cap=Math.min(h,2*radius+1);
        int[][] ring=new int[cap][w]; int[] sums=new int[w],out=new int[w];
        int loaded=-1, first=0;
        for(int y=0;y<h;y++){
            int lower=Math.max(0,y-radius),upper=Math.min(h-1,y+radius);
            while(first<lower){int[] row=ring[first%cap];for(int x=0;x<w;x++)sums[x]-=luma(row[x]);first++;}
            while(loaded<upper){loaded++;int[] row=ring[loaded%cap];rows.read(loaded,row);for(int x=0;x<w;x++)sums[x]+=luma(row[x]);}
            int[] row=ring[y%cap];
            int topCount=upper-lower+1, left=0,right=Math.min(w-1,radius);long total=0;
            for(int x=left;x<=right;x++)total+=sums[x];
            for(int x=0;x<w;x++){
                int l=Math.max(0,x-radius),r=Math.min(w-1,x+radius);
                while(left<l)total-=sums[left++];
                while(right<r)total+=sums[++right];
                int p=row[x],v=luma(p),red=(p>>>16)&255,green=(p>>>8)&255,blue=p&255;
                int chroma=Math.max(red,Math.max(green,blue))-Math.min(red,Math.min(green,blue));
                double mean=(double)total/(topCount*(r-l+1));
                // The paper model has corrected illumination already. Use a
                // local reference to retain low-contrast strokes in shadow.
                double bg=Math.min(253,Math.max(192,mean+6));
                double gap=Math.max(0,bg-v);
                double ink=Math.max(0,gap-5);
                double target;
                if("bw".equals(mode)){
                    double threshold=19+(1-contrast)*20+brightness*90;
                    target=(v<100||((gap>Math.max(7,threshold))&&v<237))?0:255;
                }else {
                    double strength="whiteboard".equals(mode)?4.2:"paper".equals(mode)?3.0:"paper_gray".equals(mode)?2.65:"mono".equals(mode)?6.2:4.7;
                    target=255-strength*ink;
                    // Preserve true dark content, even inside solid glyphs or graphics.
                    if(v<125)target=Math.min(target,v*.88);
                    if("paper".equals(mode)||"whiteboard".equals(mode)){
                        double protect=Math.min(1,Math.max(0,(chroma-20)/45.0));
                        target=target*(1-protect)+v*protect;
                    }
                    target=(target-128)*contrast+128+brightness*255;
                }
                int t=clip(target);
                if("paper".equals(mode)||"whiteboard".equals(mode)){
                    int d=t-v;out[x]=(p&0xff000000)|(clip(red+d)<<16)|(clip(green+d)<<8)|clip(blue+d);
                }else out[x]=(p&0xff000000)|(t<<16)|(t<<8)|t;
            }
            rows.write(y,out);
        }
    }
}
