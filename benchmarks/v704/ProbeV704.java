import java.awt.Graphics2D;
import java.awt.RenderingHints;
import java.awt.image.BufferedImage;
import java.io.File;
import javax.imageio.ImageIO;
/** Desktop bridge for the exact production Java planner/detail kernel. */
public class ProbeV704 {
    public static void main(String[] args)throws Exception{
        BufferedImage im=ImageIO.read(new File(args[1]));int w=im.getWidth(),h=im.getHeight();
        if(args[0].equals("plan")){
            double scale=Math.min(1,640.0/Math.max(w,h));int sw=Math.max(1,(int)(w*scale)),sh=Math.max(1,(int)(h*scale));
            BufferedImage sample=new BufferedImage(sw,sh,BufferedImage.TYPE_INT_ARGB);Graphics2D g=sample.createGraphics();g.setRenderingHint(RenderingHints.KEY_INTERPOLATION,RenderingHints.VALUE_INTERPOLATION_BILINEAR);g.drawImage(im,0,0,sw,sh,null);g.dispose();
            for(int[] s:OcrColumnPlanV704.plan(sample.getRGB(0,0,sw,sh,null,0,sw),sw,sh,w,h))System.out.printf("%d,%d,%d,%d,%d%n",s[0],s[1],s[2],s[3],s[4]);
        }else if(args[0].equals("detail")){
            int[] p=im.getRGB(0,0,w,h,null,0,w),q=p.clone(),a=new int[w],b=new int[w],c=new int[w],out=new int[w];long changed=0,delta=0;
            for(int y=1;y<h-1;y++){
                System.arraycopy(p,(y-1)*w,a,0,w);System.arraycopy(p,y*w,b,0,w);System.arraycopy(p,(y+1)*w,c,0,w);
                DocumentEnhancement.detailRowV704(a,b,c,out,false);System.arraycopy(out,0,q,y*w,w);
            }
            for(int i=0;i<p.length;i++){if(p[i]!=q[i])changed++;delta+=Math.abs((p[i]&255)-(q[i]&255));}
            BufferedImage result=new BufferedImage(w,h,BufferedImage.TYPE_INT_ARGB);result.setRGB(0,0,w,h,q,0,w);ImageIO.write(result,"png",new File(args[2]));
            System.out.printf("%d,%d,%.5f%n",changed,p.length,delta/(double)p.length);
        }else throw new IllegalArgumentException("mode");
    }
}
