public final class DocumentEnhancement {
    private DocumentEnhancement() {}
    private static int lum(int p) { return (77*((p>>>16)&255)+150*((p>>>8)&255)+29*(p&255))>>8; }
    private static int clip(int n) { return Math.min(255,Math.max(0,n)); }
    public static void sharpenRow(int[] prev,int[] mid,int[] next,int[] out) {
        int n=mid.length;
        System.arraycopy(mid,0,out,0,n);
        for(int x=1;x<n-1;x++) {
            int p=mid[x], l=lum(p);
            int blurred=(4*l+2*(lum(mid[x-1])+lum(mid[x+1])+lum(prev[x])+lum(next[x]))+
                    lum(prev[x-1])+lum(prev[x+1])+lum(next[x-1])+lum(next[x+1]))/16;
            int diff=l-blurred;
            if(Math.abs(diff)<4) continue;
            int delta=Math.max(-28,Math.min(28,(int)(diff*.65f)));
            out[x]=(p&0xff000000)|(clip(((p>>>16)&255)+delta)<<16)|(clip(((p>>>8)&255)+delta)<<8)|clip((p&255)+delta);
        }
    }
}
