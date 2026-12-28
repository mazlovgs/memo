import java.util.*;
public class ScanRankV603Test {
    static double[][] q(int l,int t,int r,int b,int w,int h){
        return new double[][]{{l/(double)(w-1),t/(double)(h-1)},{r/(double)(w-1),t/(double)(h-1)},{r/(double)(w-1),b/(double)(h-1)},{l/(double)(w-1),b/(double)(h-1)}};
    }
    static void rect(float[] a,int w,int l,int t,int r,int b,float v){
        for(int y=t;y<=b;y++)for(int x=l;x<=r;x++)a[y*w+x]=v;
    }
    public static void main(String[] args){
        int w=240,h=240;
        float[] y=new float[w*h];Arrays.fill(y,50);
        double[][] outer=q(25,25,215,215,w,h),inner=q(55,50,185,185,w,h);
        rect(y,w,25,25,215,215,230);
        rect(y,w,51,46,189,189,130);
        rect(y,w,55,50,185,185,245);
        double[][] found=ScanRankV603.choose(y,null,null,w,h,Arrays.asList(outer,inner));
        if(found!=inner)throw new AssertionError("raised foreground sheet");
        rect(y,w,25,25,215,215,20);rect(y,w,55,50,185,185,230);
        found=ScanRankV603.choose(y,null,null,w,h,Arrays.asList(inner,outer));
        if(found!=outer)throw new AssertionError("physical bezel");
        Arrays.fill(y,100);
        found=ScanRankV603.choose(y,null,null,w,h,Arrays.asList(inner,outer));
        if(found!=null)throw new AssertionError("no physical outline");
        System.out.println("ScanRankV603 PASS");
    }
}
