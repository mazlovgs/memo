import java.util.*;
/** Mask only glyph pixels on locally smooth backgrounds. Unsafe regions remain
 * pixel-identical and are counted, not silently reported as editable. */
public final class ContentGuardV690 {
    private ContentGuardV690(){}
    public enum Status { EDITABLE, DUPLICATE, OVERLAP, BOUNDS, PROTECTED_PHOTO, BACKGROUND_TEXTURE, FOREGROUND, RULE }
    public static final class Analysis {
        public final ContentGuardV689.Result result;
        public final Map<String,Status> status;
        public final Map<Status,Integer> counts;
        public final int editableWords, retainedWords;
        Analysis(ContentGuardV689.Result r,Map<String,Status> s,int e,int k){
            result=r;status=Collections.unmodifiableMap(s);Map<Status,Integer> c=new EnumMap<>(Status.class);
            for(Status v:s.values())c.merge(v,1,Integer::sum);counts=Collections.unmodifiableMap(c);editableWords=e;retainedWords=k;
        }
    }
    private static final int[] CHANNELS={16,8,0};
    private static int ch(int p,int s){return (p>>s)&255;}
    private static int dist(int a,int b){return Math.max(Math.abs(ch(a,16)-ch(b,16)),Math.max(Math.abs(ch(a,8)-ch(b,8)),Math.abs(ch(a,0)-ch(b,0))));}
    private static int lum(int p){return (30*ch(p,16)+59*ch(p,8)+11*ch(p,0))/100;}
    private static int mix(int a,int b,double t){t=Math.max(0,Math.min(1,t));return 0xff000000|((int)Math.round(ch(a,16)+(ch(b,16)-ch(a,16))*t)<<16)|((int)Math.round(ch(a,8)+(ch(b,8)-ch(a,8))*t)<<8)|(int)Math.round(ch(a,0)+(ch(b,0)-ch(a,0))*t);}
    private static int median(int[] data,int n){int p=0xff000000;int[] tmp=new int[n];for(int s:CHANNELS){for(int i=0;i<n;i++)tmp[i]=ch(data[i],s);Arrays.sort(tmp);p|=tmp[n/2]<<s;}return p;}
    private static double cover(TospikDocumentV688.Box a,TospikDocumentV688.Box b){return Math.max(0,Math.min(a.x+a.width,b.x+b.width)-Math.max(a.x,b.x))*Math.max(0,Math.min(a.y+a.height,b.y+b.height)-Math.max(a.y,b.y))/(a.width*a.height);}
    private static int words(String s){return s.isBlank()?0:s.trim().split("\\s+").length;}
    private static String norm(String s){return s.toLowerCase(Locale.ROOT).replaceAll("[^\\p{L}\\p{N}]","");}
    private static final class Attempt {Status status;int ink;boolean bold;Attempt(Status s){status=s;}}
    private static Attempt mask(int[] original,int[] masked,int w,int h,TospikDocumentV688.Box b,boolean photo,boolean allowHalo){
        int l=(int)Math.floor(b.x),t=(int)Math.floor(b.y),r=(int)Math.ceil(b.x+b.width),d=(int)Math.ceil(b.y+b.height);
        int bw=r-l,bh=d-t,pad=Math.max(2,Math.min(6,bh/7));
        if(l<pad||t<pad||r>w-pad||d>h-pad||bw<4||bh<4)return new Attempt(Status.BOUNDS);
        // Median at four corners of two external strips. Interpolate glare and
        // paper gradients rather than requiring identical surrounding pixels.
        int[][] samples=new int[4][bw*pad+bh*pad];int[] ns=new int[4];
        for(int y=t-pad;y<d+pad;y++)for(int x=l-pad;x<r+pad;x++){
            if(x>=l&&x<r&&y>=t&&y<d)continue;
            int k=(y<(t+d)/2?0:2)+(x<(l+r)/2?0:1);
            if(ns[k]<samples[k].length)samples[k][ns[k]++]=original[y*w+x];
        }
        int[] corners=new int[4];for(int k=0;k<4;k++){if(ns[k]==0)return new Attempt(Status.BOUNDS);corners[k]=median(samples[k],ns[k]);}
        int good=0,total=0;
        for(int y=t-pad;y<d+pad;y++)for(int x=l-pad;x<r+pad;x++){
            if(x>=l&&x<r&&y>=t&&y<d)continue;
            int bg=background(corners,x,y,l,t,bw,bh);total++;if(dist(original[y*w+x],bg)<=25)good++;
        }
        if(good<total*(photo?.92:.78))return new Attempt(photo?Status.PROTECTED_PHOTO:Status.BACKGROUND_TEXTURE);
        // A small box fully inside a probable photographic region stays raster.
        // Large headings can lie in a falsely expanded color proposal.
        if(photo&&bh<h*.024&&bw<w*.20)return new Attempt(Status.PROTECTED_PHOTO);
        int min=0,max=0,fg=0,runs=0,runPixels=0,edge=0;long ir=0,ig=0,ib=0,nink=0;
        int area=bw*bh;if(area>2_000_000)return new Attempt(Status.FOREGROUND);
        byte[] marked=new byte[area];
        int[] backdrop=new int[area];
        for(int y=t;y<d;y++){
            double f=(y-t)/(double)Math.max(1,bh-1);int left=mix(corners[0],corners[2],f),right=mix(corners[1],corners[3],f);
            for(int x=l;x<r;x++)backdrop[(y-t)*bw+x-l]=mix(left,right,(x-l)/(double)Math.max(1,bw-1));
        }
        for(int y=t;y<d;y++){
            int run=0;
            for(int x=l;x<r;x++){
                int v=original[y*w+x],bg=backdrop[(y-t)*bw+x-l],delta=lum(v)-lum(bg),difference=dist(v,bg);
                if(difference>=36&&Math.abs(delta)>=19){fg++;if(delta>0)max++;else min++;marked[(y-t)*bw+x-l]=(byte)(delta>0?1:2);
                    if(x==l||x==r-1||y==t||y==d-1)edge++;
                    if(++run>bw*.88&&bw>22)return new Attempt(Status.RULE);
                }else if(run>0){runs++;runPixels+=run;run=0;}
            }
            if(run>0){runs++;runPixels+=run;}
        }
        if(fg<Math.max(3,area*.018)||fg>area*.68||Math.max(min,max)<fg*.80||edge>2*(bw+bh)*.72)return new Attempt(Status.FOREGROUND);
        int polarity=max>min?1:2;
        // Connected weak ink (anti-aliasing and faint glyph edges) is removed
        // only if connected to a strong glyph seed. Limit the extension to a
        // verified smooth ring, and never extend near another OCR box/photo.
        int halo=allowHalo&&!photo&&good>=total*.90?Math.max(1,Math.min(3,bh/10)):0;
        int cl=l-halo,ct=t-halo,cr=r+halo,cd=d+halo,cw=cr-cl,ch=cd-ct;
        byte[] component=new byte[cw*ch];int[] queue=new int[cw*ch];int head=0,tail=0,seeds=0;
        for(int y=t;y<d;y++)for(int x=l;x<r;x++)if(marked[(y-t)*bw+x-l]==polarity){int i=(y-ct)*cw+x-cl;component[i]=1;queue[tail++]=i;seeds++;}
        int budget=Math.min((int)(cw*ch*.78),seeds*3+Math.max(8,area/12));
        while(head<tail&&tail<=budget){
            int i=queue[head++],x=cl+i%cw,y=ct+i/cw;
            for(int yy=Math.max(ct,y-1);yy<=Math.min(cd-1,y+1);yy++)for(int xx=Math.max(cl,x-1);xx<=Math.min(cr-1,x+1);xx++){
                int next=(yy-ct)*cw+xx-cl;if(component[next]!=0)continue;
                int bg=background(corners,xx,yy,l,t,bw,bh),v=original[yy*w+xx],delta=lum(v)-lum(bg);
                if((polarity==1?delta:-delta)<4||dist(v,bg)<7)continue;
                component[next]=1;queue[tail++]=next;
            }
        }
        boolean safeComponent=tail<=budget;
        for(int y=ct;y<cd;y++)for(int x=cl;x<cr;x++){
            int v=original[y*w+x],bg=background(corners,x,y,l,t,bw,bh),delta=lum(v)-lum(bg);
            boolean clean=safeComponent&&component[(y-ct)*cw+x-cl]==1;
            if(!safeComponent&&x>=l&&x<r&&y>=t&&y<d){
                // Revert to the proven V690 one-pixel neighborhood when a
                // connected weak region would clean too much background.
                if((polarity==1?delta:-delta)<5||dist(v,bg)<9)continue;
                clean=marked[(y-t)*bw+x-l]==polarity;
                if(!clean)for(int yy=Math.max(t,y-1);yy<=Math.min(d-1,y+1)&&!clean;yy++)for(int xx=Math.max(l,x-1);xx<=Math.min(r-1,x+1);xx++)if(marked[(yy-t)*bw+xx-l]==polarity){clean=true;break;}
            }
            if(clean){masked[y*w+x]=bg;if(x>=l&&x<r&&y>=t&&y<d&&Math.abs(delta)>65){ir+=ch(v,16);ig+=ch(v,8);ib+=ch(v,0);nink++;}}
        }
        Attempt ok=new Attempt(Status.EDITABLE);ok.ink=nink==0?(polarity==1?0xffffff:0):(int)(ir/nink)<<16|(int)(ig/nink)<<8|(int)(ib/nink);
        ok.bold=runs>0&&fg>area*.20&&(double)runPixels/runs>Math.max(1.7,bh*.13);return ok;
    }
    private static int background(int[] p,int x,int y,int l,int t,int w,int h){return mix(mix(p[0],p[1],(x-l)/(double)Math.max(1,w-1)),mix(p[2],p[3],(x-l)/(double)Math.max(1,w-1)),(y-t)/(double)Math.max(1,h-1));}
    public static Analysis analyze(int[] original,int w,int h,List<TospikDocumentV688.Text> input){
        if(w<=0||h<=0||original.length!=(long)w*h||original.length>12_000_000)throw new IllegalArgumentException("Invalid raster");
        int[] masked=original.clone();var proposals=PhotoRegionsV688.detect(original,w,h,Collections.emptyList());var edited=new ArrayList<TospikDocumentV688.Text>();
        Map<String,Status> status=new LinkedHashMap<>();List<TospikDocumentV688.Text> unique=new ArrayList<>();
        for(var t:input){
            boolean duplicate=false;for(var q:unique)if(norm(t.value).equals(norm(q.value))&&cover(t.box,q.box)>.68&&cover(q.box,t.box)>.68){duplicate=true;break;}
            if(duplicate)status.put(t.id,Status.DUPLICATE);else unique.add(t);
        }
        int e=0,k=0;
        for(var t:unique){
            boolean overlap=false,photo=false;
            for(var q:unique)if(q!=t&&cover(t.box,q.box)>.28&&cover(q.box,t.box)>.15){overlap=true;break;}
            for(var p:proposals)if(p.width*p.height>t.box.width*t.box.height*6&&cover(t.box,p)>.50&&p.height>t.box.height*2.7&&p.width>t.box.width*.8){photo=true;break;}
            double margin=Math.max(1,Math.min(3,t.box.height/10));
            var expanded=new TospikDocumentV688.Box(Math.max(0,t.box.x-margin),Math.max(0,t.box.y-margin),Math.min(w,t.box.x+t.box.width+margin)-Math.max(0,t.box.x-margin),Math.min(h,t.box.y+t.box.height+margin)-Math.max(0,t.box.y-margin));
            boolean halo=!photo;
            for(var q:unique)if(q!=t&&PhotoRegionsV688.overlaps(expanded,q.box)){halo=false;break;}
            for(var p:proposals)if(p.width*p.height>t.box.width*t.box.height*6&&PhotoRegionsV688.overlaps(expanded,p)){halo=false;break;}
            Attempt a=overlap?new Attempt(Status.OVERLAP):mask(original,masked,w,h,t.box,photo,halo);
            status.put(t.id,a.status);
            if(a.status==Status.EDITABLE){e+=words(t.value);String color=String.format(Locale.ROOT,"%06X",a.ink);
                edited.add(new TospikDocumentV688.Text(t.id,t.value,t.box,t.font,t.size,color,t.bold||a.bold,t.italic,t.underline,t.alignment,t.confidence,t.source,t.engine,t.order));
            }else k+=words(t.value);
        }
        return new Analysis(ContentGuardV689.partition(masked,w,h,proposals,edited,unique.size()-edited.size()),status,e,k);
    }
}
