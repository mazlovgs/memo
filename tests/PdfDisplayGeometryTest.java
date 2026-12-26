import java.util.Arrays;
public class PdfDisplayGeometryTest {
    private static void same(float[] a,float[] b) {
        if(a.length!=b.length)throw new AssertionError();
        for(int i=0;i<a.length;i++) if(Math.abs(a[i]-b[i])>0.001f)
            throw new AssertionError(Arrays.toString(a)+" != "+Arrays.toString(b));
    }
    private static float[] point(float[] m,float x,float y) {return new float[]{m[0]*x+m[2]*y+m[4],m[1]*x+m[3]*y+m[5]};}
    private static void bad(Runnable r) {try{r.run();}catch(IllegalArgumentException ex){return;}throw new AssertionError();}
    public static void main(String[] args) {
        float x=20,y=30,w=600,h=800;
        for(int r:new int[]{0,90,180,270}) {
            float[] m=PdfDisplayGeometry.matrix(x,y,w,h,r);
            float dw=r%180==0?w:h,dh=r%180==0?h:w;
            float minX=Float.POSITIVE_INFINITY,maxX=-minX,minY=minX,maxY=-minX;
            for(float[] p:new float[][]{point(m,0,0),point(m,dw,0),point(m,0,dh),point(m,dw,dh)}) {
                minX=Math.min(minX,p[0]);maxX=Math.max(maxX,p[0]);minY=Math.min(minY,p[1]);maxY=Math.max(maxY,p[1]);
            }
            same(new float[]{x,y,x+w,y+h},new float[]{minX,minY,maxX,maxY});
            float[] crop=PdfDisplayGeometry.crop(x,y,w,h,r,10,20,30,5);
            minX=Float.POSITIVE_INFINITY;maxX=-minX;minY=minX;maxY=-minX;
            for(float[] p:new float[][]{point(m,dw*.10f,dh*.05f),point(m,dw*.70f,dh*.05f),point(m,dw*.10f,dh*.80f),point(m,dw*.70f,dh*.80f)}) {
                minX=Math.min(minX,p[0]);maxX=Math.max(maxX,p[0]);minY=Math.min(minY,p[1]);maxY=Math.max(maxY,p[1]);
            }
            same(new float[]{minX,minY,maxX-minX,maxY-minY},crop);
            same(new float[]{x,y,w,h},PdfDisplayGeometry.crop(x,y,w,h,r,0,0,0,0));
        }
        same(new float[]{0,90,180,270},new float[]{PdfDisplayGeometry.rotation(360),PdfDisplayGeometry.rotation(450),PdfDisplayGeometry.rotation(-180),PdfDisplayGeometry.rotation(-90)});
        same(new float[]{15,250,485},new float[]{PdfDisplayGeometry.anchor(600,100,0,15),PdfDisplayGeometry.anchor(600,100,1,15),PdfDisplayGeometry.anchor(600,100,2,15)});
        bad(()->PdfDisplayGeometry.rotation(45));
        bad(()->PdfDisplayGeometry.crop(0,0,600,800,0,46,0,0,0));
        bad(()->PdfDisplayGeometry.matrix(0,0,0,800,0));
        System.out.println("PdfDisplayGeometryTest PASS: 4 rotations, nonzero origins, asymmetric crop, anchors, validation.");
    }
}
