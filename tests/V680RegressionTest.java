public class V680RegressionTest {
    static void require(boolean value,String message){if(!value)throw new AssertionError(message);}
    public static void main(String[] args) {
        require(WorkbenchRulesV680.tileCount(570,100,20)==4,"tile count");
        require(WorkbenchRulesV680.tileCount(570,1000,20)==1,"large watermark");
        require(WorkbenchRulesV680.tileCount(570,1,0)==12,"bounded repeats");
        int[] a=WorkbenchRulesV680.percentSize(6000,3000,100,true);
        require(a[0]==4096&&a[1]==2048,"cap without aspect distortion");
        int[] b=WorkbenchRulesV680.percentSize(800,1200,50,false);
        require(b[0]==400&&b[1]==600,"half size");
        int[] c=WorkbenchRulesV680.percentSize(800,1200,200,false);
        require(c[0]==800&&c[1]==1200,"no upscale");
        int[] d=WorkbenchRulesV680.percentSize(800,1200,200,true);
        require(d[0]==1600&&d[1]==2400,"intentional upscale");
        System.out.println("V680 geometry regression PASS");
    }
}
