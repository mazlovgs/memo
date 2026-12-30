import java.util.*;
public class V683RegressionTest {
 static void require(boolean v,String s){if(!v)throw new AssertionError(s);}
 public static void main(String[] args){
  int w=600,h=800;int[] p=new int[w*h];Arrays.fill(p,0xffffffff);
  List<OfficeDocuments.PositionedText> words=new ArrayList<>();
  List<Map<String,Object>> labels=new ArrayList<>();
  for(int i=0;i<5;i++){
   int y=100+70*i;words.add(new OfficeDocuments.PositionedText("Label "+i,40,y,70,18,16,"Arial",false,false));
   labels.add(Map.of("text","Label "+i,"x",40.0/w,"y",(double)y/h,"width",70.0/w,"height",18.0/h));
   for(int x=180;x<520;x++)p[(y+20)*w+x]=0xffd0d0d0;
  }
  var old=TableGridV674.detectForm678(p,w,h,w,h,words);
  var compact=TableGridV674.detectForm683(p,w,h,w,h,words,true);
  require(old!=null&&compact!=null&&compact.rows()<old.rows(),"fewer artificial OCR rows");
  require(compact.cells.stream().filter(c->!c.text.isEmpty()).count()==5,"labels preserved");
  require(compact.cells.stream().anyMatch(c->c.text.isEmpty()&&(c.borders&8)!=0),"fillable underline retained");
  var pale=SmartRulesV669.contrastFieldsV683(p,w,h,0);
  require(pale.size()>=5,"pale lines");
  require(SmartRulesV669.validatedFormV683(List.of(),List.of(),pale,labels,0).size()==5,"five labelled blank fields");
  require(SmartRulesV669.validatedFormV683(List.of(),List.of(),pale,List.of(),0).isEmpty(),"no unlabelled false positives");
  var bounds=PdfDisplayGeometry.normalizedWidgetV683(10,20,100,200,0,20,40,40,80);
  require(bounds!=null&&Math.abs(bounds[0]-.1)<.001&&Math.abs(bounds[1]-.7)<.001,"native page bounds");
  bounds=PdfDisplayGeometry.normalizedWidgetV683(10,20,100,200,90,20,40,40,80);
  require(bounds!=null&&Math.abs(bounds[0]-.1)<.001&&Math.abs(bounds[1]-.1)<.001,"rotated annotation bounds");
  System.out.println("V683 compact form grid, pale lines and native widget geometry PASS");
 }
}
