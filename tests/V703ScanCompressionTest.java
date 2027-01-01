import java.awt.*;
import java.awt.image.BufferedImage;
import java.io.*;
import java.util.Random;
import javax.imageio.*;
import javax.imageio.stream.ImageOutputStream;

public final class V703ScanCompressionTest {
    private static void require(boolean value,String msg){if(!value)throw new AssertionError(msg);}
    public static BufferedImage synthetic(){
        int w=810,h=1080;BufferedImage image=new BufferedImage(w,h,BufferedImage.TYPE_INT_RGB);
        Random r=new Random(703);
        for(int y=0;y<h;y++)for(int x=0;x<w;x++){
            int l=Math.max(0,Math.min(255,195+(int)(11*Math.sin(x*.006)+9*Math.cos(y*.008))+r.nextInt(17)-8));
            image.setRGB(x,y,0xff000000|(l<<16)|(Math.max(0,l-3)<<8)|Math.max(0,l-10));
        }
        Graphics2D g=image.createGraphics();g.setRenderingHint(RenderingHints.KEY_TEXT_ANTIALIASING,RenderingHints.VALUE_TEXT_ANTIALIAS_ON);
        g.setColor(new Color(44,55,66));g.setFont(new Font("SansSerif",Font.BOLD,22));g.drawString("SYNTHETIC SCANNED DOCUMENT",52,74);
        g.setColor(new Color(216,181,64));g.fillRect(50,101,710,64);
        g.setColor(Color.BLACK);g.setFont(new Font("Serif",Font.PLAIN,14));
        for(int y=135;y<920;y+=21)g.drawString("Sample document 1234567890   Example small text and table row",55,y);
        g.setColor(new Color(30,75,137));g.setStroke(new BasicStroke(2));g.drawOval(530,925,185,69);g.drawLine(560,960,674,938);g.drawLine(570,970,660,949);
        g.dispose();return image;
    }
    public static boolean scan(BufferedImage image){
        BufferedImage thumb=new BufferedImage(Math.min(256,image.getWidth()),Math.min(256,image.getHeight()),BufferedImage.TYPE_INT_RGB);
        Graphics2D g=thumb.createGraphics();g.setRenderingHint(RenderingHints.KEY_INTERPOLATION,RenderingHints.VALUE_INTERPOLATION_BILINEAR);g.drawImage(image,0,0,thumb.getWidth(),thumb.getHeight(),null);g.dispose();
        return ScanCompressionV703.scanLike(thumb.getRGB(0,0,thumb.getWidth(),thumb.getHeight(),null,0,thumb.getWidth()),thumb.getWidth(),thumb.getHeight());
    }
    public static byte[] jpeg(BufferedImage image,int quality)throws IOException{
        ByteArrayOutputStream bytes=new ByteArrayOutputStream();ImageWriter writer=ImageIO.getImageWritersByFormatName("jpeg").next();
        try(ImageOutputStream stream=ImageIO.createImageOutputStream(bytes)){
            writer.setOutput(stream);ImageWriteParam p=writer.getDefaultWriteParam();p.setCompressionMode(ImageWriteParam.MODE_EXPLICIT);p.setCompressionQuality(quality/100f);writer.write(null,new IIOImage(image,null,null),p);stream.flush();
        }finally{writer.dispose();}
        return bytes.toByteArray();
    }
    public static ScanCompressionV703.Quality score(BufferedImage a,BufferedImage b){
        require(a.getWidth()==b.getWidth()&&a.getHeight()==b.getHeight(),"dimension mismatch");int w=a.getWidth(),h=a.getHeight();int stride=Math.max(1,(int)Math.ceil(Math.sqrt((double)w*h/1_000_000.0)));
        ScanCompressionV703.Quality q=new ScanCompressionV703.Quality();int[] x=new int[w],y=new int[w],nextX=new int[w],nextY=new int[w];
        for(int row=0;row<h-1;row+=stride){a.getRGB(0,row,w,1,x,0,w);b.getRGB(0,row,w,1,y,0,w);a.getRGB(0,row+1,w,1,nextX,0,w);b.getRGB(0,row+1,w,1,nextY,0,w);q.rows(x,y,nextX,nextY,stride);}return q;
    }
    public static void main(String[] args)throws Exception{
        double[] a=ScanCompressionV703.multiply(new double[]{1,0,0,-1,0,1080},new double[]{810,0,0,-1080,0,1080});
        require(ScanCompressionV703.covers(a,0,0,810,1080,.85),"full-page scan geometry rejected");
        require(ScanCompressionV703.covers(new double[]{0,1080,-810,0,810,0},0,0,810,1080,.85),"rotated geometry rejected");
        require(!ScanCompressionV703.covers(new double[]{810,0,0,1080,400,0},0,0,810,1080,.85),"partial image accepted");
        require(!ScanCompressionV703.covers(new double[]{810,12,0,1080,0,0},0,0,810,1080,.85),"sheared image accepted");
        require(!ScanCompressionV703.covers(new double[]{81,0,0,108,0,0},0,0,810,1080,.85),"logo accepted");
        require(!ScanCompressionV703.covers(new double[]{1620,0,0,2160,0,0},0,0,810,1080,.85),"cropped oversize image accepted");
        BufferedImage im=synthetic();require(scan(im),"textured synthetic scan not recognized");
        BufferedImage flat=new BufferedImage(256,256,BufferedImage.TYPE_INT_RGB);Graphics2D g=flat.createGraphics();g.setColor(Color.WHITE);g.fillRect(0,0,256,256);g.setColor(Color.BLACK);g.fillRect(20,20,180,180);g.dispose();require(!scan(flat),"flat graphic accepted");
        require(!score(im,new BufferedImage(im.getWidth(),im.getHeight(),BufferedImage.TYPE_INT_RGB)).accepted(),"destroyed document passed quality gate");
        require(score(im,im).accepted(),"identical image rejected");
        boolean accepted=false;
        for(int q:new int[]{84,90,98}){
            byte[] out=jpeg(im,q);ScanCompressionV703.Quality score=score(im,ImageIO.read(new ByteArrayInputStream(out)));
            if(score.accepted()){accepted=true;require(out.length<im.getWidth()*im.getHeight()*3/2,"no meaningful scan compression");break;}
        }
        require(accepted,"no acceptable scan candidate");
        require(ScanCompressionV703.quality("low",40)>ScanCompressionV703.quality("medium",40)&&ScanCompressionV703.quality("medium",40)>ScanCompressionV703.quality("high",40),"profile order");
        require(ScanCompressionV703.quality("custom",40)==82&&ScanCompressionV703.quality("lossless",40)==100,"quality floor");
        System.out.println("V703 scan geometry, synthetic scanned-document JPEG, graphics rejection, edge/color quality and profile policy PASS");
    }
}
