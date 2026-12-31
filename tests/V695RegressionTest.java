import java.awt.*;
import java.awt.image.BufferedImage;
import java.io.*;
import java.nio.ByteBuffer;
import java.util.ArrayList;
import java.util.List;
import java.util.Random;
import javax.imageio.ImageIO;
public class V695RegressionTest {
 static void req(boolean b,String m){if(!b)throw new AssertionError(m);}
 static void text(Graphics2D g,List<OfficeDocuments.PositionedText> words,String s,int x,int y,int size){
  g.setFont(new Font("SansSerif",Font.PLAIN,size));g.setColor(Color.BLACK);
  var bounds=g.getFont().createGlyphVector(g.getFontRenderContext(),s).getPixelBounds(g.getFontRenderContext(),x,y);g.drawString(s,x,y);
  words.add(new OfficeDocuments.PositionedText(s,bounds.x,bounds.y,bounds.width,bounds.height,size,"Arial",false,false));
 }
 public static void main(String[] args)throws Exception{
  req(BarcodeRulesV695.valid("4006381333931","EAN_13"),"EAN13");
  req(!BarcodeRulesV695.valid("4006381333932","EAN_13"),"EAN13 invalid");
  req(BarcodeRulesV695.valid("96385074","EAN_8"),"EAN8");
  req(BarcodeRulesV695.valid("036000291452","UPC_A"),"UPC-A");
  req(BarcodeRulesV695.valid("04252614","UPC_E"),"UPC-E");
  req(!BarcodeRulesV695.valid("123","ITF"),"ITF odd");
  ByteBuffer data=ByteBuffer.wrap(new byte[]{99,1,77,2,77,0,3,77,4,77,0});data.position(1);
  byte[] out=BarcodeRulesV695.nv21(data,5,2,2,2,1,2,2);
  req(java.util.Arrays.equals(out,new byte[]{1,2,3,4,(byte)128,(byte)128}),"strided Y plane");
  int[] crease=new int[300*240];java.util.Arrays.fill(crease,0xffeeeeee);
  for(int y=0;y<240;y++){int x=125+y/12;for(int dx=-2;dx<=2;dx++)crease[y*300+x+dx]=0xffbbbbbb;}
  double[] fold=SmartRulesV669.gutterLineV671(crease,300,240);
  req(Math.abs(fold[0]-125./300)<.03&&Math.abs(fold[1]-145./300)<.03,"light shadow fold");
  int[] form=new int[200*200];java.util.Arrays.fill(form,0xffffffff);
  for(int j=50;j<60;j++)for(int k=50;k<60;k++)if(j==50||j==59||k==50||k==59)form[j*200+k]=0xff000000;
  var checkCell=new TableGridV674.Cell(1,1,1,1);checkCell.borders=0;
  var checkboxGrid=new TableGridV674.Grid(new int[]{0,50,60,200},new int[]{0,50,60,200},1,1,List.of(checkCell));
  req(TableGridV674.preserveCheckboxesV695(checkboxGrid,form,200,200)==1&&checkCell.borders==15,"printed checkbox border");
  int w=600,h=800;var img=new BufferedImage(w,h,BufferedImage.TYPE_INT_RGB);
  var g=img.createGraphics();g.setColor(Color.WHITE);g.fillRect(0,0,w,h);
  Random random=new Random(695);
  for(int y=0;y<h;y++)for(int x=0;x<190;x++)img.setRGB(x,y,random.nextInt(0xffffff));
  List<OfficeDocuments.PositionedText> words=new ArrayList<>();
  for(int j=0;j<6;j++)text(g,words,"HEADLINE "+j,215,70+j*67,27);
  text(g,words,"Natural caption",215,510,14);text(g,words,"Second caption",215,550,14);
  g.setColor(Color.BLUE);g.fillRect(460,600,100,120);g.dispose();
  int[] px=img.getRGB(0,0,w,h,null,0,w);
  var old=GuardedSheetV692.detect(px,w,h,600,800,words);
  var next=GuardedSheetV692.detect(px,w,h,600,800,words,true);
  req(old!=null&&next!=null,"guard candidates");
  req(next.editable>old.editable,"safe caption bands increase editability "+old.editable+" -> "+next.editable);
  req(next.plan.grid.cells.stream().anyMatch(c->c.text.equals("Natural caption")),"caption editable");
  for(var c:next.plan.grid.cells)if(!c.text.isBlank())for(var p:next.plan.pictures){
    var grid=next.plan.grid;var b=p.box;
    req(Math.min(grid.x[c.col+c.cols],b.x+b.width)<=Math.max(grid.x[c.col],b.x)||Math.min(grid.y[c.row+c.rows],b.y+b.height)<=Math.max(grid.y[c.row],b.y),"no media over editable cell");
  }
  System.out.println("Synthetic regional bands: "+old.editable+" -> "+next.editable);
  File dir=new File(args[0]);dir.mkdirs();
  var real=ImageIO.read(new File("benchmarks/v692/alkmene-screen-crop.png"));
  int rw=real.getWidth(),rh=real.getHeight();
  var actual=V688RegressionTest.words(new File("benchmarks/v692/alkmene-eng-psm11.tsv"));
  var before=GuardedSheetV692.detect(real.getRGB(0,0,rw,rh,null,0,rw),rw,rh,842.0*rw/rh,842,actual);
  var after=GuardedSheetV692.detect(real.getRGB(0,0,rw,rh,null,0,rw),rw,rh,842.0*rw/rh,842,actual,true);
  req(before!=null&&after!=null&&after.editable>=before.editable,"real fixture non-regression");
  List<OfficeVisualXlsxV690.InlinePicture> pics=new ArrayList<>();int n=0;
  for(var p:after.plan.pictures){var b=p.box;String name="region"+(++n)+".png";ImageIO.write(real.getSubimage((int)b.x,(int)b.y,(int)b.width,(int)b.height),"png",new File(dir,name));pics.add(new OfficeVisualXlsxV690.InlinePicture(new TospikDocumentV688.Media("real"+n,b,name),p.row,p.endRow,b.x/rw,b.width/rw,List.of()));}
  var a=pics.get(0);var all=new OfficeVisualXlsxV690.InlinePicture(a.media,a.row,a.endRow,a.leftFraction,a.widthFraction,pics.subList(1,pics.size()),after.editable,after.retained);
  File xlsx=new File(dir,"alkmene695.xlsx");OfficeDocuments.xlsxLayout(xlsx,List.of(after.plan.grid),List.of(List.of()),false,false,List.of(),dir,List.of(all));
  req(((List<?>)OfficeEditorV679.preview(xlsx,false).get(0).get("inlineObjects")).size()==pics.size(),"real anchors read by editor");
  File multi=new File(dir,"alkmene695-multi.xlsx");
  OfficeDocuments.xlsxLayout(multi,List.of(after.plan.grid,after.plan.grid),List.of(List.of(),List.of()),false,false,List.of(),dir,List.of(all,all));
  var preview=OfficeEditorV679.preview(multi,false);
  req(preview.size()==2&&((List<?>)preview.get(0).get("inlineObjects")).size()==pics.size()&&((List<?>)preview.get(1).get("inlineObjects")).size()==pics.size(),"same plan in two-sheet export");

  System.out.println("Fixed OCR fixture: "+before.editable+" -> "+after.editable+" editable; retained="+after.retained+" anchors="+pics.size());
  var registration=ImageIO.read(new File("benchmarks/v688/registration.png"));int fw=registration.getWidth(),fh=registration.getHeight();
  var formWords=V688RegressionTest.words(new File("benchmarks/v688/form-3.tsv"));int[] fp=registration.getRGB(0,0,fw,fh,null,0,fw);
  var fg=TableGridV674.detectForm684(fp,fw,fh,595,842,formWords,true,true);
  int detected=(int)SmartRulesV669.boxFieldsV673(fp,fw,fh,0).stream().filter(f->"checkCandidate".equals(f.get("kind"))).count();
  int mapped=TableGridV674.preserveCheckboxesV695(fg,fp,fw,fh);
  System.out.println("Registration screenshot/fixed OCR: checkbox candidates="+detected+" aligned empty cells="+mapped+" grid="+(fg==null?"none":fg.rows()+"x"+fg.cols()));
  System.out.println("Mask/layout diagnostics: "+after.diagnostics);
  System.out.println("V695 PASS");
 }
}
