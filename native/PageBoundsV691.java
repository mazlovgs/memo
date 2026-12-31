import java.util.*;

/** Detect a uniform neutral dark frame around an otherwise light document.
 * Fail closed on ambiguous pages, photographs and any frame containing text.
 * Coordinates are in the same raster as the supplied text. */
public final class PageBoundsV691 {
    private PageBoundsV691(){}
    public static final class Bounds {
        public final int left,top,right,bottom;
        Bounds(int l,int t,int r,int b){left=l;top=t;right=r;bottom=b;}
        public int width(){return right-left;}
        public int height(){return bottom-top;}
        public List<OfficeDocuments.PositionedText> translate(List<OfficeDocuments.PositionedText> input){
            List<OfficeDocuments.PositionedText> out=new ArrayList<>(input.size());
            for(var a:input)out.add(new OfficeDocuments.PositionedText(a.text,a.x-left,a.y-top,a.w,a.h,a.size,a.family,a.bold,a.italic));
            return out;
        }
    }
    private static int lum(int p){return (30*((p>>>16)&255)+59*((p>>>8)&255)+11*(p&255))/100;}
    private static int spread(int p){int r=(p>>>16)&255,g=(p>>>8)&255,b=p&255;return Math.max(r,Math.max(g,b))-Math.min(r,Math.min(g,b));}
    private static int median(int[] p,int w,int h,boolean row,int index){
        int n=row?w:h;int[] values=new int[41];
        for(int i=0;i<values.length;i++){int j=(int)((.15+.70*i/(values.length-1))* (n-1));values[i]=lum(p[row?index*w+j:j*w+index]);}
        Arrays.sort(values);return values[values.length/2];
    }
    private static boolean frameLine(int[] p,int w,int h,boolean row,int index,int gray){
        int n=row?w:h,good=0;
        for(int i=0;i<61;i++){int j=(int)((.15+.70*i/60.0)*(n-1));int v=p[row?index*w+j:j*w+index];if(spread(v)<=24&&Math.abs(lum(v)-gray)<=22)good++;}
        return good>=55;
    }
    private static int depth(int[] p,int w,int h,boolean row,boolean reverse,int gray){
        int n=row?h:w,limit=(int)(n*.20);
        for(int k=0;k<limit;k++){
            int i=reverse?n-1-k:k;
            if(!frameLine(p,w,h,row,i,gray)){
                // Reject a single non-frame line caused by a JPEG seam.
                int next=reverse?i-2:i+2;if(next>=0&&next<n&&!frameLine(p,w,h,row,next,gray))return k;
            }
        }return -1;
    }
    public static Bounds detect(int[] p,int w,int h,List<OfficeDocuments.PositionedText> text){
        if(w<160||h<160||p.length!=(long)w*h||text.size()<6)return null;
        int gray=median(p,w,h,true,Math.max(1,h/100));
        if(gray<24||gray>160)return null;
        if(!frameLine(p,w,h,true,0,gray)||!frameLine(p,w,h,true,h-1,gray)||!frameLine(p,w,h,false,0,gray)||!frameLine(p,w,h,false,w-1,gray))return null;
        int l=depth(p,w,h,false,false,gray),r=depth(p,w,h,false,true,gray),t=depth(p,w,h,true,false,gray),b=depth(p,w,h,true,true,gray);
        if(l<Math.max(3,w/100)||r<Math.max(3,w/100)||t<Math.max(3,h/100)||b<Math.max(3,h/100)||w-l-r<w*.70||h-t-b<h*.70)return null;
        var bounds=new Bounds(l,t,w-r,h-b);
        // Both horizontal and vertical interior borders must look like paper,
        // not an image or a dark graphic. Require a clear tone separation.
        int il=l+Math.max(2,w/100),ir=w-r-Math.max(2,w/100)-1,it=t+Math.max(2,h/100),ib=h-b-Math.max(2,h/100)-1;
        if(median(p,w,h,true,it)<gray+40||median(p,w,h,true,ib)<gray+40||median(p,w,h,false,il)<gray+40||median(p,w,h,false,ir)<gray+40)return null;
        for(var a:text)if(a.x<l||a.y<t||a.x+a.w>w-r||a.y+a.h>h-b)return null;
        return bounds;
    }
}
