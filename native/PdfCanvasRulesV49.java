/** Geometry in displayed-page coordinates, top-left origin, clockwise angle. */
public final class PdfCanvasRulesV49 {
    private PdfCanvasRulesV49(){}
    public static double angle(Object v) {
        double n=v instanceof Number?((Number)v).doubleValue():0;
        if(!Double.isFinite(n))throw new IllegalArgumentException("Invalid angle");
        return ((n%360)+360)%360;
    }
    /** center x/y, fit factor, rotated width/height. */
    public static float[] pose(float w,float h,float x,float y,float ew,float eh,double angle){
        if(!Float.isFinite(w)||!Float.isFinite(h)||!Float.isFinite(x)||!Float.isFinite(y)||
           !Float.isFinite(ew)||!Float.isFinite(eh)||w<=0||h<=0||ew<=0||eh<=0)
            throw new IllegalArgumentException("Invalid canvas geometry");
        double r=Math.toRadians(angle),c=Math.abs(Math.cos(r)),s=Math.abs(Math.sin(r));
        double bw=ew*c+eh*s,bh=ew*s+eh*c;
        float fit=(float)Math.min(1,Math.min(w/bw,h/bh));
        float a=(float)(bw*fit),b=(float)(bh*fit);
        return new float[]{Math.max(0,Math.min(x,w-a))+a/2,Math.max(0,Math.min(y,h-b))+b/2,fit,a,b};
    }
    public static float[] rectangle(float w,float h,Object x,Object y,Object rw,Object rh){
        float l=(float)PdfCanvasRulesV48.fraction(x,0)*w,t=(float)PdfCanvasRulesV48.fraction(y,0)*h;
        float a=(float)PdfCanvasRulesV48.fraction(rw,0)*w,b=(float)PdfCanvasRulesV48.fraction(rh,0)*h;
        if(a<=0||b<=0||l+a>w+.01f||t+b>h+.01f)throw new IllegalArgumentException("Invalid region");
        return new float[]{l,t,a,b};
    }
}
