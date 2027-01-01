import java.awt.*;
import java.awt.image.BufferedImage;
import java.util.*;
public class V706CountShapeTest {
 public static void main(String[] args){
  BufferedImage im=new BufferedImage(600,420,BufferedImage.TYPE_INT_RGB);
  Graphics2D g=im.createGraphics();g.setColor(Color.GRAY);g.fillRect(0,0,600,420);
  for(int r=0;r<5;r++)for(int c=0;c<7;c++){
   int x=20+c*80,y=20+r*75;g.setColor(Color.BLACK);g.fillRoundRect(x+4,y+4,48,48,8,8);
   g.setColor(Color.WHITE);g.setFont(new Font("SansSerif",Font.BOLD,22));g.drawString(""+(char)('A'+(r*7+c)%26),x+19,y+36);
  }g.dispose();int[] pix=im.getRGB(0,0,600,420,null,0,600);
  long t=System.nanoTime();var normal=ObjectCounterV705.count(pix,600,420,20,20,56,56,.91);var shape=ObjectCounterV705.count(pix,600,420,20,20,56,56,.91,true);
  System.out.printf("synthetic varied glyph keys expected=35 normal=%d outer=%d elapsed_ms=%.1f%n",normal.matches.size(),shape.matches.size(),(System.nanoTime()-t)/1e6);
  if(shape.lowTexture||shape.limited||shape.matches.size()!=35)throw new AssertionError("shape count");
  Set<String> seen=new HashSet<>();for(var m:shape.matches){int c=(int)Math.round((m.cx()-48)/80),r=(int)Math.round((m.cy()-48)/75);if(c<0||c>=7||r<0||r>=5||Math.abs(m.cx()-(48+c*80))>7||Math.abs(m.cy()-(48+r*75))>7||!seen.add(c+":"+r))throw new AssertionError("coordinates");}
 }
}
