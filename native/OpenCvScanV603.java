// Offline contour proposals; the original Java detector remains a fallback.
import org.opencv.android.OpenCVLoader;
import org.opencv.core.*;
import org.opencv.imgproc.Imgproc;
import java.util.*;

public final class OpenCvScanV603 {
    private OpenCvScanV603(){}
    private static volatile Boolean ready;
    private static synchronized boolean available(){
        if(ready==null){
            try{ready=OpenCVLoader.initLocal();}catch(RuntimeException|LinkageError e){ready=false;}
        }
        return ready;
    }
    private static float[] rotate(float[] src,int w,int h,int r){
        if(src==null||r==0)return src;
        float[] dst=new float[src.length];
        for(int y=0;y<h;y++)for(int x=0;x<w;x++){
            int i=y*w+x;
            if(r==90)dst[x*h+h-1-y]=src[i];
            else if(r==180)dst[(h-1-y)*w+w-1-x]=src[i];
            else if(r==270)dst[(w-1-x)*h+y]=src[i];
            else return src;
        }
        return dst;
    }
    private static double[][] order(Point[] p,int w,int h){
        double cx=0,cy=0;for(Point a:p){cx+=a.x/4;cy+=a.y/4;}
        final double x0=cx,y0=cy;
        Arrays.sort(p,Comparator.comparingDouble(a->Math.atan2(a.y-y0,a.x-x0)));
        int first=0;for(int i=1;i<4;i++)if(p[i].x/w+p[i].y/h<p[first].x/w+p[first].y/h)first=i;
        double[][] q=new double[4][2];
        for(int j=0;j<4;j++){Point a=p[(first+j)%4];q[j][0]=a.x/(w-1);q[j][1]=a.y/(h-1);}
        return q;
    }
    private static void collect(Mat mask,int w,int h,List<double[][]> out){
        List<MatOfPoint> cs=new ArrayList<>();Mat tree=new Mat();
        try{
            Imgproc.findContours(mask,cs,tree,Imgproc.RETR_LIST,Imgproc.CHAIN_APPROX_SIMPLE);
            Map<MatOfPoint,Double> areas=new IdentityHashMap<>();
            for(MatOfPoint c:cs)areas.put(c,Imgproc.contourArea(c));
            cs.sort((a,b)->Double.compare(areas.get(b),areas.get(a)));
            int count=0;
            for(MatOfPoint c:cs){
                if(count++>=30||out.size()>=48)break;
                if(areas.get(c)<w*h*.17)break;
                MatOfPoint2f f=new MatOfPoint2f(c.toArray()),approx=new MatOfPoint2f();
                try{
                    double length=Imgproc.arcLength(f,true);
                    for(double eps:new double[]{.012,.025,.04}){
                        Imgproc.approxPolyDP(f,approx,length*eps,true);
                        if(approx.total()!=4)continue;
                        Point[] points=approx.toArray();
                        MatOfPoint poly=new MatOfPoint(points);
                        try{
                            if(!Imgproc.isContourConvex(poly))continue;
                            double[][] q=order(points,w,h);
                            if(CaptureGeometry.valid(q)&&ScanRankV603.area(q)>.20){
                                boolean duplicate=false;
                                for(double[][] previous:out)if(CaptureGeometry.maxDelta(previous,q)<.018){duplicate=true;break;}
                                if(!duplicate)out.add(q);
                            }
                        }finally{poly.release();}
                        break;
                    }
                }finally{f.release();approx.release();}
            }
        }finally{for(MatOfPoint c:cs)c.release();tree.release();}
    }
    private static void channel(float[] values,int w,int h,boolean chroma,Mat dst){
        byte[] p=new byte[w*h];
        for(int j=0;j<p.length;j++)p[j]=(byte)Math.max(0,Math.min(255,Math.round(values[j]+(chroma?128:0))));
        dst.put(0,0,p);
    }
    private static PageOutlineV476.Result proposal(float[] y,float[] cb,float[] cr,int w,int h){
        if(!available())return null;
        Mat gray=new Mat(h,w,CvType.CV_8UC1),smooth=new Mat(),edges=new Mat(),temp=new Mat(),closed=new Mat();
        Mat kernel=Imgproc.getStructuringElement(Imgproc.MORPH_RECT,new Size(3,3));
        List<double[][]> candidates=new ArrayList<>();
        try{
            channel(y,w,h,false,gray);
            Imgproc.GaussianBlur(gray,smooth,new Size(3,3),0);
            Imgproc.Canny(smooth,edges,28,82);
            for(float[] color:new float[][]{cb,cr}){
                if(color==null)continue;
                channel(color,w,h,true,gray);Imgproc.GaussianBlur(gray,smooth,new Size(3,3),0);
                Imgproc.Canny(smooth,temp,18,53);Core.bitwise_or(edges,temp,edges);
            }
            Imgproc.morphologyEx(edges,closed,Imgproc.MORPH_CLOSE,kernel);
            collect(closed,w,h,candidates);
            channel(y,w,h,false,gray);
            Imgproc.GaussianBlur(gray,smooth,new Size(5,5),0);
            Imgproc.threshold(smooth,temp,0,255,Imgproc.THRESH_BINARY|Imgproc.THRESH_OTSU);
            collect(temp,w,h,candidates);
            Core.bitwise_not(temp,temp);collect(temp,w,h,candidates);
            double[][] q=ScanRankV603.choose(y,cb,cr,w,h,candidates);
            return q==null?null:new PageOutlineV476.Result(q,true);
        }finally{gray.release();smooth.release();edges.release();temp.release();closed.release();kernel.release();}
    }
    public static PageOutlineV476.Result analyzeOriented(float[] y,float[] cb,float[] cr,int w,int h,int rotation,boolean live){
        int r=rotation==90||rotation==180||rotation==270?rotation:0;
        if(r!=0)return analyzeOriented(rotate(y,w,h,r),rotate(cb,w,h,r),rotate(cr,w,h,r),r==180?w:h,r==180?h:w,0,live);
        try{
            PageOutlineV476.Result p=proposal(y,cb,cr,w,h);
            if(p!=null)return p;
        }catch(RuntimeException|LinkageError ignored){/* Preserve existing scanning on unsupported devices. */}
        return live?PageOutlineV476.analyzeLiveOriented(y,cb,cr,w,h,0):PageOutlineV476.analyze(y,cb,cr,w,h);
    }
}
