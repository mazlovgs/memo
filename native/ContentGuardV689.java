import java.util.*;
/** Loss-limited conversion: only flat-background glyph boxes are replaced.
 * All other pixels remain in a raster layer; coherent photo regions are emitted
 * as independent pictures. Never used for security redaction. */
public final class ContentGuardV689 {
    private ContentGuardV689(){}
    public static final class Result {
        public final List<TospikDocumentV688.Text> editable;
        public final List<TospikDocumentV688.Box> pictures, residual;
        public final int[] pixels;
        public final int retained;
        Result(List<TospikDocumentV688.Text> e,List<TospikDocumentV688.Box> p,List<TospikDocumentV688.Box> r,int[] a,int n){editable=e;pictures=p;residual=r;pixels=a;retained=n;}
    }
    private static int dist(int x,int y){return Math.max(Math.abs(((x>>16)&255)-((y>>16)&255)),Math.max(Math.abs(((x>>8)&255)-((y>>8)&255)),Math.abs((x&255)-(y&255))));}
    private static int lum(int p){return (((p>>16)&255)*30+((p>>8)&255)*59+(p&255)*11)/100;}
    private static int color(int p){return p|0xff000000;}
    private static int at(int[] p,int w,int x,int y){return color(p[y*w+x]);}
    private static boolean intersects(TospikDocumentV688.Box a,TospikDocumentV688.Box b){return PhotoRegionsV688.overlaps(a,b);}
    private static int left(TospikDocumentV688.Box b){return (int)Math.floor(b.x);}
    private static int top(TospikDocumentV688.Box b){return (int)Math.floor(b.y);}
    private static int right(TospikDocumentV688.Box b){return (int)Math.ceil(b.x+b.width);}
    private static int bottom(TospikDocumentV688.Box b){return (int)Math.ceil(b.y+b.height);}
    /** Returns flat background or null; no inpainting of photos, logos, lines
     * or complex patterns. Inspect a ring outside the OCR region. */
    private static Integer background(int[] p,int w,int h,TospikDocumentV688.Box b){
        int l=left(b),r=right(b),t=top(b),d=bottom(b);
        if(l<2||t<2||r>w-2||d>h-2||r-l<4||d-t<4)return null;
        int[] hist=new int[4096];int best=0,n=0;
        for(int y=t-2;y<=d+1;y++)for(int x=l-2;x<=r+1;x++){
            if(x>=l&&x<r&&y>=t&&y<d)continue;
            int v=at(p,w,x,y),k=((v>>20)&15)*256+((v>>12)&15)*16+((v>>4)&15);if(++hist[k]>hist[best])best=k;n++;
        }
        int approx=0xff000000|((best>>8)*17<<16)|(((best>>4)&15)*17<<8)|((best&15)*17);
        long sr=0,sg=0,sb=0;int good=0;
        for(int y=t-2;y<=d+1;y++)for(int x=l-2;x<=r+1;x++){
            if(x>=l&&x<r&&y>=t&&y<d)continue;
            int v=at(p,w,x,y);if(dist(v,approx)<=24){good++;sr+=(v>>16)&255;sg+=(v>>8)&255;sb+=v&255;}
        }
        if(good<n*.93||good==0)return null;
        int bg=0xff000000|((int)(sr/good)<<16)|((int)(sg/good)<<8)|(int)(sb/good);
        int area=(r-l)*(d-t),foreground=0,light=0,dark=0,edges=0,edgeInk=0;int[] hues=new int[64];
        for(int y=t;y<d;y++)for(int x=l;x<r;x++){
            int v=at(p,w,x,y);if(dist(v,bg)>34){
                foreground++;if(lum(v)>lum(bg)+22)light++;if(lum(v)<lum(bg)-22)dark++;
                hues[((v>>22)&3)*16+((v>>14)&3)*4+((v>>6)&3)]++;
                if(x==l||x==r-1||y==t||y==d-1)edgeInk++;
            }
            if(x>l&&dist(v,at(p,w,x-1,y))>48)edges++;
        }
        if(foreground<Math.max(3,area*.018)||foreground>area*.60||Math.max(light,dark)<foreground*.64||edges<Math.max(2,foreground*.07)||edgeInk>(2*(r-l+d-t))*.48)return null;
        int dominant=0;for(int a:hues)dominant=Math.max(a,dominant);
        if(dominant<foreground*.25)return null;
        // A ruled line across most of a box is not a glyph mask.
        for(int y=t;y<d;y++){int run=0;for(int x=l;x<r;x++){if(dist(at(p,w,x,y),bg)>45){if(++run>(r-l)*.86&&r-l>20)return null;}else run=0;}}
        return bg;
    }
    private static double coverage(TospikDocumentV688.Box b,TospikDocumentV688.Box a){double x=Math.max(0,Math.min(b.x+b.width,a.x+a.width)-Math.max(b.x,a.x)),y=Math.max(0,Math.min(b.y+b.height,a.y+a.height)-Math.max(b.y,a.y));return x*y/(b.width*b.height);}
    private static boolean bold(int[] p,int w,TospikDocumentV688.Box b,int bg){
        int l=left(b),r=right(b),t=top(b),d=bottom(b),fg=0,runs=0,total=0;
        for(int y=t;y<d;y++){int run=0;for(int x=l;x<r;x++){if(dist(at(p,w,x,y),bg)>55){fg++;run++;}else if(run>0){total+=run;runs++;run=0;}}if(run>0){total+=run;runs++;}}
        return runs>0&&fg>(r-l)*(d-t)*.22&&(double)total/runs>Math.max(1.7,(d-t)*.12);
    }
    private static void paint(int[] p,int w,TospikDocumentV688.Box b,int c){for(int y=top(b);y<bottom(b);y++)Arrays.fill(p,y*w+left(b),y*w+right(b),c);}
    /** Candidates are detected BEFORE masks. A photo is never rejected simply
     * because OCR detected words on a product label or in a logo. */
    public static Result analyze(int[] original,int w,int h,List<TospikDocumentV688.Text> text){
        if(w<=0||h<=0||original.length!=(long)w*h||original.length>12_000_000)throw new IllegalArgumentException("Invalid raster");
        int[] masked=original.clone();
        List<TospikDocumentV688.Box> proposals=PhotoRegionsV688.detect(original,w,h,Collections.emptyList()),photos=new ArrayList<>();
        List<TospikDocumentV688.Text> editable=new ArrayList<>();
        for(var t:text){
            boolean protectedRegion=false;
            for(var photo:proposals)if(photo.width*photo.height>t.box.width*t.box.height*6&&coverage(t.box,photo)>.25&&photo.height>t.box.height*2.7&&photo.width>t.box.width*.8){protectedRegion=true;break;}
            // Real PDF text is also subject to a visual mask safety check.
            boolean overlaps=false;for(var q:text)if(q!=t&&coverage(t.box,q.box)>.16){overlaps=true;break;}
            Integer bg=protectedRegion||overlaps?null:background(original,w,h,t.box);
            if(bg==null)continue;
            String ink=PhotoRegionsV688.ink(original,w,h,t.box);
            boolean bold=t.bold||(t.source==TospikDocumentV688.Source.OCR&&bold(original,w,t.box,bg));
            editable.add(new TospikDocumentV688.Text(t.id,t.value,t.box,t.font,t.size,ink,bold,t.italic,t.underline,t.alignment,t.confidence,t.source,t.engine,t.order));
            paint(masked,w,t.box,bg);
        }
        return partition(masked,w,h,proposals,editable,text.size()-editable.size());
    }
    static Result partition(int[] masked,int w,int h,List<TospikDocumentV688.Box> proposals,List<TospikDocumentV688.Text> editable,int retained){
        List<TospikDocumentV688.Box> photos=new ArrayList<>();
        // Keep coherent regions whole when they contain substantial non-text
        // content. The canvas outside these regions is exported as residual tiles.
        for(var b:proposals){
            boolean overlap=false;for(var a:photos)if(intersects(a,b)){overlap=true;break;}
            if(!overlap&&b.width*b.height>=w*h*.004&&photos.size()<35)photos.add(b);
        }
        List<TospikDocumentV688.Box> residual=new ArrayList<>();
        // Rectangular partition: exact pixel coverage, no guessed deletion.
        // Cut along picture edges; cap fragmentation by using one masked backdrop
        // if the number of rectangles would be excessive.
        TreeSet<Integer> xs=new TreeSet<>(),ys=new TreeSet<>();xs.add(0);xs.add(w);ys.add(0);ys.add(h);
        for(var b:photos){xs.add(left(b));xs.add(right(b));ys.add(top(b));ys.add(bottom(b));}
        Integer[] xx=xs.toArray(new Integer[0]),yy=ys.toArray(new Integer[0]);
        if((long)(xx.length-1)*(yy.length-1)>180){photos.clear();xx=new Integer[]{0,w};yy=new Integer[]{0,h};}
        for(int j=0;j<yy.length-1;j++){
            int start=-1;
            for(int i=0;i<xx.length-1;i++){
                var cell=new TospikDocumentV688.Box(xx[i],yy[j],xx[i+1]-xx[i],yy[j+1]-yy[j]);
                boolean covered=false;for(var b:photos)if(intersects(cell,b)){covered=true;break;}
                if(!covered&&start<0)start=i;
                if((covered||i==xx.length-2)&&start>=0){
                    int end=covered?i:i+1;
                    var box=new TospikDocumentV688.Box(xx[start],yy[j],xx[end]-xx[start],yy[j+1]-yy[j]);
                    // Only exactly white pixels may be omitted; all other source
                    // content is preserved even if the classifier missed it.
                    boolean nonwhite=false;outer:for(int y=top(box);y<bottom(box);y++)for(int x=left(box);x<right(box);x++)if(color(masked[y*w+x])!=0xffffffff){nonwhite=true;break outer;}
                    if(nonwhite)residual.add(box);start=-1;
                }
            }
        }
        return new Result(editable,photos,residual,masked,retained);
    }
}
