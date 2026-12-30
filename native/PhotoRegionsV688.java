import java.util.*;
/** Conservative raster region proposal. Text boxes exclude any overlapping
 * media candidate, so a recognized line is never also printed in a photo. */
public final class PhotoRegionsV688 {
    private PhotoRegionsV688(){}
    static boolean overlaps(TospikDocumentV688.Box a,TospikDocumentV688.Box b){return a.x<b.x+b.width&&b.x<a.x+a.width&&a.y<b.y+b.height&&b.y<a.y+a.height;}
    public static List<TospikDocumentV688.Box> detect(int[] p,int w,int h,List<TospikDocumentV688.Text> text){
        if(w<80||h<80||p.length!=(long)w*h)return Collections.emptyList();
        int step=Math.max(12,Math.max(w,h)/72),cols=(w+step-1)/step,rows=(h+step-1)/step;
        boolean[][] active=new boolean[rows][cols],seen=new boolean[rows][cols];
        for(int y=0;y<rows;y++)for(int x=0;x<cols;x++){
            int l=x*step,t=y*step,r=Math.min(w,l+step),b=Math.min(h,t+step),samples=0,ink=0,chroma=0;double sum=0,sq=0;
            var box=new TospikDocumentV688.Box(l,t,r-l,b-t);boolean blocked=false;for(var q:text)if(overlaps(box,q.box)){blocked=true;break;}if(blocked)continue;
            for(int j=t;j<b;j+=3)for(int k=l;k<r;k+=3){int v=p[j*w+k],red=(v>>16)&255,g=(v>>8)&255,blue=v&255;double gray=(red*30+g*59+blue*11)/100.0;sum+=gray;sq+=gray*gray;samples++;if(gray<230)ink++;if(Math.max(red,Math.max(g,blue))-Math.min(red,Math.min(g,blue))>22)chroma++;}
            double mean=sum/Math.max(1,samples),sd=Math.sqrt(Math.max(0,sq/Math.max(1,samples)-mean*mean));active[y][x]=samples>0&&(chroma>samples*.2||ink>samples*.38&&sd>18||ink>samples*.85&&mean<225);
        }
        List<TospikDocumentV688.Box> out=new ArrayList<>();
        for(int y=0;y<rows;y++)for(int x=0;x<cols;x++)if(active[y][x]&&!seen[y][x]){
            int l=x,r=x,t=y,b=y,count=0;ArrayDeque<Integer> q=new ArrayDeque<>();q.add(y*cols+x);seen[y][x]=true;
            while(!q.isEmpty()){int v=q.remove(),xx=v%cols,yy=v/cols;count++;l=Math.min(l,xx);r=Math.max(r,xx);t=Math.min(t,yy);b=Math.max(b,yy);for(int[] d:new int[][]{{1,0},{-1,0},{0,1},{0,-1}}){int nx=xx+d[0],ny=yy+d[1];if(nx>=0&&nx<cols&&ny>=0&&ny<rows&&active[ny][nx]&&!seen[ny][nx]){seen[ny][nx]=true;q.add(ny*cols+nx);}}}
            if(count<4||r-l<1||b-t<1||count<(r-l+1)*(b-t+1)*.36)continue;
            var box=new TospikDocumentV688.Box(l*step,t*step,Math.min(w,(r+1)*step)-l*step,Math.min(h,(b+1)*step)-t*step);
            boolean blocked=false;for(var a:text)if(overlaps(box,a.box)){blocked=true;break;}if(!blocked&&box.width*box.height>=w*h*.0015&&box.width*box.height<w*h*.92)out.add(box);
        }
        out.sort(Comparator.comparingDouble(a->-a.width*a.height));return out.size()>40?new ArrayList<>(out.subList(0,40)):out;
    }
    public static String ink(int[] p,int w,int h,TospikDocumentV688.Box b){
        int l=Math.max(0,(int)b.x),r=Math.min(w,(int)Math.ceil(b.x+b.width)),t=Math.max(0,(int)b.y),bottom=Math.min(h,(int)Math.ceil(b.y+b.height));if(r<=l||bottom<=t)return "000000";
        // Estimate background from the perimeter and choose the strongest contrasting pixels.
        int[] hist=new int[4096];int best=0;for(int y=t;y<bottom;y+=2)for(int x=l;x<r;x+=2)if(x-l<=2||r-x<=3||y-t<=2||bottom-y<=3){int v=p[y*w+x],k=((v>>20)&15)*256+((v>>12)&15)*16+((v>>4)&15);if(++hist[k]>hist[best])best=k;}
        int br=(best>>8)*17,bg=((best>>4)&15)*17,bb=(best&15)*17;long sr=0,sg=0,sb=0,n=0;double max=0;
        for(int y=t;y<bottom;y+=2)for(int x=l;x<r;x+=2){int v=p[y*w+x],red=(v>>16)&255,g=(v>>8)&255,blue=v&255;max=Math.max(max,Math.abs(red-br)+Math.abs(g-bg)+Math.abs(blue-bb));}
        if(max<55)return "000000";for(int y=t;y<bottom;y+=2)for(int x=l;x<r;x+=2){int v=p[y*w+x],red=(v>>16)&255,g=(v>>8)&255,blue=v&255;double c=Math.abs(red-br)+Math.abs(g-bg)+Math.abs(blue-bb);if(c>=max*.78){sr+=red;sg+=g;sb+=blue;n++;}}
        return n==0?"000000":String.format(Locale.ROOT,"%02X%02X%02X",sr/n,sg/n,sb/n);
    }
}
