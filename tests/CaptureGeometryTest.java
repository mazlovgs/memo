import java.util.Arrays;
import java.util.Random;
public class CaptureGeometryTest {
    static final int W=360,H=480;
    static final double[][] ACTUAL={{.047,.261},{.842,.268},{.851,.684},{.040,.683}};
    static final double[][] LIVE={{.032,.241},{.879,.273},{.854,.671},{.033,.665}};
    static void check(boolean b,String m){if(!b)throw new AssertionError(m);}
    static float[] synthetic(boolean folded){
        float[] p=new float[W*H]; Random rand=new Random(88);
        for(int y=0;y<H;y++)for(int x=0;x<W;x++){
            double xx=(double)x/(W-1),yy=(double)y/(H-1);boolean in=true;
            for(int i=0;i<4;i++){
                double[] a=ACTUAL[i],b=ACTUAL[(i+1)%4];
                if((b[0]-a[0])*(yy-a[1])-(b[1]-a[1])*(xx-a[0])<0)in=false;
            }
            double wood=143+13*Math.sin(x*.71+y*.14)+8*Math.sin(x*.18+y*.04);
            double val=in?195+3*Math.sin(y*.025):wood;
            if(in&&xx>.1&&xx<.31&&yy>.35&&yy<.48&&y%13<3)val=100;
            if(folded&&xx>.785&&yy>.26&&yy<.69)val=wood*.55+val*.45;
            p[y*W+x]=(float)(val+rand.nextInt(5)-2);
        }return p;
    }
    public static void main(String[] args) {
        check(CaptureGeometry.usableSeed(LIVE,220,6,610,813,562,750),"fresh matching live seed");
        check(!CaptureGeometry.usableSeed(LIVE,701,6,610,813,562,750),"stale rejected");
        check(!CaptureGeometry.usableSeed(LIVE,220,1,610,813,562,750),"unstable fallback rejected");
        check(CaptureGeometry.usableHint(LIVE,220,610,813,562,750),"fresh manual detection can guide redetection");
        check(!CaptureGeometry.usableSeed(LIVE,220,6,813,610,562,750),"orientation mismatch rejected");
        double[][] q=CaptureGeometry.refine(synthetic(false),null,W,H,LIVE);
        check(q.length==4,"envelope detected");double err=CaptureGeometry.maxDelta(q,ACTUAL);
        check(err<.025,"refined envelope mismatch "+err);
        q=CaptureGeometry.refine(synthetic(true),null,W,H,LIVE);
        check(q.length==4,"folded envelope detected");
        check(CaptureGeometry.maxDelta(q,ACTUAL)<.05,"folded envelope mismatch "+CaptureGeometry.maxDelta(q,ACTUAL)+" "+Arrays.deepToString(q));
        float[] blank=new float[W*H];Arrays.fill(blank,150);
        check(CaptureGeometry.refine(blank,null,W,H,LIVE).length==0,"flat background does not invent an edge");
        double[][] empty=new double[0][];
        check(CaptureGeometry.choose(LIVE,empty,empty)==LIVE,"failed photo detection retains fresh live quad");
        double[][] other={{.10,.10},{.5,.1},{.5,.4},{.1,.4}};
        check(CaptureGeometry.choose(LIVE,empty,other)==LIVE,"unrelated rectangle cannot override fresh quad");
        double[][] expanded={{.032,.190},{.879,.220},{.854,.730},{.033,.714}};
        check(CaptureGeometry.valid(expanded),"nearby expanded candidate is geometric");
        check(CaptureGeometry.choose(LIVE,empty,expanded)==LIVE,"trusted upper page rejects expansion into lower page");
        check(CaptureGeometry.choose(LIVE,empty,empty,false).length==0,"unstable hint alone cannot invent a crop");
        check(CaptureGeometry.choose(LIVE,empty,other,false)==other,"photo evidence preferred over unstable hint");
        check(CaptureGeometry.choose(empty,empty,other)==other,"no seed uses photo detection");
        check(CaptureGeometry.choose(empty,empty,empty).length==0,"no evidence does not invent quad");
        System.out.printf("Capture geometry tests passed (envelope max error %.4f normalized).%n",err);
    }
}
