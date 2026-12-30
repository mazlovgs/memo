import java.util.*;
import java.io.*;
public class V685RegressionTest{
 static void require(boolean ok,String msg){if(!ok)throw new AssertionError(msg);}
 static OfficeDocuments.PositionedText word(String s,int x,int y,int w){return new OfficeDocuments.PositionedText(s,x,y,w,12,10,"Arial",false,false);}
 public static void main(String[] args)throws Exception{
  int w=800,h=1000;int[] p=new int[w*h];Arrays.fill(p,0xffffffff);
  List<OfficeDocuments.PositionedText> words=new ArrayList<>();
  for(int i=0;i<18;i++){
   int y=50+40*i;
   words.add(word("Field "+i,50+i%3,y,60+i*3));
   words.add(word("Value "+i,510+i%4,y,55+i*2));
   for(int x=250+i%3;x<470+i*3;x++)p[(y+15)*w+x]=0xffaaaaaa;
  }
  var old=FormGridV679.compact(TableGridV674.detectForm684(p,w,h,595,842,words,true,true));
  require(old!=null,"old form");
  var compact=DocumentEngineV685.compact(old,w,h,595,842,words);
  require(compact!=null&&compact.cols()==2,"two semantic columns");
  require(DocumentEngineV685.preserves(compact,words),"all recognized characters and valid cell map");
  require(DocumentEngineV685.choose(old,compact,words)==compact,"compact result selected");
  var cell=compact.cells.stream().filter(c->!c.text.isEmpty()).findFirst().orElseThrow();
  String saved=cell.text;cell.text="";require(!DocumentEngineV685.preserves(compact,words),"lost text rejected");cell.text=saved;
  var safe=DocumentEngineV685.safeRows(words);
  require(DocumentEngineV685.sameText(String.join(" ",words.stream().map(t->t.text).toList()),safe.stream().flatMap(List::stream).toList()),"fallback keeps characters");
  var file=File.createTempFile("tospik-685-", ".xlsx");try{
   OfficeDocuments.xlsxLayout(file,Arrays.asList(compact),Arrays.asList(Collections.emptyList()),false,false);
   var sheets=OfficeDocuments.readXlsx(file);
   require(sheets.size()==1&&sheets.get(0).rows.stream().flatMap(List::stream).anyMatch("Field 17"::equals),"real xlsx reopens");
   var preview=ComparisonV685.read(file);
   require(preview.size()==1&&preview.get(0).containsKey("rows"),"comparison reads real output");
  }finally{file.delete();}
  var docx=File.createTempFile("tospik-685-", ".docx");
  var pptx=File.createTempFile("tospik-685-", ".pptx");
  try{
   OfficeDocuments.docx(docx,"Title","Original text");
   require(ComparisonV685.read(docx).get(0).get("text").toString().contains("Original text"),"DOCX preview");
   OfficeDocuments.pptxText(pptx,List.of("Slide text"),false);
   require(ComparisonV685.read(pptx).get(0).get("text").toString().contains("Slide text"),"PPTX preview");
  }finally{docx.delete();pptx.delete();}
  var a=List.of(new OcrFusionV679.Word(word("hello world",1,1,80),65));
  var b=List.of(new OcrFusionV679.Word(word("hello world",1,1,80),75));
  require(OcrFusionV679.preferAlternateV685(a,b),"better confidence and coverage");
  require(!OcrFusionV679.preferAlternateV685(a,List.of(new OcrFusionV679.Word(word("hello",1,1,40),99))),"coverage loss rejected");
  require(DocumentEngineV685.sameText("A B\nC",List.of("AB","C"))&&!DocumentEngineV685.sameText("ABC",List.of("AB")),"native positions completeness");
  System.out.println("V685 form routing, OCR evidence, XLSX round trip and comparison PASS");
 }
}
