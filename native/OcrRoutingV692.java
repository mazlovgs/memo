import java.util.*;
/** Geometry-based segmentation choice; does not depend on recognized labels.
 * Sparse layout retains independent field labels; dense text keeps AUTO. */
public final class OcrRoutingV692 {
    public static boolean sparseFirst(List<OfficeDocuments.PositionedText> words,int w,int h){
        if(w<=0||h<=0||words.size()<8||words.size()>3000)return false;
        double area=0;List<OfficeDocuments.PositionedText> sorted=new ArrayList<>();
        for(var t:words){if(!Double.isFinite(t.x+t.y+t.w+t.h)||t.w<=0||t.h<=0)continue;area+=t.w*t.h;sorted.add(t);}
        if(sorted.size()<8||area>(double)w*h*.12)return false;
        double[] heights=sorted.stream().mapToDouble(t->t.h).sorted().toArray();double median=heights[heights.length/2];
        sorted.sort(Comparator.comparingDouble(t->t.y+t.h/2));
        List<List<OfficeDocuments.PositionedText>> lines=new ArrayList<>();double cy=-1000;
        for(var t:sorted){double c=t.y+t.h/2;if(lines.isEmpty()||Math.abs(c-cy)>Math.max(3,median*.7)){lines.add(new ArrayList<>());cy=c;}lines.get(lines.size()-1).add(t);}
        int separated=0,shortLines=0;for(var line:lines){line.sort(Comparator.comparingDouble(t->t.x));double right=-1;boolean gap=false;for(var t:line){if(right>=0&&t.x-right>Math.max(w*.065,median*3))gap=true;right=Math.max(right,t.x+t.w);}if(gap)separated++;if(line.size()<=3)shortLines++;}
        return lines.size()>=5&&(separated>=3&&separated>=lines.size()*.45||shortLines>=lines.size()*.76);
    }
}
