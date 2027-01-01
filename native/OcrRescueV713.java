/** Bounded working raster for the empty-primary OCR recovery route.
 * Dimensions and coordinate mapping are independent of Android; the source
 * image, display filters and reliable native PDF/ML Kit text stay unchanged. */
public final class OcrRescueV713 {
    private OcrRescueV713() {}
    public static final long WORKER_LIMIT=7000000L, TARGET_PIXELS=6500000L;
    /** A conservative additional-memory allowance, not a measured native peak.
     * Reserve headroom for bitmap, serialization, planner and concurrent work. */
    public static long pixelBudget(long heapAvailable) {
        return Math.max(0, Math.min(TARGET_PIXELS,heapAvailable/16));
    }
    public static int[] dimensions(int width,int height,long budget) {
        if(width<80||height<80||budget<6400)return null;
        long pixels=(long)width*height;
        if(pixels<=WORKER_LIMIT)return null; // never change the normal route
        budget=Math.min(budget,TARGET_PIXELS);
        double scale=Math.min(Math.sqrt((double)budget/pixels),4096.0/Math.max(width,height));
        if(!Double.isFinite(scale)||scale<.25)return null;
        int w=(int)Math.floor(width*scale),h=(int)Math.floor(height*scale);
        if(w<80||h<80||(long)w*h>budget||w>width||h>height)return null;
        return new int[]{w,h};
    }
    /** Map a word box from the bounded working raster to original page pixels.
     * Reject invalid or out-of-image geometry rather than fabricate a box. */
    public static double[] project(double x,double y,double w,double h,double size,
                                   int sw,int sh,int width,int height) {
        if(sw<=0||sh<=0||width<sw||height<sh||!Double.isFinite(x+y+w+h+size)||
           x<0||y<0||w<=0||h<=0||size<=0||x+w>sw+1e-6||y+h>sh+1e-6)return null;
        double sx=(double)width/sw,sy=(double)height/sh;
        double left=x*sx,top=y*sy,right=Math.min(width,(x+w)*sx),bottom=Math.min(height,(y+h)*sy);
        if(right<=left||bottom<=top)return null;
        return new double[]{left,top,right-left,bottom-top,size*sy};
    }
}
