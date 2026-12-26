/** Pure geometry shared by preview/export. Coordinates start at the display top-left. */
public final class PdfCanvasRulesV48 {
    private PdfCanvasRulesV48(){}
    public static double fraction(Object v,double fallback){
        double n=v instanceof Number?((Number)v).doubleValue():fallback;
        if(!Double.isFinite(n)||n<0||n>1)throw new IllegalArgumentException("Invalid canvas coordinate");
        return n;
    }
    public static float[] place(float w,float h,float x,float y,float ew,float eh){
        if(!Float.isFinite(w)||!Float.isFinite(h)||!Float.isFinite(x)||!Float.isFinite(y)||
            !Float.isFinite(ew)||!Float.isFinite(eh)||w<=0||h<=0||ew<=0||eh<=0||
            ew>w+.01f||eh>h+.01f)throw new IllegalArgumentException("İçerik sayfaya sığmıyor.");
        return new float[]{Math.max(0,Math.min(x,w-ew)),Math.max(0,Math.min(y,h-eh))};
    }
    public static float[] imageSize(float w,float h,float fraction,float ratio){
        if(!Float.isFinite(ratio)||ratio<=0||fraction<=0||fraction>1)
            throw new IllegalArgumentException("Invalid image size");
        float width=Math.min(w*fraction,h*ratio);
        return new float[]{width,width/ratio};
    }
}
