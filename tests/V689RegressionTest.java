import java.io.*;
import java.util.*;
import java.util.zip.*;
import java.awt.*;
import java.awt.image.BufferedImage;
import javax.imageio.ImageIO;
public class V689RegressionTest {
    static void require(boolean b,String m){if(!b)throw new AssertionError(m);}
    static TospikDocumentV688.Text text(String id,String t,int x,int y,int w,int h){
        return new TospikDocumentV688.Text(id,t,new TospikDocumentV688.Box(x,y,w,h),"Arial",18,"000000",false,false,false,"left",.95,TospikDocumentV688.Source.OCR,"fixture",1);
    }
    static void guard(File dest)throws Exception{
        int w=500,h=600;BufferedImage image=new BufferedImage(w,h,BufferedImage.TYPE_INT_RGB);
        Graphics2D g=image.createGraphics();g.setColor(Color.WHITE);g.fillRect(0,0,w,h);
        g.setColor(Color.BLACK);g.setFont(new Font("SansSerif",Font.BOLD,22));g.drawString("EDITABLE TITLE",28,52);g.dispose();
        // Controlled graphic fixture: a picture with label, a colored stripe, and a rule.
        for(int y=100;y<420;y++)for(int x=20;x<300;x++)image.setRGB(x,y,0x002500|((x*3%180+40)<<16)|(y%150+50));
        g=image.createGraphics();g.setColor(Color.WHITE);g.setFont(new Font("SansSerif",Font.PLAIN,16));g.drawString("PRODUCT",56,180);g.setColor(Color.GREEN);g.fillRect(20,450,460,24);g.setColor(Color.BLACK);g.drawLine(340,300,460,300);g.dispose();
        int[] pixels=image.getRGB(0,0,w,h,null,0,w);
        var title=text("title","EDITABLE TITLE",24,32,220,24);var label=text("label","PRODUCT",50,161,96,23);
        var guard=ContentGuardV689.analyze(pixels,w,h,java.util.List.of(title,label));
        require(guard.editable.size()==1&&guard.editable.get(0).id.equals("title"),"flat title editable; label protected");
        require(!guard.pictures.isEmpty(),"picture object retained");
        boolean[] covered=new boolean[w*h];var media=new ArrayList<TospikDocumentV688.Media>();int n=0;
        var boxes=new ArrayList<>(guard.pictures);boxes.addAll(guard.residual);
        for(var box:boxes){int x=(int)box.x,y=(int)box.y,bw=(int)box.width,bh=(int)box.height;BufferedImage tile=new BufferedImage(bw,bh,BufferedImage.TYPE_INT_RGB);
            tile.setRGB(0,0,bw,bh,guard.pixels,y*w+x,w);String name="tile"+(++n)+".png";ImageIO.write(tile,"png",new File(dest,name));media.add(new TospikDocumentV688.Media("m"+n,box,name));
            for(int j=y;j<y+bh;j++)for(int i=x;i<x+bw;i++){require(!covered[j*w+i],"overlapping visual tiles");covered[j*w+i]=true;}
        }
        for(int y=0;y<h;y++)for(int x=0;x<w;x++){
            boolean inTitle=x>=24&&x<244&&y>=32&&y<56;
            if(!inTitle)require(pixels[y*w+x]==guard.pixels[y*w+x],"pixel outside editable title preserved");
            if(guard.pixels[y*w+x]!=0xffffffff)require(covered[y*w+x],"nonwhite source covered");
        }
        File output=new File(dest,"guard.docx");var expected=java.util.List.of(new TospikDocumentV688.Page("p1",w,h,0,guard.editable,media));RichDocxV688.write(output,expected,dest);OfficeQualityV689.verifyRich(output,expected);
        var first=OfficeEditorV679.preview(output,false).get(0);var page=(Map<?,?>)((java.util.List<?>)first.get("richPages")).get(0);
        require(((java.util.List<?>)page.get("objects")).size()==media.size()+1,"visual objects and actual text reopen");
        File edited=new File(dest,"guard-edited.docx");OfficeEditorV679.save(output,edited,Map.of("word/document.xml",Map.of("T1","NEW TITLE")));
        try(ZipFile a=new ZipFile(output);ZipFile b=new ZipFile(edited)){for(var e:Collections.list(a.entries()))if(e.getName().startsWith("word/media/"))require(Arrays.equals(a.getInputStream(e).readAllBytes(),b.getInputStream(b.getEntry(e.getName())).readAllBytes()),"image bytes survive edit");}
        var words=java.util.List.of(title.positioned(),label.positioned());require(DocumentLayoutV689.classify(pixels,w,h,words,null)==DocumentLayoutV689.Kind.PHOTO_LAYOUT,"photo route");
        var layout=DocumentLayoutV689.photoTextGrid(w,h,595,842,words);require(layout.cols()==1&&DocumentEngineV685.preserves(layout,words),"photo text fallback compact");
        ImageIO.write(image,"png",new File(dest,"guard-source.png"));
    }
    static void editing(File dest)throws Exception{
        File ppt=new File(dest,"slide.pptx"),copy=new File(dest,"slide-edited.pptx");
        OfficeDocuments.pptxText(ppt,java.util.List.of("Editable slide"),true);
        require(OfficeEditorV679.preview(ppt).get(0).get("part").equals("ppt/slides/slide1.xml"),"PPT preview");
        OfficeEditorV679.save(ppt,copy,Map.of("ppt/slides/slide1.xml",Map.of("T1","Updated slide")));
        require(V688RegressionTest.part(copy,"ppt/slides/slide1.xml").contains("Updated slide"),"actual PPT text edited");
        File sheet=new File(dest,"shared.xlsx"),sharedEdited=new File(dest,"shared-edited.xlsx");
        try(ZipOutputStream zip=new ZipOutputStream(new FileOutputStream(sheet))){
            String ns="http://schemas.openxmlformats.org/spreadsheetml/2006/main";
            Map<String,String> xml=Map.of("xl/sharedStrings.xml","<sst xmlns=\""+ns+"\"><si><t>Simple</t></si><si><r><t>Rich</t></r><r><t> text</t></r></si></sst>","xl/worksheets/sheet1.xml","<worksheet xmlns=\""+ns+"\"><sheetData><row r=\"1\"><c r=\"A1\" t=\"s\"><v>0</v></c><c r=\"B1\" t=\"s\"><v>1</v></c><c r=\"C1\"><f>1+2</f><v>3</v></c></row></sheetData></worksheet>");
            for(var e:xml.entrySet()){zip.putNextEntry(new ZipEntry(e.getKey()));zip.write(e.getValue().getBytes(java.nio.charset.StandardCharsets.UTF_8));zip.closeEntry();}
        }
        var preview=OfficeEditorV679.preview(sheet).get(0);
        require(((java.util.List<?>)preview.get("locked")).containsAll(java.util.List.of("B1","C1")),"rich shared strings and formulas locked");
        require(((java.util.List<?>)preview.get("items")).stream().map(x->((Map<?,?>)x).get("text")).toList().equals(java.util.List.of("Simple","Rich text","3")),"actual shared and cached formula values displayed");
        OfficeEditorV679.save(sheet,sharedEdited,Map.of("xl/worksheets/sheet1.xml",Map.of("A1","Changed")));
        require(V688RegressionTest.part(sharedEdited,"xl/worksheets/sheet1.xml").contains("Changed")&&V688RegressionTest.part(sharedEdited,"xl/sharedStrings.xml").equals(V688RegressionTest.part(sheet,"xl/sharedStrings.xml")),"shared text edit does not mutate shared table");
        var image=ImageIO.read(new File("benchmarks/v688/registration.png"));int w=image.getWidth(),h=image.getHeight();int[] rgb=image.getRGB(0,0,w,h,null,0,w);
        var words=V688RegressionTest.words(new File("benchmarks/v688/form-3.tsv"));require(DocumentLayoutV689.classify(rgb,w,h,words,null)!=DocumentLayoutV689.Kind.PHOTO_LAYOUT,"real form not sent to photo route");
        File bad=new File(dest,"invalid.docx");try{OfficeEditorV679.save(new File(dest,"guard.docx"),bad,Map.of("nonexistent",Map.of("x","y")));throw new AssertionError("invalid edit accepted");}catch(IOException expected){require(!bad.exists(),"failed save published no copy");}
    }
    public static void main(String[] args)throws Exception{File dest=new File(args[0]);dest.mkdirs();guard(dest);editing(dest);System.out.println("V689 content guard / real form routing / atomic Office round trip PASS");}
}
