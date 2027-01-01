import java.util.*;

/** Style-only bridge for unambiguous OCR word -> final Excel cell matches.
 * Never changes layout, text, dimensions, media, native PDF or form routing. */
public final class OfficeStyleGridV716 {
    private OfficeStyleGridV716() {}
    public static final class Match {
        public final TableGridV674.Cell cell;
        public final TospikDocumentV688.Text sample;
        Match(TableGridV674.Cell cell,TospikDocumentV688.Text sample){this.cell=cell;this.sample=sample;}
        public void apply(TospikDocumentV688.Text styled){
            if(!sample.id.equals(styled.id)||!sample.value.equals(styled.value)||styled.source!=TospikDocumentV688.Source.OCR||sample.box!=styled.box)return;
            cell.family=styled.font;cell.bold=styled.bold;cell.italic=styled.italic;
        }
    }
    public static List<Match> matches(TableGridV674.Grid grid,List<OfficeDocuments.PositionedText> words,int w,int h){
        if(grid==null||grid.physicalFormV697||words.size()>12000||grid.cells.size()>12000||w<=0||h<=0)return Collections.emptyList();
        Map<String,OfficeDocuments.PositionedText> byText=new HashMap<>();Set<String> repeated=new HashSet<>();
        for(var word:words){if(word.text==null)continue;if(byText.putIfAbsent(word.text,word)!=null)repeated.add(word.text);}
        Set<String> repeatedCells=new HashSet<>(),seen=new HashSet<>();
        for(var cell:grid.cells)if(!seen.add(cell.text))repeatedCells.add(cell.text);
        List<Match> out=new ArrayList<>();
        for(var cell:grid.cells){
            if(repeated.contains(cell.text)||repeatedCells.contains(cell.text))continue;
            var f=byText.get(cell.text);if(f==null||f.text.length()<4||f.text.length()>70||!Double.isFinite(f.x+f.y+f.w+f.h+f.size)||f.x<0||f.y<0||f.w<24||f.h<14||f.h>160||f.size<=0||f.x+f.w>w||f.y+f.h>h)continue;
            var t=new TospikDocumentV688.Text("cell-"+cell.row+"-"+cell.col,f.text,new TospikDocumentV688.Box(f.x,f.y,f.w,f.h),cell.family,f.size,"000000",cell.bold,cell.italic,false,"left",-1,TospikDocumentV688.Source.OCR,"style-input",out.size());
            out.add(new Match(cell,t));
        }
        out.sort(Comparator.comparingDouble((Match m)->m.sample.box.height).reversed());
        return new ArrayList<>(out.subList(0,Math.min(32,out.size())));
    }
}
