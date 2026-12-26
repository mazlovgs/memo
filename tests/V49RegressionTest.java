import java.util.Arrays;
public final class V49RegressionTest {
    static void require(boolean v,String m){if(!v)throw new AssertionError(m);}
    static int p(int v){return 0xff000000|(v<<16)|(v<<8)|v;}
    static int[] apply(int[] src,int w,int h,String mode,double brightness,boolean inPlace){
        int[] original=src.clone(),dst=inPlace?original:new int[src.length];
        ScanToneV49.enhance(w,h,mode,1,brightness,new ScanToneV49.Rows(){
            public void read(int y,int[] row){System.arraycopy(original,y*w,row,0,w);}
            public void write(int y,int[] row){System.arraycopy(row,0,dst,y*w,w);}
        });return dst;
    }
    public static void main(String[] args){
        int w=240,h=200;int[] src=new int[w*h];
        for(int y=0;y<h;y++)for(int x=0;x<w;x++){
            int base=222+x*30/w;
            boolean text=y>=40&&y<160&&y%16<3&&x>=35&&x<205;
            src[y*w+x]=p(base-(text?27:0));
        }
        src[50*w+10]=0xff438ac2;
        for(String mode:new String[]{"paper","paper_gray","document","bw","mono"}){
            int[] out=apply(src,w,h,mode,0,true), reference=apply(src,w,h,mode,0,false);
            require(Arrays.equals(out,reference),"in-place buffer mismatch "+mode);
            int paper=ScanToneV49.luma(out[81*w+100]), ink=ScanToneV49.luma(out[80*w+100]);
            // Select a clean row 8px from the 3px-high stroke.
            paper=ScanToneV49.luma(out[88*w+100]);
            require(paper>220&&paper-ink>45,"faint ink contrast "+mode+" "+paper+" "+ink);
            if(mode.equals("bw"))for(int c:out)require(c==p(0)||c==p(255),"binary pixel");
            if(mode.equals("paper"))require((out[50*w+10]&255)-((out[50*w+10]>>>16)&255)>75,"color preserved");
            System.out.printf("%s paper=%d ink=%d contrast=%d%n",mode,paper,ink,paper-ink);
        }
        require(apply(new int[]{p(245)},1,1,"paper",0,true).length==1,"1 px");
        int dark=0,light=0;for(int a:apply(src,w,h,"bw",-.15,true))if(a==p(0))dark++;
        for(int a:apply(src,w,h,"bw",.15,true))if(a==p(0))light++;
        require(light<=dark,"brightness direction");
        for(int angle=-360;angle<=360;angle++){
            double a=PdfCanvasRulesV49.angle(angle);
            float[] bounds=PdfCanvasRulesV49.pose(595,842,565,800,400,120,a);
            require(bounds[0]-bounds[3]/2>=-.01&&bounds[0]+bounds[3]/2<=595.01,"horizontal "+angle);
            require(bounds[1]-bounds[4]/2>=-.01&&bounds[1]+bounds[4]/2<=842.01,"vertical "+angle);
        }
        float[] straight=PdfCanvasRulesV49.pose(600,800,60,80,100,30,0);
        require(Math.abs(straight[0]-110)<.01&&Math.abs(straight[1]-95)<.01,"legacy geometry");
        float[] b=PdfCanvasRulesV49.rectangle(600,800,.1,.2,.3,.04);
        require(Math.abs(b[0]-60)<.01&&Math.abs(b[3]-32)<.01,"OCR region");
        boolean rejected=false;try{PdfCanvasRulesV49.rectangle(600,800,.9,.2,.3,.04);}catch(IllegalArgumentException ex){rejected=true;}
        require(rejected,"out-of-page region rejected");
        System.out.println("V4.9 native rules PASS: 5 filters, buffer, color, brightness, 721 rotation angles, OCR bounds.");
    }
}
