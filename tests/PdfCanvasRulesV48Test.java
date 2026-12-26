public class PdfCanvasRulesV48Test {
    private static void close(double a,double b){if(Math.abs(a-b)>.01)throw new AssertionError(a+" != "+b);}
    private static void fail(Runnable r){boolean rejected=false;try{r.run();}catch(IllegalArgumentException ex){rejected=true;}if(!rejected)throw new AssertionError("Invalid input accepted");}
    public static void main(String[] args){
        for(float w:new float[]{300,595,842})for(float h:new float[]{200,595,842}){
            for(float ratio:new float[]{.2f,1f,5f}){
                float[] size=PdfCanvasRulesV48.imageSize(w,h,.9f,ratio);
                close(size[0]/size[1],ratio);
                for(float x:new float[]{0,w*.5f,w})for(float y:new float[]{0,h*.5f,h}){
                    float[] p=PdfCanvasRulesV48.place(w,h,x,y,size[0],size[1]);
                    if(p[0]<0||p[1]<0||p[0]+size[0]>w+.01||p[1]+size[1]>h+.01)throw new AssertionError("Out of page");
                }
            }
        }
        close(PdfCanvasRulesV48.fraction(.25,.1),.25);
        fail(()->PdfCanvasRulesV48.fraction(Double.NaN,0));
        fail(()->PdfCanvasRulesV48.fraction(1.1,0));
        fail(()->PdfCanvasRulesV48.place(300,400,0,0,301,20));
        int white=0xffeeeeee, stroke=0xffb5b5b5, colored=0xff8866ee;
        int[] prev={white,white,white,white,white},mid={white,stroke,white,colored,white},out=new int[5];
        DocumentEnhancement.inkRow(prev,mid,prev,out);
        if((out[1]&255)>145)throw new AssertionError("Faint stroke not strengthened");
        if(out[0]!=white||out[2]!=white||out[3]!=colored||mid[1]!=stroke)throw new AssertionError("Paper, color or input altered");
        int[] flat={0xffcccccc,0xffcccccc,0xffcccccc};
        int[] flatOut=new int[3];DocumentEnhancement.inkRow(flat,flat,flat,flatOut);
        if(!java.util.Arrays.equals(flat,flatOut))throw new AssertionError("Flat region changed");
        System.out.println("V4.8 PASS: 243 image placements, invalid input rejection, faint ink, unchanged paper/color.");
    }
}
