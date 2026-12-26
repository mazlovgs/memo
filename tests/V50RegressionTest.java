import java.io.*;
import java.nio.file.*;
import java.util.*;
public final class V50RegressionTest {
 static void check(boolean b,String message){if(!b)throw new AssertionError(message);}
 public static void main(String[] args)throws Exception{
  for(int[] size:new int[][]{{2,2},{800,600},{1650,2200},{2200,1650}}){
   int[][] tiles=PdfEditorV50Rules.tiles(size[0],size[1]);
   check(tiles.length==4,"bounded tiles");
   for(int[] t:tiles)check(t[0]>=0&&t[1]>=0&&t[2]<=size[0]&&t[3]<=size[1]&&t[2]>t[0]&&t[3]>t[1],"tile bounds");
   for(int y=0;y<size[1];y+=23)for(int x=0;x<size[0];x+=23){
    boolean covered=false;for(int[] t:tiles)covered|=x>=t[0]&&x<t[2]&&y>=t[1]&&y<t[3];
    check(covered,"tile coverage");
   }
  }
  check(PdfEditorV50Rules.overlaps(new int[]{10,20,110,40},new int[]{12,21,107,39}),"same OCR line");
  check(!PdfEditorV50Rules.overlaps(new int[]{10,20,110,40},new int[]{10,39,110,59}),"adjacent line preserved");
  Path root=Files.createTempDirectory("tospik-v50");File src=root.resolve("source").toFile(),dest=root.resolve("copy").toFile();
  try{
   byte[] data=new byte[400000];new Random(50).nextBytes(data);Files.write(src.toPath(),data);
   PdfEditorV50Rules.copyVerified(src,dest);
   check(Arrays.equals(data,Files.readAllBytes(dest.toPath())),"archive contents");
   boolean refused=false;try{PdfEditorV50Rules.copyVerified(src,dest);}catch(IOException expected){refused=true;}
   check(refused&&Arrays.equals(data,Files.readAllBytes(dest.toPath())),"no overwrite");
   File empty=root.resolve("empty").toFile(),bad=root.resolve("bad").toFile();empty.createNewFile();
   refused=false;try{PdfEditorV50Rules.copyVerified(empty,bad);}catch(IOException expected){refused=true;}
   check(refused&&!bad.exists(),"empty file rejected");
   empty.delete();
  }finally{src.delete();dest.delete();Files.delete(root);}
  System.out.println("V5.0 PASS: OCR tile coverage, duplicate rejection, verified archive copy/no overwrite/empty rejection.");
 }
}
