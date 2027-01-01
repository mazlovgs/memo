import java.awt.*;
import java.awt.image.BufferedImage;
import java.util.*;
import java.util.List;
public class V704RasterFontTest {
    static void yes(boolean v,String s){if(!v)throw new AssertionError(s);}
    static RasterFontV704.Mask render(String text,String font,int style,int size){
        Font f=new Font(font,style,size);BufferedImage probe=new BufferedImage(10,10,BufferedImage.TYPE_INT_RGB);
        Graphics2D g=probe.createGraphics();g.setFont(f);FontMetrics fm=g.getFontMetrics();int w=fm.stringWidth(text)+28,h=fm.getHeight()+12;int asc=fm.getAscent();g.dispose();
        BufferedImage im=new BufferedImage(w,h,BufferedImage.TYPE_INT_RGB);g=im.createGraphics();g.setColor(Color.WHITE);g.fillRect(0,0,w,h);g.setColor(Color.BLACK);g.setFont(f);g.setRenderingHint(RenderingHints.KEY_TEXT_ANTIALIASING,RenderingHints.VALUE_TEXT_ANTIALIAS_ON);g.drawString(text,12,6+asc);g.dispose();
        return RasterFontV704.mask(im.getRGB(0,0,w,h,null,0,w),w,h);
    }
    static List<RasterFontV704.Candidate> candidates(String text){var list=new ArrayList<RasterFontV704.Candidate>();for(String font:List.of("SansSerif","Serif"))for(int flags=0;flags<4;flags++)list.add(new RasterFontV704.Candidate(font,(flags&1)!=0,(flags&2)!=0,render(text,font,flags,32)));return list;}
    public static void main(String[] args){
        int tested=0,accepted=0,wrong=0;
        for(String text:List.of("HYGIENE","Document quality","Kleine Schriften","Güvenli belge")){
            var c=candidates(text);
            for(String font:List.of("SansSerif","Serif"))for(int flags=0;flags<4;flags++){
                var h=RasterFontV704.estimate(render(text,font,flags,34),c);tested++;
                if(h.useful())accepted++;
                if(h.family!=null&&!h.family.equals(font))wrong++;
                if(h.bold!=null&&h.bold!=((flags&1)!=0))wrong++;
                if(h.italic!=null&&h.italic!=((flags&2)!=0))wrong++;
            }
        }
        yes(wrong==0&&accepted>=20,"clean synthetic templates "+accepted+"/"+tested+" wrong="+wrong);
        int[] blank=new int[90*20];Arrays.fill(blank,-1);yes(RasterFontV704.mask(blank,90,20)==null,"blank fallback");
        var c=candidates("Document quality");var h=RasterFontV704.estimate(render("different phrase","SansSerif",0,34),c);yes(!h.useful(),"mismatched text fallback");
        // Font aliases not used in templates: report holdout results separately.
        int cross=0,crossAccepted=0,crossWrong=0;
        for(String text:List.of("HYGIENE","Document quality","Kleine Schriften","Güvenli belge"))for(String font:List.of("Liberation Sans","Liberation Serif"))for(int flags=0;flags<4;flags++){
            var hint=RasterFontV704.estimate(render(text,font,flags,34),candidates(text));cross++;
            if(hint.useful())crossAccepted++;
            if(hint.family!=null&&!hint.family.equals(font.endsWith("Sans")?"SansSerif":"Serif"))crossWrong++;
            if(hint.bold!=null&&hint.bold!=((flags&1)!=0))crossWrong++;
            if(hint.italic!=null&&hint.italic!=((flags&2)!=0))crossWrong++;
        }
        System.out.println("V704 font synthetic: "+accepted+"/"+tested+" useful, "+wrong+" wrong attributes; cross-font: "+crossAccepted+"/"+cross+" useful, "+crossWrong+" wrong attributes");
    }
}
