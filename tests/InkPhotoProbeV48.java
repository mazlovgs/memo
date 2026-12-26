import java.nio.file.*;
import java.util.*;
public class InkPhotoProbeV48 {
  private static int lum(int p){return (77*((p>>>16)&255)+150*((p>>>8)&255)+29*(p&255))>>8;}
  public static void main(String[] args)throws Exception{
    int images=0;long changed=0, eligible=0,sum=0;
    try(var files=Files.list(Path.of(args[0]))){
      for(Path path:files.filter(x->x.getFileName().toString().contains("480-normal")).sorted().toList()){
        String name=path.getFileName().toString();var m=java.util.regex.Pattern.compile("(\\d+)x(\\d+)\\.rgb").matcher(name);
        if(!m.find())continue;
        int w=Integer.parseInt(m.group(1)),h=Integer.parseInt(m.group(2));
        byte[] raw=Files.readAllBytes(path);
        if(raw.length!=w*h*3)throw new AssertionError("Invalid fixture");
        int[] pixels=new int[w*h];
        for(int i=0;i<pixels.length;i++)pixels[i]=0xff000000|((raw[i*3]&255)<<16)|((raw[i*3+1]&255)<<8)|(raw[i*3+2]&255);
        var model=DocumentEnhancement.PaperModel.fromSample(pixels,w,h);
        int[][] rows=new int[h][w];
        for(int y=0;y<h;y++){System.arraycopy(pixels,y*w,rows[y],0,w);model.enhanceRow(rows[y],y,w,h,true,1.15f,0f);}
        int[] out=new int[w];
        for(int y=1;y<h-1;y++){
          DocumentEnhancement.inkRow(rows[y-1],rows[y],rows[y+1],out);
          for(int x=1;x<w-1;x++){int old=lum(rows[y][x]),now=lum(out[x]);if(now>old)throw new AssertionError("Unexpected brightening");
            if(old>=250&&now!=old)throw new AssertionError("White changed");
            if(old!=now){changed++;sum+=old-now;}eligible++;}
        }
        images++;
      }
    }
    if(images==0||changed==0)throw new AssertionError("No real-photo data");
    System.out.printf("V4.8 real-photo ink probe: %d photos, %,d pixels checked, %,d local pixels strengthened, mean darkening %.2f/255 on changed pixels.%n",images,eligible,changed,(double)sum/changed);
  }
}
