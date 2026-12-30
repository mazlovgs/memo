/** Shared export geometry, independent of Android so CI can verify bounds. */
public final class WorkbenchRulesV680 {
    private WorkbenchRulesV680() {}
    public static int tileCount(double available,double extent,double gap) {
        if(!Double.isFinite(available)||!Double.isFinite(extent)||!Double.isFinite(gap)||available<=0||extent<=0||gap<0) throw new IllegalArgumentException("Invalid tile geometry");
        return Math.max(1,Math.min(12,(int)Math.floor(available/(extent+gap))));
    }
    public static int[] percentSize(int width,int height,int percent,boolean upscale) {
        if(width<1||height<1||percent<10||percent>200) throw new IllegalArgumentException("Invalid image dimensions");
        double scale=Math.min(percent/100.0,4096.0/Math.max(width,height));
        if(!upscale)scale=Math.min(1,scale);
        return new int[]{Math.max(1,(int)Math.round(width*scale)),Math.max(1,(int)Math.round(height*scale))};
    }
}
