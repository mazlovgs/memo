import java.util.Random;
public class DocumentDetectorTest {
    static final int W=240,H=320;
    static float[] image(double[][] q,int bg,int fg,boolean text) {
        float[] image=new float[W*H]; Random rand=new Random(19);
        for(int y=0;y<H;y++) for(int x=0;x<W;x++) {
            boolean inside=true;
            for(int k=0;k<4;k++) {
                double[] a=q[k],b=q[(k+1)%4];
                if((b[0]-a[0])*(y-a[1])-(b[1]-a[1])*(x-a[0])<0) inside=false;
            }
            int value=inside?fg:bg;
            if(text&&inside&&x>75&&x<165&&y>95&&y<230&&y%17<2)value=75;
            image[y*W+x]=value+rand.nextInt(7)-3;
        }
        return image;
    }
    static void expect(String name,double[][] q,int bg,int fg,boolean text) {
        double[][] out=DocumentDetector.detect(image(q,bg,fg,text),W,H);
        if(out.length!=4) throw new AssertionError(name+": no quad");
        double max=0;
        for(int i=0;i<4;i++) max=Math.max(max,Math.hypot(out[i][0]*(W-1)-q[i][0],out[i][1]*(H-1)-q[i][1]));
        if(max>9) throw new AssertionError(name+": corner error "+max);
        System.out.printf("%s: max corner error %.1f px%n",name,max);
    }
    static void expectPaperCorrection() {
        int w=128,h=112;
        int[] sample=new int[w*h];
        // White paper under a gradual warm shadow, with colored print and dark text.
        for(int y=0;y<h;y++) for(int x=0;x<w;x++) {
            int v=145+90*x/(w-1);
            int r=Math.min(255,v+14),g=v,b=v-12;
            if(y>=50 && y<53 && x>=14 && x<114) r=g=b=32;
            if(y>=65 && y<69 && x>=45 && x<55) { r=145;g=42;b=37; }
            sample[y*w+x]=0xff000000|(r<<16)|(g<<8)|b;
        }
        DocumentEnhancement.PaperModel model=DocumentEnhancement.PaperModel.fromSample(sample,w,h);
        int[] left=java.util.Arrays.copyOfRange(sample,20*w,21*w);
        model.enhanceRow(left,20,w,h,false,1f,0f);
        int darkSide=(left[12]>>8)&255, brightSide=(left[115]>>8)&255;
        if(darkSide<225 || brightSide<225 || Math.abs(darkSide-brightSide)>20)
            throw new AssertionError("Uneven paper correction: "+darkSide+" / "+brightSide);
        int[] text=java.util.Arrays.copyOfRange(sample,51*w,52*w);
        model.enhanceRow(text,51,w,h,false,1f,0f);
        if(((text[34]>>8)&255)>75) throw new AssertionError("Dark print was washed out.");
        int[] color=java.util.Arrays.copyOfRange(sample,66*w,67*w);
        model.enhanceRow(color,66,w,h,false,1f,0f);
        int red=(color[48]>>>16)&255, green=(color[48]>>>8)&255;
        if(red-green<65) throw new AssertionError("Colored print lost its color.");
        model.enhanceRow(color,66,w,h,true,1f,0f);
        int p=color[48];
        if(((p>>>16)&255)!=((p>>>8)&255) || ((p>>>8)&255)!=(p&255))
            throw new AssertionError("Gray mode is not gray.");
        System.out.printf("Paper correction: shadow=%d, light=%d; dark text and color retained.%n",darkSide,brightSide);
    }
    public static void main(String[] args) {
        expectPaperCorrection();
        double[][] q={{36,44},{201,57},{187,279},{45,264}};
        expect("white paper / dark surface",q,60,225,true);
        expect("blank paper / pale surface",q,205,232,false);
        expect("dark card / bright surface",q,218,58,false);
        expect("strong perspective",new double[][]{{66,42},{196,82},{218,266},{28,285}},65,245,true);
        expect("large document",new double[][]{{9,14},{230,18},{229,303},{12,300}},155,228,false);
        float[] textured=image(q,130,221,true);
        for(int y=0;y<H;y++) for(int x=0;x<W;x++) {
            int k=y*W+x;
            if(textured[k]<160 && textured[k]>90)
                textured[k]+=18*Math.sin(y*.23+x*.035)+9*Math.sin(y*.7+x*.13);
        }
        double[][] texturedQuad=DocumentDetector.detect(textured,W,H);
        if(texturedQuad.length!=4) throw new AssertionError("textured surface: no quad");
        double texturedError=0;
        for(int i=0;i<4;i++) texturedError=Math.max(texturedError,
            Math.hypot(texturedQuad[i][0]*(W-1)-q[i][0],texturedQuad[i][1]*(H-1)-q[i][1]));
        if(texturedError>9) throw new AssertionError("textured surface: corner error "+texturedError);
        System.out.printf("textured surface: max corner error %.1f px%n",texturedError);
        double[][] clipped={{-25,44},{201,57},{187,279},{-16,264}};
        if(DocumentDetector.detect(image(clipped,60,225,true),W,H).length!=0)
            throw new AssertionError("clipped page detected");
        System.out.println("Clipped page rejected.");
        float[] uniform=new float[W*H]; java.util.Arrays.fill(uniform,205);
        if(DocumentDetector.detect(uniform,W,H).length!=0) throw new AssertionError("flat scene detected");
        for(int y=0;y<H;y++)for(int x=0;x<W;x++) uniform[y*W+x]=Math.hypot(x-120,y-160)<86?230:70;
        if(DocumentDetector.detect(uniform,W,H).length!=0) throw new AssertionError("circle detected");
        System.out.println("Flat and circular scenes rejected.");
    }
}
