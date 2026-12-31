import java.util.*;
/** Shared ContentGuard fallback for mixed magazine pages. Reconstruct only
 * verified text cells. Every remaining region is an independent image crop.
 * Never turn a photo into background-colored spreadsheet cells. */
public final class GuardedSheetV692 {
    private static double overlap(TospikDocumentV688.Box a,TospikDocumentV688.Box b){
        return Math.max(0,Math.min(a.x+a.width,b.x+b.width)-Math.max(a.x,b.x))*Math.max(0,Math.min(a.y+a.height,b.y+b.height)-Math.max(a.y,b.y));
    }
    private static int gray(int p){return (30*((p>>>16)&255)+59*((p>>>8)&255)+11*(p&255))/100;}
    private static boolean textured(int[] p,int w,int h,int l,int r){
        if(r-l<w*.14)return false;long sum=0,sq=0,n=0,dark=0;
        for(int y=0;y<h;y+=4)for(int x=l;x<r;x+=4){int v=gray(p[y*w+x]);sum+=v;sq+=(long)v*v;n++;if(v<170)dark++;}
        return n>0&&dark>n*.10&&dark<n*.90&&Math.sqrt(Math.max(0,(double)sq/n-Math.pow((double)sum/n,2)))>35;
    }
    private static String flat(int[] p,int w,int l,int r,int t,int b){
        int[] hist=new int[4096];int best=0,n=0;
        for(int y=t;y<b;y+=2)for(int x=l;x<r;x+=2){int v=p[y*w+x],k=((v>>>20)&15)*256+((v>>>12)&15)*16+((v>>>4)&15);if(++hist[k]>hist[best])best=k;n++;}
        int red=(best>>>8)*17,g=((best>>>4)&15)*17,blue=(best&15)*17;int other=0;
        for(int y=t;y<b;y+=2)for(int x=l;x<r;x+=2){int v=p[y*w+x];if(Math.abs(((v>>>16)&255)-red)+Math.abs(((v>>>8)&255)-g)+Math.abs((v&255)-blue)>85)other++;}
        return n>0&&other<=n*.055&&gray(red<<16|g<<8|blue)>185?String.format(Locale.ROOT,"%02X%02X%02X",red,g,blue):null;
    }
    private static int[] glyph(int[] original,int[] masked,int w,int h,TospikDocumentV688.Text t){
        int l=Math.max(0,(int)t.box.x),r=Math.min(w,(int)Math.ceil(t.box.x+t.box.width)),top=Math.max(0,(int)t.box.y),bottom=Math.min(h,(int)Math.ceil(t.box.y+t.box.height));
        int threshold=Math.max(2,(int)((r-l)*.035)),start=-1,sum=0,bestStart=top,bestEnd=bottom,bestSum=0;
        for(int y=top;y<=bottom;y++){
            int ink=0;if(y<bottom)for(int x=l;x<r;x++)if(gray(original[y*w+x])<145&&Math.abs(gray(original[y*w+x])-gray(masked[y*w+x]))>55)ink++;
            if(ink>=threshold){if(start<0){start=y;sum=0;}sum+=ink;}
            else if(start>=0){if(sum>bestSum){bestStart=start;bestEnd=y;bestSum=sum;}start=-1;}
        }
        return new int[]{bestStart,bestEnd,bestSum,Math.max(1,r-l)};
    }
    public static final class Result{
        public final VisualLayoutV692.Plan plan;public final int editable,retained;
        Result(VisualLayoutV692.Plan plan,int editable,int retained){this.plan=plan;this.editable=editable;this.retained=retained;}
    }
    public static Result detect(int[] p,int w,int h,double pw,double ph,List<OfficeDocuments.PositionedText> words){
        if(w<160||h<160||words.size()<8||words.size()>2000||p.length!=(long)w*h)return null;
        var model=TospikDocumentV688.page("mixed",w,h,words,TospikDocumentV688.Source.LAYOUT_INPUT,"layout");
        var analysis=ContentGuardV690.analyze(p,w,h,model.text);
        List<TospikDocumentV688.Text> eligible=new ArrayList<>(analysis.result.editable);
        // Prefer a recurring large-text alignment rather than per-word columns.
        eligible.removeIf(t->t.box.height<h*.022||t.box.width<w*.10||t.value.codePoints().noneMatch(Character::isLetter));
        if(eligible.size()<4)return null;
        List<TospikDocumentV688.Text> best=List.of();
        for(var a:eligible){
            List<TospikDocumentV688.Text> aligned=new ArrayList<>();
            for(var t:eligible)if(Math.abs(t.box.x-a.box.x)<w*.045)aligned.add(t);
            if(aligned.size()>best.size())best=aligned;
        }
        if(best.size()<4)return null;
        best.sort(Comparator.comparingDouble(t->t.box.y+t.box.height/2));
        int left=Math.max(0,(int)Math.floor(best.stream().mapToDouble(t->t.box.x).min().orElse(0))-1);
        int right=Math.min(w,(int)Math.ceil(best.stream().mapToDouble(t->t.box.x+t.box.width).max().orElse(w))+1);
        if(right-left>w*.75||left<8||right>w-8||!textured(p,w,h,0,left)&&!textured(p,w,h,right,w))return null;
        int[] x={0,left,right,w};
        // Give each editable line its own band. Gaps remain raster, preserving
        // small captions, logos, product labels, and colored rules.
        TreeSet<Integer> edges=new TreeSet<>(List.of(0,h));
        List<TospikDocumentV688.Text> accepted=new ArrayList<>();
        Map<String,int[]> intervals=new HashMap<>();
        Map<String,String> colors=new HashMap<>();
        for(int i=0;i<best.size();i++){
            var t=best.get(i);int[] ink=glyph(p,analysis.result.pixels,w,h,t);
            int glyphHeight=ink[1]-ink[0],padding=Math.max(2,(int)Math.round(glyphHeight*.16));
            int top=Math.max(0,ink[0]-padding),bottom=Math.min(h,ink[1]+padding);
            if(bottom<=top||glyphHeight<t.box.height*.35)continue;
            var cellBox=new TospikDocumentV688.Box(left,top,right-left,bottom-top);
            boolean conflicts=false;for(var q:model.text)if(!q.id.equals(t.id)&&overlap(cellBox,q.box)>.16*q.box.width*q.box.height){conflicts=true;break;}
            if(conflicts)continue;
            // In the cleaned raster the entire proposed cell, not merely the
            // OCR box, must contain a safe light background.
            String fill=flat(analysis.result.pixels,w,left,right,top,bottom);if(fill==null)continue;
            if(!accepted.isEmpty()&&top<intervals.get(accepted.get(accepted.size()-1).id)[1])continue;
            accepted.add(t);intervals.put(t.id,new int[]{top,bottom});colors.put(t.id,fill);edges.add(top);edges.add(bottom);
        }
        if(accepted.size()<4)return null;
        int[] y=edges.stream().mapToInt(Integer::intValue).toArray();boolean[] editable=new boolean[y.length-1];
        List<TableGridV674.Cell> cells=new ArrayList<>();
        for(var t:accepted){int[] range=intervals.get(t.id);int row=Arrays.binarySearch(y,range[0]);if(row<0||y[row+1]!=range[1])return null;editable[row]=true;
            var c=new TableGridV674.Cell(row,1,1,1);c.text=t.value;c.family=t.font;
            int[] ink=glyph(p,analysis.result.pixels,w,h,t);double inkHeight=Math.max(1,ink[1]-ink[0]);
            c.size=Math.max(4,Math.min(96,Math.min(inkHeight*1.28,(range[1]-range[0])*.92)*ph/h));
            c.bold=ink[2]>ink[3]*inkHeight*.38;c.italic=t.italic;c.color=t.color;c.fill=colors.get(t.id);c.borders=0;cells.add(c);
        }
        List<VisualLayoutV692.Placement> pics=new ArrayList<>();
        // Independent source rectangles, not a whole-page image. No image covers
        // an editable cell. Remaining OCR is deliberately retained as pixels.
        pics.add(new VisualLayoutV692.Placement(new TospikDocumentV688.Box(0,0,left,h),0,y.length-1));
        pics.add(new VisualLayoutV692.Placement(new TospikDocumentV688.Box(right,0,w-right,h),0,y.length-1));
        for(int r=0;r<editable.length;){if(editable[r]){r++;continue;}int start=r;while(r<editable.length&&!editable[r])r++;pics.add(new VisualLayoutV692.Placement(new TospikDocumentV688.Box(left,y[start],right-left,y[r]-y[start]),start,r));}
        for(int r=0;r<editable.length;r++)for(int col=0;col<3;col++)if(col!=1||!editable[r]){var c=new TableGridV674.Cell(r,col,1,1);c.borders=0;cells.add(c);}
        var grid=new TableGridV674.Grid(x,y,pw/w,ph/h,cells,true);
        if(!DocumentEngineV685.preserves(grid,accepted.stream().map(TospikDocumentV688.Text::positioned).collect(java.util.stream.Collectors.toList())))return null;
        return new Result(new VisualLayoutV692.Plan(grid,pics),accepted.size(),Math.max(0,model.text.size()-accepted.size()));
    }
}
