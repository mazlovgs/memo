/** OCR-only grayscale contrast stretch. Does not modify saved images. */
public final class OcrContrastV678 {
    private OcrContrastV678(){}
    private static int gray(int color){return (((color>>>16)&255)*30+((color>>>8)&255)*59+(color&255)*11)/100;}
    public static boolean enhance(int[] pixels){
        if(pixels==null||pixels.length<64)return false;
        int[] hist=new int[256];
        for(int p:pixels)hist[gray(p)]++;
        int lo=percentile(hist,Math.max(1,pixels.length/500));
        int hi=percentile(hist,Math.max(1,(int)(pixels.length*.96)));
        // Do not turn blank/noisy pages into invented handwriting.
        if(hi-lo<14)return false;
        for(int i=0;i<pixels.length;i++){
            int v=Math.max(0,Math.min(255,(gray(pixels[i])-lo)*255/(hi-lo)));
            pixels[i]=0xff000000|(v<<16)|(v<<8)|v;
        }
        return true;
    }
    private static int percentile(int[] histogram,int target){
        int sum=0;
        for(int i=0;i<256;i++){sum+=histogram[i];if(sum>=target)return i;}
        return 255;
    }
}
