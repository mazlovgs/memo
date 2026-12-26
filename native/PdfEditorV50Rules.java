/** Bounded OCR tile geometry and duplicate suppression. No Android dependency. */
public final class PdfEditorV50Rules {
    private PdfEditorV50Rules(){}
    public static int[][] tiles(int w,int h){
        if(w<2||h<2||w>10000||h>10000)throw new IllegalArgumentException("Invalid dimensions");
        int x=w/2,y=h/2,px=Math.max(1,w/10),py=Math.max(1,h/10);
        return new int[][]{{0,0,Math.min(w,x+px),Math.min(h,y+py)},
            {Math.max(0,x-px),0,w,Math.min(h,y+py)},
            {0,Math.max(0,y-py),Math.min(w,x+px),h},
            {Math.max(0,x-px),Math.max(0,y-py),w,h}};
    }
    public static boolean overlaps(int[] a,int[] b){
        if(a.length!=4||b.length!=4)throw new IllegalArgumentException("Invalid rectangle");
        double aw=Math.max(0,a[2]-a[0]),ah=Math.max(0,a[3]-a[1]);
        double bw=Math.max(0,b[2]-b[0]),bh=Math.max(0,b[3]-b[1]);
        double i=(double)Math.max(0,Math.min(a[2],b[2])-Math.max(a[0],b[0]))*
            Math.max(0,Math.min(a[3],b[3])-Math.max(a[1],b[1]));
        double smaller=Math.min(aw*ah,bw*bh);
        return smaller>0&&i/smaller>=0.70;
    }
    /** Copy to a new private destination, flush, and independently verify bytes. */
    public static void copyVerified(java.io.File source,java.io.File destination) throws java.io.IOException {
        if(!source.isFile()||source.length()<=0||source.getCanonicalFile().equals(destination.getCanonicalFile()))
            throw new java.io.IOException("Invalid source");
        if(!destination.createNewFile())throw new java.io.IOException("Destination already exists");
        boolean ok=false;
        try {
            long length=source.length(),copied=0;
            java.security.MessageDigest original=digest(),actual=digest();
            byte[] buffer=new byte[65536];
            try(java.io.FileInputStream in=new java.io.FileInputStream(source);
                java.io.FileOutputStream out=new java.io.FileOutputStream(destination)){
                for(int n;(n=in.read(buffer))!=-1;){out.write(buffer,0,n);original.update(buffer,0,n);copied+=n;}
                out.flush();out.getFD().sync();
            }
            if(length!=copied||source.length()!=length||destination.length()!=length)
                throw new java.io.IOException("File size changed during copy");
            try(java.io.FileInputStream in=new java.io.FileInputStream(destination)){
                for(int n;(n=in.read(buffer))!=-1;)actual.update(buffer,0,n);
            }
            if(!java.security.MessageDigest.isEqual(original.digest(),actual.digest()))
                throw new java.io.IOException("File verification failed");
            ok=true;
        }finally{if(!ok)destination.delete();}
    }
    private static java.security.MessageDigest digest(){
        try{return java.security.MessageDigest.getInstance("SHA-256");}
        catch(java.security.NoSuchAlgorithmException e){throw new IllegalStateException(e);}
    }
}