import org.apache.pdfbox.pdmodel.*;
import org.apache.pdfbox.pdmodel.common.PDRectangle;
import org.apache.pdfbox.pdmodel.graphics.image.JPEGFactory;
import java.awt.image.BufferedImage;
import java.io.*;
public class V682ArchiveTest{
 public static void main(String[] args)throws Exception{
  File directory=new File(args[0]);directory.mkdirs();
  for(String profile:new String[]{"1b","2b","3b"}){
   try(PDDocument doc=new PDDocument();InputStream icc=new FileInputStream(profile.equals("1b")?args[2]:args[1])){
    PdfArchiveV682.initialize(doc,profile,icc);
    PDPage page=new PDPage(PDRectangle.A4);doc.addPage(page);
    BufferedImage image=new BufferedImage(200,280,BufferedImage.TYPE_INT_RGB);
    try(PDPageContentStream stream=new PDPageContentStream(doc,page)){
     stream.drawImage(JPEGFactory.createFromImage(doc,image),0,0,page.getMediaBox().getWidth(),page.getMediaBox().getHeight());
    }
    doc.save(new File(directory,profile+".pdf"));
   }
  }
  try(PDDocument doc=new PDDocument()){doc.addPage(new PDPage());doc.save(new File(directory,"ordinary.pdf"));}
 }
}
