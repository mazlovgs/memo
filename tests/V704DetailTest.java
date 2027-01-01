import java.util.Arrays;
public class V704DetailTest {
    static int p(int n){return 0xff000000|n<<16|n<<8|n;}
    static int value(int p){return p&255;}
    static void yes(boolean v,String s){if(!v)throw new AssertionError(s);}
    public static void main(String[] args){
        int[] flat=new int[13];Arrays.fill(flat,p(160));int[] out=new int[13];
        DocumentEnhancement.detailRowV704(flat,flat,flat,out,false);yes(Arrays.equals(flat,out),"flat unchanged");
        int[] edge={p(225),p(225),p(225),p(215),p(180),p(125),p(90),p(125),p(180),p(215),p(225),p(225),p(225)};
        int[] before=edge.clone(),pre=new int[13];
        DocumentEnhancement.detailRowV704(edge,edge,edge,out,false);
        DocumentEnhancement.detailRowV704(edge,edge,edge,pre,true);
        yes(Arrays.equals(before,edge),"source immutable");
        yes(value(out[6])<value(edge[6])&&value(out[3])>=value(edge[3]),"clearer stroke contrast");
        yes(value(out[6])<value(pre[6]),"explicit strength");
        for(int i=0;i<edge.length;i++)yes(Math.abs(value(edge[i])-value(out[i]))<=40,"bounded delta");
        int[] color={0xffa07050,0xffa07050,0xff705030,0xffa07050,0xffa07050};int[] co=new int[5];
        DocumentEnhancement.detailRowV704(color,color,color,co,false);
        int v=color[2],q=co[2];yes(((v>>>16)&255)-((v>>>8)&255)==((q>>>16)&255)-((q>>>8)&255),"chroma invariant");
        int[] transparent=color.clone();transparent[1]=0x00ffffff;DocumentEnhancement.detailRowV704(transparent,transparent,transparent,co,false);yes(co[2]==transparent[2]&&co[1]==transparent[1],"transparent edge protected");
        int[] noise={p(159),p(160),p(162),p(159),p(160)};DocumentEnhancement.detailRowV704(noise,noise,noise,co,false);yes(Arrays.equals(noise,co),"noise floor");
        System.out.println("V704 detail flat/noise/color/alpha/source/edge/strength PASS");
    }
}
