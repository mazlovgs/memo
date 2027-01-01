import java.security.MessageDigest;
import java.io.*;
import java.util.zip.*;

/** Conservative image policy shared by Android compression and desktop tests. */
public final class CompressionPolicyV702 {
    private CompressionPolicyV702() {}
    public static boolean knownSrgb(byte[] profile) {
        if(profile==null || profile.length>65536)return false;
        try {
            StringBuilder s=new StringBuilder();
            for(byte b:MessageDigest.getInstance("SHA-256").digest(profile))s.append(String.format(java.util.Locale.ROOT,"%02x",b&255));
            String h=s.toString();
            return h.equals("eddaf344b5edea13269e0d20055f335610e5e0b6e33e6e536f2701bc18c5f7d5") ||
                   h.equals("0a8a33aea66a6f154a5642ebe168ef287e73265d9f7b51c42a45e6eedbacda7a") ||
                   h.equals("92ee9b685eeaa2e4486e84f0a64c5d7bba07da8e777e9f3a021753d0a067d26c");
        } catch(Exception e){return false;}
    }
    public static String digest(InputStream input,long limit) throws IOException {
        try {
            MessageDigest d=MessageDigest.getInstance("SHA-256");byte[] b=new byte[8192];long n=0;
            for(int count;(count=input.read(b))!=-1;){n+=count;if(n>limit)throw new IOException("Image exceeds digest budget");d.update(b,0,count);}
            StringBuilder hex=new StringBuilder();for(byte v:d.digest())hex.append(String.format(java.util.Locale.ROOT,"%02x",v&255));return hex.toString();
        }catch(java.security.NoSuchAlgorithmException e){throw new IOException(e);}
    }
    public static boolean sameBytes(InputStream a,InputStream b,long length) throws IOException {
        if(length<0||length>8*1024*1024)return false;
        DataInputStream aa=new DataInputStream(a),bb=new DataInputStream(b);byte[] x=new byte[8192],y=new byte[8192];
        while(length>0){int n=(int)Math.min(x.length,length);aa.readFully(x,0,n);bb.readFully(y,0,n);for(int i=0;i<n;i++)if(x[i]!=y[i])return false;length-=n;}
        return aa.read()==-1&&bb.read()==-1;
    }
    /** High-confidence color photograph candidate only. No monochrome scans,
     * flat graphics, text-rich screenshots or alpha images. Heuristic, not a classifier guarantee. */
    public static boolean photo(int[] p,int w,int h){
        if(w<32||h<32||p.length!=(long)w*h)return false;
        boolean[] bins=new boolean[4096]; int distinct=0,chroma=0,flat=0,edge=0,grad=0,extreme=0, pairs=0;
        for(int y=0;y<h;y++)for(int x=0;x<w;x++){
            int c=p[y*w+x],r=c>>16&255,g=c>>8&255,b=c&255;
            if((c>>>24)!=255)return false;
            int hi=Math.max(r,Math.max(g,b)),lo=Math.min(r,Math.min(g,b));
            if(hi-lo>24)chroma++; if(hi<25||lo>235)extreme++;
            int k=(r>>4)*256+(g>>4)*16+(b>>4);if(!bins[k]){bins[k]=true;distinct++;}
            if(x>0){int d=delta(c,p[y*w+x-1]);pairs++;if(d<=3)flat++;else if(d>=65)edge++;else if(d>=8)grad++;}
            if(y>0){int d=delta(c,p[(y-1)*w+x]);pairs++;if(d<=3)flat++;else if(d>=65)edge++;else if(d>=8)grad++;}
        }
        return distinct>=120 && chroma>.25*p.length && extreme<.30*p.length && flat<.55*pairs && edge<.24*pairs && grad>.22*pairs;
    }
    private static int delta(int a,int b){return Math.max(Math.abs((a>>16&255)-(b>>16&255)),Math.max(Math.abs((a>>8&255)-(b>>8&255)),Math.abs((a&255)-(b&255))));}
    public static byte[] deflate(byte[] decoded) throws IOException {
        if(decoded.length>16*1024*1024)throw new IOException("Image exceeds lossless budget");
        ByteArrayOutputStream out=new ByteArrayOutputStream(); Deflater d=new Deflater(9);
        try(DeflaterOutputStream z=new DeflaterOutputStream(out,d)){z.write(decoded);}finally{d.end();}
        return out.toByteArray();
    }
}
