import java.awt.*;
import java.awt.image.BufferedImage;
import java.io.*;
import java.util.*;
import javax.imageio.ImageIO;
public class V690RegressionTest {
    static void req(boolean b,String m){if(!b)throw new AssertionError(m);}
    static TospikDocumentV688.Text text(String id,String t,int x,int y,int w,int h){
        return new TospikDocumentV688.Text(id,t,new TospikDocumentV688.Box(x,y,w,h),"Arial",h*.8,"000000",false,false,false,"left",.95,TospikDocumentV688.Source.OCR,"fixture",1);
    }
    public static void main(String[] args)throws Exception{
        File dest=new File(args[0]);dest.mkdirs();
        int w=500,h=600;BufferedImage img=new BufferedImage(w,h,BufferedImage.TYPE_INT_RGB);
        for(int y=0;y<h;y++)for(int x=0;x<w;x++){int gray=205+x*48/w;img.setRGB(x,y,0xff000000|(gray<<16)|((gray-8)<<8)|(gray-17));}
        for(int y=250;y<520;y++)for(int x=25;x<325;x++)img.setRGB(x,y,0xff002500|((x*3%180+40)<<16)|(y%150+50));
        var g=img.createGraphics();g.setColor(Color.BLACK);g.setFont(new Font("SansSerif",Font.BOLD,22));String[] lines={"MEINER","MUND","HYGIENE","KANN","NIEMAND","DAS","WASSER","REICHEN"};
        ArrayList<TospikDocumentV688.Text> texts=new ArrayList<>();
        for(int i=0;i<lines.length;i++){int x=30+(i%2)*210,y=40+(i/2)*45;g.drawString(lines[i],x,y);texts.add(text("title"+i,lines[i],x-2,y-18,g.getFontMetrics().stringWidth(lines[i])+4,22));}
        g.setColor(Color.WHITE);g.setFont(new Font("SansSerif",Font.PLAIN,16));g.drawString("PRODUCT",56,320);g.dispose();
        texts.add(text("label","PRODUCT",50,301,96,23));texts.add(text("duplicate","MEINER",28,22,101,22));
        int[] pixels=img.getRGB(0,0,w,h,null,0,w);
        var old=ContentGuardV689.analyze(pixels,w,h,texts);var newGuard=ContentGuardV690.analyze(pixels,w,h,texts);
        System.out.println("Controlled eight heading fixture: old="+old.editable.size()+" new="+newGuard.result.editable.size()+" reasons="+newGuard.counts);
        req(newGuard.result.editable.size()>=8,"all eight headings");req(newGuard.status.get("label")!=ContentGuardV690.Status.EDITABLE,"protect product photo label");
        for(int y=250;y<520;y++)for(int x=25;x<325;x++)req(pixels[y*w+x]==newGuard.result.pixels[y*w+x],"photo pixels unchanged");
        // Selected user-provided form screenshot, actual prior Tesseract coordinates.
        var form=ImageIO.read(new File("benchmarks/v688/registration.png"));int fw=form.getWidth(),fh=form.getHeight();var words=V688RegressionTest.words(new File("benchmarks/v688/form-3.tsv"));
        var model=TospikDocumentV688.page("form",fw,fh,OcrFusionV679.layout(fw,fh,words).text,TospikDocumentV688.Source.OCR,"fixture");
        int[] fp=form.getRGB(0,0,fw,fh,null,0,fw);
        long started=System.nanoTime();var base=ContentGuardV689.analyze(fp,fw,fh,model.text);long oldMs=(System.nanoTime()-started)/1_000_000;started=System.nanoTime();var next=ContentGuardV690.analyze(fp,fw,fh,model.text);long newMs=(System.nanoTime()-started)/1_000_000;
        System.out.println("Desktop mask stage (single run): old="+oldMs+"ms new="+newMs+"ms");
        System.out.println("Real form (fixed OCR positions, not accuracy): old="+base.editable.size()+" new="+next.result.editable.size()+" reasons="+next.counts);
        req(next.result.editable.size()>=base.editable.size(),"form editable regression");
        var media=new ArrayList<TospikDocumentV688.Media>();int n=0;var boxes=new ArrayList<>(newGuard.result.pictures);boxes.addAll(newGuard.result.residual);
        for(var box:boxes){int x=(int)box.x,y=(int)box.y,bw=(int)box.width,bh=(int)box.height;BufferedImage tile=new BufferedImage(bw,bh,BufferedImage.TYPE_INT_RGB);tile.setRGB(0,0,bw,bh,newGuard.result.pixels,y*w+x,w);String name="tile"+(++n)+".png";ImageIO.write(tile,"png",new File(dest,name));media.add(new TospikDocumentV688.Media("m"+n,box,name));}
        var page=new TospikDocumentV688.Page("p",w,h,0,newGuard.result.editable,media);File doc=new File(dest,"guard690.docx");
        RichDocxV688.write(doc,java.util.List.of(page),dest,java.util.List.of(new int[]{newGuard.editableWords,newGuard.retainedWords}));OfficeQualityV689.verifyRich(doc,java.util.List.of(page));
        var preview=(Map<?,?>)((java.util.List<?>)OfficeEditorV679.preview(doc,false).get(0).get("richPages")).get(0);req(((Number)preview.get("editableWords")).intValue()>=8,"conversion report reopens");
        OfficeEditorV679.save(doc,new File(dest,"guard690-edited.docx"),Map.of("word/document.xml",Map.of("T1","UPDATED")));
        ImageIO.write(img,"png",new File(dest,"fixture.png"));
        File excel=new File(dest,"source690.xlsx"),editedExcel=new File(dest,"source690-edited.xlsx");
        var view=new TospikDocumentV688.Page("source",w,h,0,java.util.List.of(),java.util.List.of(new TospikDocumentV688.Media("photo",new TospikDocumentV688.Box(0,0,w,h),"fixture.png")));
        OfficeDocuments.xlsxLayout(excel,java.util.Arrays.asList((TableGridV674.Grid)null),java.util.List.of(java.util.List.of(java.util.List.of("EDITABLE","42"))),true,false,java.util.List.of(view),dest);
        var sheets=OfficeEditorV679.preview(excel,false);
        req(sheets.size()==2&&Boolean.TRUE.equals(sheets.get(1).get("sourceView")),"actual source drawing sheet");
        OfficeEditorV679.save(excel,editedExcel,Map.of("xl/worksheets/sheet1.xml",Map.of("A1","UPDATED")));
        req(V688RegressionTest.part(editedExcel,"xl/worksheets/sheet1.xml").contains("UPDATED"),"XLSX edit round trip");
        try(var a=new java.util.zip.ZipFile(excel);var b=new java.util.zip.ZipFile(editedExcel)){req(Arrays.equals(a.getInputStream(a.getEntry("xl/media/source2_1.png")).readAllBytes(),b.getInputStream(b.getEntry("xl/media/source2_1.png")).readAllBytes()),"XLSX media unchanged");}
        // Real form layout and its visual reference in an actual workbook.
        var exact=TableGridV674.detect(fp,fw,fh,595,842,words);var oldGrid=FormGridV679.compact(TableGridV674.detectForm677(fp,fw,fh,595,842,words));
        var detailed=FormGridV679.compact(TableGridV674.detectForm684(fp,fw,fh,595,842,words,true,true));if(detailed==null)detailed=oldGrid;
        var chosen=EngineManagerV688.choose(model,exact,oldGrid,detailed,DocumentEngineV685.compact(detailed,fw,fh,595,842,words),DocumentEngineV685.compact(null,fw,fh,595,842,words));
        req(chosen.grid!=null&&DocumentEngineV685.preserves(chosen.grid,words),"real form preserved in cells");
        File formMedia=new File(dest,"registration.png");ImageIO.write(form,"png",formMedia);
        var formView=new TospikDocumentV688.Page("sourceform",fw,fh,0,java.util.List.of(),java.util.List.of(new TospikDocumentV688.Media("source",new TospikDocumentV688.Box(0,0,fw,fh),formMedia.getName())));
        OfficeDocuments.xlsxLayout(new File(dest,"registration690.xlsx"),java.util.List.of(chosen.grid),java.util.List.of(java.util.Collections.emptyList()),false,false,java.util.List.of(formView),dest);
        System.out.println("Real form workbook: "+chosen.grid.rows()+" rows × "+chosen.grid.cols()+" columns; visual reference separate.");
        System.out.println("V690 regression PASS");
    }
}
