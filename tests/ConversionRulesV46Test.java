import java.io.*;
import java.util.*;
import java.util.zip.ZipFile;
public class ConversionRulesV46Test {
 static void check(boolean b,String m){if(!b)throw new AssertionError(m);}
 static ConversionRulesV46.Fragment f(String t,int x,int y){return new ConversionRulesV46.Fragment(t,x,y,10,10);}
 public static void main(String[] args)throws Exception{
  check(Arrays.equals(ConversionRulesV46.size(4000,2000,1200,1200,true,false),new int[]{1200,600}),"aspect");
  check(Arrays.equals(ConversionRulesV46.size(100,50,1200,1200,true,false),new int[]{100,50}),"no upscale");
  check(Arrays.equals(ConversionRulesV46.size(100,50,1200,1200,false,true),new int[]{1200,1200}),"stretch");
  check(ConversionRulesV46.pages(401,"").size()==401,"no page cap");
  check(ConversionRulesV46.pages(401,"1-2,401").equals(Arrays.asList(0,1,400)),"range");
  try{ConversionRulesV46.pages(12,"3,3");throw new AssertionError("duplicate");}catch(IllegalArgumentException expected){}
  List<List<String>> rows=ConversionRulesV46.table(Arrays.asList(f("A",10,10),f("B",100,10),f("C",200,10),f("D",10,30),f("F",200,30)));
  check(rows.equals(Arrays.asList(Arrays.asList("A","B","C"),Arrays.asList("D","","F"))),"table: "+rows);
  File temp=File.createTempFile("tospik-text-v46",".pptx");
  try{
   OfficeDocuments.pptxText(temp,Arrays.asList("Türkçe & <metin>\nİkinci satır","00123"),true);
   try(ZipFile zip=new ZipFile(temp)){
    check(OfficeDocuments.elements(OfficeDocuments.xml(zip,"ppt/presentation.xml"),"sldId").size()==2,"slide count");
    check(OfficeDocuments.allText(OfficeDocuments.xml(zip,"ppt/slides/slide1.xml").getDocumentElement(),"t").contains("Türkçe & <metin>"),"editable text XML");
    check(zip.getEntry("ppt/media/image1.jpg")==null,"not raster");
    check(OfficeDocuments.first(OfficeDocuments.xml(zip,"ppt/presentation.xml"),"sldSz").getAttribute("cx").equals("12192000"),"wide");
   }
  }finally{temp.delete();}
  System.out.println("ConversionRulesV46Test OK");
 }
}
