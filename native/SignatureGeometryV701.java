/** Shared normalized visual placement for scan and PDF signature overlays.
 * x/y represent the available travel of the rotated bounding rectangle.
 * Output is in page coordinates with top-left origin, angle clockwise. */
public final class SignatureGeometryV701 {
    private SignatureGeometryV701() {}
    public static double[] pose(double w,double h,double aspect,double x,double y,double fraction,double angle,double minFraction,double maxFraction,double maxHeight) {
        for(double v:new double[]{w,h,aspect,x,y,fraction,angle,minFraction,maxFraction,maxHeight}) if(!Double.isFinite(v))throw new IllegalArgumentException("Invalid signature geometry");
        if(w<=0||h<=0||aspect<=0||minFraction<=0||maxFraction<minFraction||maxFraction>1||maxHeight<=0||maxHeight>1)throw new IllegalArgumentException("Invalid signature bounds");
        double iw=Math.min(w*clamp(fraction,minFraction,maxFraction),h*aspect*maxHeight),ih=iw/aspect;
        double rad=Math.toRadians(angle%360),c=Math.abs(Math.cos(rad)),s=Math.abs(Math.sin(rad));
        double bw=iw*c+ih*s,bh=iw*s+ih*c;
        double scale=Math.min(1,Math.min(w/bw,h/bh));
        iw*=scale;ih*=scale;bw*=scale;bh*=scale;
        return new double[]{bw/2+clamp(x,0,1)*Math.max(0,w-bw),bh/2+clamp(y,0,1)*Math.max(0,h-bh),iw,ih,bw,bh};
    }
    private static double clamp(double v,double lo,double hi){return Math.max(lo,Math.min(hi,v));}
}
