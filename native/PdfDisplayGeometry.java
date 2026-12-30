/** Visual PDF coordinates, independent of Android. x right, y up, before page rotation. */
public final class PdfDisplayGeometry {
    private PdfDisplayGeometry() {}
    public static int rotation(int value) {
        int r = Math.floorMod(value, 360);
        if (r % 90 != 0) throw new IllegalArgumentException("Geçersiz sayfa yönü.");
        return r;
    }
    public static float[] matrix(float x,float y,float w,float h,int degrees) {
        if(!(Float.isFinite(x)&&Float.isFinite(y)&&Float.isFinite(w)&&Float.isFinite(h)&&w>0&&h>0))
            throw new IllegalArgumentException("Geçersiz sayfa boyutu.");
        switch(rotation(degrees)) {
            case 90: return new float[]{0,1,-1,0,x+w,y};
            case 180: return new float[]{-1,0,0,-1,x+w,y+h};
            case 270: return new float[]{0,-1,1,0,x,y+h};
            default: return new float[]{1,0,0,1,x,y};
        }
    }
    public static float[] crop(float x,float y,float w,float h,int degrees,
                               float left,float top,float right,float bottom) {
        matrix(x,y,w,h,degrees);
        for(float m:new float[]{left,top,right,bottom})
            if(!Float.isFinite(m)||m<0||m>45)throw new IllegalArgumentException("Kenar yüzdesi 0–45 olmalı.");
        float l=left,t=top,r=right,b=bottom;
        switch(rotation(degrees)) {
            case 90: l=top;t=right;r=bottom;b=left;break;
            case 180:l=right;t=bottom;r=left;b=top;break;
            case 270:l=bottom;t=left;r=top;b=right;break;
        }
        return new float[]{x+w*l/100,y+h*b/100,w*(100-l-r)/100,h*(100-t-b)/100};
    }
    /** PDF annotation rectangle to displayed page normalized top-left bounds. */
    public static float[] normalizedWidgetV683(float x,float y,float w,float h,int degrees,float l,float b,float r,float t){
        if(w<=0||h<=0||r<=l||t<=b)return null;
        float u0=(l-x)/w,u1=(r-x)/w,v0=(b-y)/h,v1=(t-y)/h;
        if(!Float.isFinite(u0+u1+v0+v1))return null;
        float a,c,d,e;
        switch(rotation(degrees)){
            case 90:a=v0;c=u0;d=v1;e=u1;break;
            case 180:a=1-u1;c=v0;d=1-u0;e=v1;break;
            case 270:a=1-v1;c=1-u1;d=1-v0;e=1-u0;break;
            default:a=u0;c=1-v1;d=u1;e=1-v0;
        }
        a=Math.max(0,a);c=Math.max(0,c);d=Math.min(1,d);e=Math.min(1,e);
        return d>a&&e>c?new float[]{a,c,d-a,e-c}:null;
    }
    public static float anchor(float available,float extent,int alignment,float padding) {
        if(alignment==0)return padding;
        if(alignment==2)return available-padding-extent;
        return (available-extent)/2;
    }
}
