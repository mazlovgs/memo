import java.awt.*;
import java.awt.image.BufferedImage;
import java.util.*;
public class V705ObjectCounterTest {
    static void check(boolean b,String s){if(!b)throw new AssertionError(s);}
    static BufferedImage scene(int cols,int rows,boolean varied){
        BufferedImage im=new BufferedImage(640,480,BufferedImage.TYPE_INT_RGB);
        Graphics2D g=im.createGraphics();g.setColor(new Color(220,225,222));g.fillRect(0,0,640,480);
        for(int r=0;r<rows;r++)for(int c=0;c<cols;c++){
            int x=22+c*72,y=24+r*68;int d=varied?(c+r)%3*4:0;
            g.setColor(new Color(65+d,70+d,76+d));g.fillRoundRect(x+4,y+4,40,36,8,8);
            g.setColor(new Color(180+d,186+d,190+d));g.fillRoundRect(x+9,y+8,30,8,4,4);
            g.setColor(Color.WHITE);g.fillRect(x+12,y+23,9,10);g.setColor(new Color(100,110,120));g.fillRect(x+29,y+21,8,11);
        }
        g.setColor(new Color(50,60,70));g.fillRect(605,420,17,45);g.dispose();return im;
    }
    static ObjectCounterV705.Result run(BufferedImage im,int x,int y,int w,int h,double t){return ObjectCounterV705.count(im.getRGB(0,0,im.getWidth(),im.getHeight(),null,0,im.getWidth()),im.getWidth(),im.getHeight(),x,y,w,h,t);}
    public static void main(String[] args){
        for(int[] cfg:new int[][]{{6,5},{8,6},{1,1}}){
            BufferedImage im=scene(cfg[0],cfg[1],true);long now=System.nanoTime();ObjectCounterV705.Result r=run(im,22,24,48,44,.91);
            System.out.printf(Locale.US,"Grid %dx%d expected=%d found=%d time_ms=%.1f%n",cfg[0],cfg[1],cfg[0]*cfg[1],r.matches.size(),(System.nanoTime()-now)/1e6);
            check(!r.lowTexture&&!r.limited,"limited grid");check(r.matches.size()==cfg[0]*cfg[1],"count");
            Set<String> seen=new HashSet<>();for(ObjectCounterV705.Match m:r.matches){int c=(int)Math.round((m.cx()-46)/72),row=(int)Math.round((m.cy()-46)/68);check(c>=0&&c<cfg[0]&&row>=0&&row<cfg[1],"false positive");check(Math.abs(m.cx()-(46+c*72))<6&&Math.abs(m.cy()-(46+row*68))<6,"coordinate");check(seen.add(c+":"+row),"duplicate");}
        }
        BufferedImage flat=new BufferedImage(100,100,BufferedImage.TYPE_INT_RGB);
        check(run(flat,10,10,30,30,.91).lowTexture,"flat must refuse");
        boolean rejected=false;try{run(flat,98,98,30,30,.91);}catch(IllegalArgumentException ex){rejected=true;}check(rejected,"bounds");
        System.out.println("V705 offline exemplar matching / dedup / limits PASS");
    }
}
