import java.util.Arrays;
public class V704ColumnPlanTest {
    static void yes(boolean v,String s){if(!v)throw new AssertionError(s);}
    static void rect(int[] p,int w,int x,int y,int ww,int hh,int color){for(int j=y;j<y+hh;j++)Arrays.fill(p,j*w+x,j*w+x+ww,color);}
    static int[] text(boolean two){int w=500,h=600;int[] p=new int[w*h];Arrays.fill(p,0xffeeeeee);for(int y=100;y<490;y+=45){for(int x=35;x<200;x+=14)rect(p,w,x,y,8,7,0xff333333);if(two)for(int x=275;x<465;x+=14)rect(p,w,x,y,8,7,0xff333333);}return p;}
    public static void main(String[] args){
        int[] p=text(true);int[][] plan=OcrColumnPlanV704.plan(p,500,600,1500,1800);
        yes(plan.length==2&&plan[0][4]==6&&plan[1][4]==6,"two columns");
        yes(plan[0][0]==0&&plan[0][2]==plan[1][0]&&plan[0][2]+plan[1][2]==1500&&plan[0][3]==1800&&plan[1][3]==1800,"full coverage");
        rect(p,500,90,65,320,8,0xff222222);yes(OcrColumnPlanV704.plan(p,500,600,500,600).length==1,"spanning title protects");
        yes(OcrColumnPlanV704.plan(text(false),500,600,500,600).length==1,"single column");
        int[] form=text(true);for(int y:new int[]{175,265,355,445})rect(form,500,40,y,140,1,0xffd0d0d0);
        yes(OcrColumnPlanV704.plan(form,500,600,500,600).length==1,"faint form rules");
        int[] photo=text(true);rect(photo,500,275,200,190,180,0xff555555);yes(OcrColumnPlanV704.plan(photo,500,600,500,600).length==1,"photo block");
        int[] blank=new int[500*600];Arrays.fill(blank,-1);yes(OcrColumnPlanV704.plan(blank,500,600,500,600).length==1,"blank");
        Arrays.fill(blank,0x00000000);yes(OcrColumnPlanV704.plan(blank,500,600,500,600).length==1,"transparent");
        System.out.println("V704 column coverage / single / title / photo / blank PASS");
    }
}
