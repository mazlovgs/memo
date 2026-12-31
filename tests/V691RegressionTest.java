import java.io.*;
import java.util.*;
import java.awt.image.BufferedImage;
import javax.imageio.ImageIO;
import java.util.zip.ZipFile;
public class V691RegressionTest {
 static void req(boolean b,String m){if(!b)throw new AssertionError(m);}
 public static void main(String[] args)throws Exception{
  File out=new File(args[0]);out.mkdirs();
  var im=ImageIO.read(new File("benchmarks/v691/wind-user-screen-crop.png"));int w=im.getWidth(),h=im.getHeight();
  var words=V688RegressionTest.words(new File("benchmarks/v691/wind-deu-psm3.tsv"));
  var plan=VisualLayoutV691.detect(im.getRGB(0,0,w,h,null,0,w),w,h,842.0*w/h,842,words);
  req(plan!=null&&plan.grid.cols()==3&&plan.grid.pageLayout,"actual magazine layout");
  req(DocumentEngineV685.preserves(plan.grid,words),"recognised text preserved");
  req(plan.grid.cells.stream().anyMatch(c->c.text.contains("Nachrichten, die")&&c.cols==3),"headline grouped");
  var p=plan.picture; ImageIO.write(im.getSubimage((int)p.x,(int)p.y,(int)p.width,(int)p.height),"png",new File(out,"photo.png"));
  ImageIO.write(im,"png",new File(out,"original.png"));
  var inline=new OfficeVisualXlsxV690.InlinePicture(new TospikDocumentV688.Media("photo",p,"photo.png"),plan.pictureRow,p.x/w,p.width/w);
  var view=new TospikDocumentV688.Page("source",w,h,0,List.of(),List.of(new TospikDocumentV688.Media("source",new TospikDocumentV688.Box(0,0,w,h),"original.png")));
  File xlsx=new File(out,"wind691.xlsx");OfficeDocuments.xlsxLayout(xlsx,List.of(plan.grid),List.of(Collections.emptyList()),false,false,List.of(view),out,List.of(inline));
  var sheets=OfficeEditorV679.preview(xlsx,false);req(sheets.size()==2,"source and editable sheets");
  req(Boolean.TRUE.equals(sheets.get(0).get("fitPage")),"real page fit");req(((List<?>)sheets.get(0).get("inlineObjects")).size()==1,"main sheet drawing");
  File edited=new File(out,"wind691-edited.xlsx");OfficeEditorV679.save(xlsx,edited,Map.of("xl/worksheets/sheet1.xml",Map.of("A1","EDITED")));
  try(var a=new ZipFile(xlsx);var b=new ZipFile(edited)){req(Arrays.equals(a.getInputStream(a.getEntry("xl/media/source1_1.png")).readAllBytes(),b.getInputStream(b.getEntry("xl/media/source1_1.png")).readAllBytes()),"main sheet image unchanged");}
  var tx=V690RegressionTest.text("title","TITLE",25,30,140,30);var page=new TospikDocumentV688.Page("p",w,h,0,List.of(tx),List.of(new TospikDocumentV688.Media("p",p,"photo.png")));
  File doc=new File(out,"style691.docx"),docEdit=new File(out,"style691-edited.docx");RichDocxV688.write(doc,List.of(page),out);
  OfficeEditorV679.save(doc,docEdit,Map.of("word/document.xml",Map.of("T1","NEW TITLE","T1@font","Times New Roman","T1@size","24","T1@color","AA1122","T1@bold","true","T1@italic","true","T1@underline","true","T1@alignment","center")));
  String xml=V688RegressionTest.part(docEdit,"word/document.xml");req(xml.contains("NEW TITLE")&&xml.contains("Times New Roman")&&xml.contains("AA1122")&&xml.contains("w:val=\"48\"")&&xml.contains("w:val=\"center\""),"real Word style roundtrip");
  req(!V688RegressionTest.part(doc,"word/document.xml").contains("NEW TITLE"),"original unchanged");
  int fw=400,fh=500;int[] f=new int[fw*fh];Arrays.fill(f,0xff626262);for(int y=30;y<470;y++)Arrays.fill(f,y*fw+25,y*fw+375,0xfffafafa);
  var wt=new ArrayList<OfficeDocuments.PositionedText>();for(int i=0;i<8;i++)wt.add(new OfficeDocuments.PositionedText("label",50,50+i*30,40,12,10,"Arial",false,false));
  var b=PageBoundsV691.detect(f,fw,fh,wt);req(b!=null&&b.left==25&&b.top==30&&b.right==375&&b.bottom==470,"frame crop");req(b.translate(wt).get(0).x==25,"translate words");
  wt.add(new OfficeDocuments.PositionedText("edge",1,1,10,10,10,"Arial",false,false));req(PageBoundsV691.detect(f,fw,fh,wt)==null,"do not crop text");
  System.out.println("V691 regression PASS: "+plan.grid.cols()+" columns, "+plan.grid.rows()+" rows, main sheet image, print fit, Word style roundtrip, guarded frame crop");
 }
}
