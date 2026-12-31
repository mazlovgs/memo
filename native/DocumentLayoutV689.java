import java.util.*;
/** Offline document-type routing. Only high-evidence photo-dominant pages
 * use the free-layout text fallback; leave real and ambiguous grids alone. */
public final class DocumentLayoutV689 {
    private DocumentLayoutV689(){}
    public enum Kind { CLOSED_TABLE, OPEN_FORM_OR_TABLE, PHOTO_LAYOUT }
    public static Kind classify(int[] pixels,int w,int h,List<OfficeDocuments.PositionedText> words,TableGridV674.Grid exact){
        if(EngineManagerV688.acceptClosed(exact,words))return Kind.CLOSED_TABLE;
        long colorful=0,total=0;
        for(int y=0;y<h;y+=4)for(int x=0;x<w;x+=4){
            int p=pixels[y*w+x],r=(p>>16)&255,g=(p>>8)&255,b=p&255;total++;
            if(Math.max(r,Math.max(g,b))-Math.min(r,Math.min(g,b))>32)colorful++;
        }
        if(colorful<total*.13)return Kind.OPEN_FORM_OR_TABLE;
        for(var box:PhotoRegionsV688.detect(pixels,w,h,Collections.emptyList())){
            if(box.width*box.height>w*(double)h*.14&&box.width>w*.22&&box.height>h*.20){
                return Kind.PHOTO_LAYOUT;
            }
        }
        return Kind.OPEN_FORM_OR_TABLE;
    }
    /** For non-tabular pages, preserve complete reading lines rather than
     * inventing a column for each word. This is a text fallback, not a faithful
     * graphic reconstruction. */
    public static List<List<String>> readingRows(List<OfficeDocuments.PositionedText> words){
        var sorted=new ArrayList<>(words);sorted.removeIf(t->t.text==null||t.text.isBlank());
        sorted.sort(Comparator.comparingDouble(t->t.y+t.h/2));
        List<List<OfficeDocuments.PositionedText>> lines=new ArrayList<>();
        for(var t:sorted){
            if(lines.isEmpty()||Math.abs(lines.get(lines.size()-1).get(0).y+lines.get(lines.size()-1).get(0).h/2-t.y-t.h/2)>Math.max(3,t.h*.55))lines.add(new ArrayList<>());
            lines.get(lines.size()-1).add(t);
        }
        List<List<String>> rows=new ArrayList<>();
        for(var line:lines){line.sort(Comparator.comparingDouble(t->t.x));StringBuilder text=new StringBuilder();OfficeDocuments.PositionedText previous=null;for(var t:line){if(previous!=null&&t.x-previous.x-previous.w>Math.max(1,previous.h*.12))text.append(' ');text.append(t.text);previous=t;}rows.add(Collections.singletonList(text.toString()));}
        return rows;
    }
    public static TableGridV674.Grid photoTextGrid(int w,int h,double pw,double ph,List<OfficeDocuments.PositionedText> words){
        var rows=readingRows(words);if(rows.isEmpty()||rows.size()>1000)return null;
        int n=rows.size();int[] ys=new int[n+1];List<TableGridV674.Cell> cells=new ArrayList<>();
        for(int i=0;i<n;i++){ys[i]=i*32;var c=new TableGridV674.Cell(i,0,1,1);c.text=rows.get(i).get(0);c.borders=0;cells.add(c);}
        ys[n]=n*32;return new TableGridV674.Grid(new int[]{0,Math.max(w,500)},ys,pw/Math.max(w,500),Math.max(.5,ph/Math.max(h,n*32)),cells);
    }
}
