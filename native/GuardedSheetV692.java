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
        public final Map<String,Integer> diagnostics;
        Result(VisualLayoutV692.Plan plan,int editable,int retained,Map<String,Integer> diagnostics){this.plan=plan;this.editable=editable;this.retained=retained;this.diagnostics=Collections.unmodifiableMap(new LinkedHashMap<>(diagnostics));}
    }
    public static Result detect(int[] p,int w,int h,double pw,double ph,List<OfficeDocuments.PositionedText> words){return detect(p,w,h,pw,ph,words,false);}
    public static Result detect(int[] p,int w,int h,double pw,double ph,List<OfficeDocuments.PositionedText> words,boolean regional){
        if(w<160||h<160||words.size()<8||words.size()>2000||p.length!=(long)w*h)return null;
        var model=TospikDocumentV688.page("mixed",w,h,words,TospikDocumentV688.Source.LAYOUT_INPUT,"layout");
        var analysis=ContentGuardV690.analyze(p,w,h,model.text);
        var base=build(p,w,h,pw,ph,model,analysis,false);
        if(!regional)return base;
        var extended=build(p,w,h,pw,ph,model,analysis,true);
        return extended!=null&&(base==null||extended.editable>=base.editable)?extended:base;
    }
    private static Result build(int[] p,int w,int h,double pw,double ph,TospikDocumentV688.Page model,ContentGuardV690.Analysis analysis,boolean regional){
        Map<String,Integer> reasons=new LinkedHashMap<>();
        analysis.counts.forEach((k,v)->reasons.put("mask_"+k.name(),v));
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
        int left=Math.max(0,(int)Math.floor(best.stream().mapToDouble(t->t.box.x).min().orElse(0))-(regional?5:1));
        int right=Math.min(w,(int)Math.ceil(best.stream().mapToDouble(t->t.box.x+t.box.width).max().orElse(w))+(regional?5:1));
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
            if(conflicts){reasons.merge("headline_geometry",1,Integer::sum);continue;}
            // In the cleaned raster the entire proposed cell, not merely the
            // OCR box, must contain a safe light background.
            String fill=flat(analysis.result.pixels,w,left,right,top,bottom);if(fill==null){reasons.merge("headline_background",1,Integer::sum);continue;}
            if(!accepted.isEmpty()&&top<intervals.get(accepted.get(accepted.size()-1).id)[1])continue;
            accepted.add(t);intervals.put(t.id,new int[]{top,bottom});colors.put(t.id,fill);edges.add(top);edges.add(bottom);
        }
        if(accepted.size()<4)return null;
        // Extend the proven headline partition with independently safe caption/text
        // bands. A risky small band must not invalidate previously accepted text.
        int additional=0;
        if(regional){
            List<TospikDocumentV688.Text> remaining=new ArrayList<>(analysis.result.editable);
            remaining.removeIf(t->accepted.contains(t)||t.box.x<left||t.box.x+t.box.width>right||t.box.height<h*.008||t.value.codePoints().filter(Character::isLetterOrDigit).count()<2);
            remaining.sort(Comparator.comparingDouble(t->t.box.y+t.box.height/2));
            Set<String> used=new HashSet<>();
            for(var a:remaining){
                if(accepted.size()>=48)break;
                if(used.contains(a.id))continue;
                List<TospikDocumentV688.Text> line=new ArrayList<>();
                for(var t:remaining)if(!used.contains(t.id)&&Math.abs(t.box.y+t.box.height/2-a.box.y-a.box.height/2)<=Math.max(3,a.box.height*.35)&&t.box.height>=a.box.height*.55&&t.box.height<=a.box.height*1.65)line.add(t);
                line.sort(Comparator.comparingDouble(t->t.box.x));
                // No joining across unrelated columns or large whitespace.
                boolean connected=true;
                for(int j=1;j<line.size();j++)if(line.get(j).box.x-line.get(j-1).box.x-line.get(j-1).box.width>Math.max(8,a.box.height*1.6))connected=false;
                if(!connected||line.isEmpty()||line.size()==1&&a.value.trim().split("\\s+").length<2){reasons.merge("caption_group",1,Integer::sum);continue;}
                int top=h,bottom=0;boolean validInk=true;
                for(var t:line){int[] ink=glyph(p,analysis.result.pixels,w,h,t);if(ink[1]-ink[0]<t.box.height*.35){validInk=false;break;}top=Math.min(top,ink[0]-2);bottom=Math.max(bottom,ink[1]+2);}
                top=Math.max(0,top);bottom=Math.min(h,bottom);
                if(!validInk||bottom<=top){reasons.merge("caption_glyph",1,Integer::sum);continue;}
                boolean conflict=false;
                for(int[] interval:intervals.values())if(top<interval[1]&&bottom>interval[0]){conflict=true;break;}
                var band=new TospikDocumentV688.Box(left,top,right-left,bottom-top);
                for(var q:model.text)if(line.stream().noneMatch(t->t.id.equals(q.id))&&overlap(band,q.box)>.08*q.box.width*q.box.height){conflict=true;break;}
                if(conflict){reasons.merge("caption_geometry",1,Integer::sum);continue;}
                String fill=flat(analysis.result.pixels,w,left,right,top,bottom);if(fill==null){reasons.merge("caption_background",1,Integer::sum);continue;}
                double lx=line.get(0).box.x,rx=line.stream().mapToDouble(t->t.box.x+t.box.width).max().orElse(lx+1);
                // Entire band is replaced by a cell: only left-aligned text
                // where the cell start does not shift the source appreciably.
                if(lx-left>Math.max(4,a.box.height*.85)){reasons.merge("caption_alignment",1,Integer::sum);continue;}
                String value=String.join(" ",line.stream().map(t->t.value).collect(java.util.stream.Collectors.toList()));
                var joined=new TospikDocumentV688.Text("regional-"+a.id,value,new TospikDocumentV688.Box(lx,top,rx-lx,bottom-top),a.font,a.size,a.color,a.bold,a.italic,false,"left",-1,a.source,a.engine,a.order);
                accepted.add(joined);intervals.put(joined.id,new int[]{top,bottom});colors.put(joined.id,fill);edges.add(top);edges.add(bottom);
                for(var t:line)used.add(t.id);
                additional+=line.size()-1;
            }
        }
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
        return new Result(new VisualLayoutV692.Plan(grid,pics),accepted.size()+additional,Math.max(0,model.text.size()-accepted.size()-additional),reasons);
    }
}
