import java.util.Arrays;
public class V675RegressionTest {
    static void require(boolean value,String label){if(!value)throw new AssertionError(label);}
    static int[] lines(int w,int h,boolean curved){
        int[] p=new int[w*h];Arrays.fill(p,0xffffffff);
        // Uneven line spacing avoids periodic projection ambiguity.
        for(int baseline:new int[]{50,78,115,157,205,232,269,310,359,399,447,474}){
            for(int x=12;x<w-12;x++){
                double n=2.0*x/(w-1)-1;
                int y=baseline+(curved?(int)Math.round(15*n*n):0);
                if((x/7)%3!=0)for(int dy=-1;dy<=1;dy++)p[(y+dy)*w+x]=0xff292929;
            }
        }
        return p;
    }
    public static void main(String[] args){
        int w=500,h=520;
        require(BookDewarpV675.estimate(lines(w,h,false),w,h)==null,"flat page untouched");
        int[] empty=new int[w*h];Arrays.fill(empty,0xffffffff);
        require(BookDewarpV675.estimate(empty,w,h)==null,"blank page untouched");
        double[] curve=BookDewarpV675.estimate(lines(w,h,true),w,h);
        require(curve!=null,"curved page detected");
        require(BookDewarpV675.offset(curve,.5)<-.009,"central curve direction");
        require(Math.abs(BookDewarpV675.offset(curve,0))<.001,"edge retained");
        System.out.println("V675 curve detection PASS");
    }
}
