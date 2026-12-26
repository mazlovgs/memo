// Android-independent luminance detector; copied into the generated Android package by CI.
import java.util.ArrayList;
import java.util.Collections;
import java.util.Comparator;
import java.util.List;

public final class DocumentDetector {
    private DocumentDetector() {}
    private static final class P {
        final double x, y;
        P(double x, double y) { this.x=x; this.y=y; }
    }
    private static double cross(P a,P b,P c) {
        return (b.x-a.x)*(c.y-a.y)-(b.y-a.y)*(c.x-a.x);
    }
    private static double dist(P a,P b) { return Math.hypot(a.x-b.x,a.y-b.y); }
    private static double area(List<P> p) {
        double a=0;
        for(int i=0;i<p.size();i++) {
            P x=p.get(i), y=p.get((i+1)%p.size());
            a+=x.x*y.y-y.x*x.y;
        }
        return Math.abs(a)*.5;
    }
    private static List<P> hull(List<P> pts) {
        pts.sort(Comparator.comparingDouble((P p)->p.x).thenComparingDouble(p->p.y));
        List<P> h=new ArrayList<>();
        for(P p:pts) {
            while(h.size()>1 && cross(h.get(h.size()-2),h.get(h.size()-1),p)<=0) h.remove(h.size()-1);
            h.add(p);
        }
        int lower=h.size();
        for(int i=pts.size()-2;i>=0;i--) {
            P p=pts.get(i);
            while(h.size()>lower && cross(h.get(h.size()-2),h.get(h.size()-1),p)<=0) h.remove(h.size()-1);
            h.add(p);
        }
        if(h.size()>1) h.remove(h.size()-1);
        return h;
    }
    private static List<P> quad(List<P> h) {
        List<P> q=new ArrayList<>(h);
        while(q.size()>4) {
            double least=Double.POSITIVE_INFINITY; int at=0;
            for(int i=0;i<q.size();i++) {
                P a=q.get((i+q.size()-1)%q.size()), b=q.get(i), c=q.get((i+1)%q.size());
                double loss=Math.abs(cross(a,b,c));
                if(loss<least) { least=loss; at=i; }
            }
            q.remove(at);
        }
        return q;
    }
    private static float pixel(float[] l,int w,int h,double x,double y) {
        int xx=(int)Math.round(x), yy=(int)Math.round(y);
        if(xx<0||xx>=w||yy<0||yy>=h) return Float.NaN;
        return l[yy*w+xx];
    }
    // A genuine outline must have contrast along ALL four sides, not just texture inside.
    private static double score(List<P> q,List<P> hull,float[] l,int w,int h) {
        if(q.size()!=4) return -1;
        double a=area(q), fraction=a/(w*h);
        if(fraction<.085 || fraction>.94 || a/area(hull)<.89) return -1;
        double minSupport=1, totalSupport=0, totalContrast=0;
        int n=28;
        for(int i=0;i<4;i++) {
            P p=q.get(i), r=q.get((i+1)%4), s=q.get((i+2)%4);
            double len=dist(p,r), next=dist(r,s);
            if(len<Math.min(w,h)*.15 || next==0) return -1;
            double sin=cross(p,r,s)/(len*next);
            if(sin<.28) return -1;
            double margin=Math.max(3,Math.min(w,h)*.026);
            if(p.x<margin || p.y<margin || p.x>w-1-margin || p.y>h-1-margin) return -1;
            double nx=-(r.y-p.y)/len, ny=(r.x-p.x)/len;
            int hits=0, positive=0, negative=0; double contrast=0;
            for(int j=0;j<n;j++) {
                double t=.08+.84*(j+.5)/n;
                double x=p.x+(r.x-p.x)*t, y=p.y+(r.y-p.y)*t;
                double best=0;
                // Compensates for a one-pixel contour dilation and mild edge blur.
                for(int d=2;d<=7;d++) {
                    float in=pixel(l,w,h,x+nx*d,y+ny*d), out=pixel(l,w,h,x-nx*d,y-ny*d);
                    if(!Float.isNaN(in)&&!Float.isNaN(out) && Math.abs(in-out)>Math.abs(best)) best=in-out;
                }
                if(Math.abs(best)>=6) {
                    hits++; if(best>0)positive++; else negative++;
                    contrast+=Math.min(60,Math.abs(best));
                }
            }
            double support=(double)hits/n;
            if(support<.55 || Math.max(positive,negative)<hits*.62) return -1;
            minSupport=Math.min(minSupport,support); totalSupport+=support; totalContrast+=contrast/n;
        }
        // Prefer an actual page surface over a large, mixed background polygon.
        float[] interior=new float[49]; int pos=0;
        for(int iy=1;iy<=7;iy++) for(int ix=1;ix<=7;ix++) {
            double u=ix/8.0,v=iy/8.0;
            P a0=q.get(0),b0=q.get(1),c0=q.get(2),d0=q.get(3);
            double px=(1-v)*((1-u)*a0.x+u*b0.x)+v*((1-u)*d0.x+u*c0.x);
            double py=(1-v)*((1-u)*a0.y+u*b0.y)+v*((1-u)*d0.y+u*c0.y);
            interior[pos++]=pixel(l,w,h,px,py);
        }
        java.util.Arrays.sort(interior);
        double spread=interior[36]-interior[12];
        return fraction*.42 + minSupport*.95 + totalSupport*.15 + totalContrast*.002 - spread*.007;
    }
    // A long coherent edge inside a candidate can be the exposed edge of
    // another sheet. In that case do not take the live fast exit.
    private static boolean interiorSeam(List<P> q,float[] l,int w,int h) {
        if(q==null) return false;
        for(int axis=0;axis<2;axis++) for(int step=2;step<38;step++) for(int slope=-10;slope<=10;slope++) {
            double v=step/40.0; int hits=0, pos=0, neg=0;
            for(int j=0;j<24;j++) {
                double u=.12+.76*(j+.5)/24;
                double vv=v+(u-.5)*slope*.06;
                double a=axis==0?u:vv,b=axis==0?vv:u;
                P p=q.get(0),r=q.get(1),s=q.get(2),t=q.get(3);
                double x=(1-b)*((1-a)*p.x+a*r.x)+b*((1-a)*t.x+a*s.x);
                double y=(1-b)*((1-a)*p.y+a*r.y)+b*((1-a)*t.y+a*s.y);
                double d=axis==0?pixel(l,w,h,x,y+3)-pixel(l,w,h,x,y-3):pixel(l,w,h,x+3,y)-pixel(l,w,h,x-3,y);
                if(Math.abs(d)>=4){hits++;if(d>0)pos++;else neg++;}
                // A failed line cannot reach 13 hits even if every remaining sample matches.
                if(hits+23-j<13)break;
            }
            if(hits>=13 && Math.max(pos,neg)>=hits*.85) return true;
        }
        return false;
    }
    private static final class Candidate {
        double score=-1;
        List<P> quad=null;
        private List<P> testedQuad=null;
        private boolean seam=false;
        boolean hasSeam(float[] image,int w,int h) {
            // Detection keeps the same winning List until a better quad is
            // found. Do not resample thousands of lines for that same winner.
            if(quad!=testedQuad) {
                testedQuad=quad;
                seam=interiorSeam(quad,image,w,h);
            }
            return seam;
        }
    }
    private static void evaluate(boolean[] mask,boolean region,float[] smooth,int w,int h,int[] queue,Candidate result) {
        int n=w*h;
        boolean[] visited=new boolean[n];
            for(int start=0;start<n;start++) {
                if(!mask[start]||visited[start]) continue;
                int head=0,tail=0; visited[start]=true; queue[tail++]=start;
                int minX=w,maxX=0,minY=h,maxY=0;
                while(head<tail) {
                    int k=queue[head++],x=k%w,y=k/w;
                    minX=Math.min(minX,x); maxX=Math.max(maxX,x);
                    minY=Math.min(minY,y); maxY=Math.max(maxY,y);
                    for(int dy=-1;dy<=1;dy++) for(int dx=-1;dx<=1;dx++) {
                        int m=k+dy*w+dx;
                        if(mask[m]&&!visited[m]) {visited[m]=true; queue[tail++]=m;}
                    }
                }
                if(region && (tail<n*.065 || minX<=2 || minY<=2 || maxX>=w-3 || maxY>=h-3)) continue;
                if(tail<Math.min(w,h)*.5 || (maxX-minX)*(maxY-minY)<n*.085) continue;
                // Only outer extremes per row/column can belong to the convex hull.
                int[] left=new int[h],right=new int[h],top=new int[w],bottom=new int[w];
                java.util.Arrays.fill(left,w); java.util.Arrays.fill(right,-1);
                java.util.Arrays.fill(top,h); java.util.Arrays.fill(bottom,-1);
                for(int j=0;j<tail;j++) {
                    int x=queue[j]%w,y=queue[j]/w;
                    left[y]=Math.min(left[y],x);right[y]=Math.max(right[y],x);
                    top[x]=Math.min(top[x],y);bottom[x]=Math.max(bottom[x],y);
                }
                List<P> points=new ArrayList<>();
                for(int y=minY;y<=maxY;y++) if(right[y]>=0) {points.add(new P(left[y],y));points.add(new P(right[y],y));}
                for(int x=minX;x<=maxX;x++) if(bottom[x]>=0) {points.add(new P(x,top[x]));points.add(new P(x,bottom[x]));}
                List<P> hull=hull(points), q=quad(hull);
                double score=score(q,hull,smooth,w,h);
                if(region && tail<area(q)*.65) continue;
                if(score>result.score) {result.score=score;result.quad=q;}
            }
    }
    /**
     * Returns four normalized clockwise points starting at the upper-left,
     * or zero points when the outline is unconvincing.
     */
    // Gallery-only fallback for a page extending beyond the image boundaries.
    // Find a transition from textured background to a broad smooth surface.
    public static double[][] partialPage(float[] l, int w, int h) {
        if(w<40||h<80||l.length!=w*h)return new double[0][];
        double[] rough=new double[h];
        for(int y=1;y<h-1;y++) {
            int n=0;
            for(int x=2;x<w-2;x++) {
                if(Math.abs(l[y*w+x+1]-l[y*w+x-1])>13) n++;
            }
            rough[y]=(double)n/(w-4);
        }
        int band=Math.max(5,h/35), best=-1; double score=0;
        for(int y=h/10;y<h*45/100;y++) {
            double a=0,b=0,c=0;
            for(int j=0;j<band;j++){a+=rough[y-1-j];b+=rough[y+j];c+=rough[y+band+j];}
            a/=band;b/=band;c/=band;
            double v=a-Math.max(b,c);
            if(a>.12 && b<.065 && c<.085 && v>score){score=v;best=y;}
        }
        if(best<0||score<.085)return new double[0][];
        double top=(double)(best+Math.max(1,h/100))/h;
        return new double[][]{{0,top},{1,top},{1,1},{0,1}};
    }

    public static double[][] detect(float[] luma,int w,int h) {
        return detectInternal(luma,w,h,false);
    }
    /** Live-only early exit on a high-scoring four-edge candidate.
     * Full-resolution gallery / captured image search remains unchanged. */
    public static double[][] detectLive(float[] luma,int w,int h) {
        return detectInternal(luma,w,h,true);
    }
    private static double[][] detectInternal(float[] luma,int w,int h,boolean live) {
        if(w<32||h<32||luma.length!=w*h) return new double[0][];
        int n=w*h;
        float[] smooth=new float[n], grad=new float[n];
        for(int y=1;y<h-1;y++) for(int x=1;x<w-1;x++) {
            int k=y*w+x;
            smooth[k]=(4*luma[k]+2*(luma[k-1]+luma[k+1]+luma[k-w]+luma[k+w])
                +luma[k-w-1]+luma[k-w+1]+luma[k+w-1]+luma[k+w+1])/16f;
        }
        for(int y=2;y<h-2;y++) for(int x=2;x<w-2;x++) {
            int k=y*w+x;
            float dx=smooth[k+1]-smooth[k-1],dy=smooth[k+w]-smooth[k-w];
            grad[k]=Math.abs(dx)+Math.abs(dy);
        }
        Candidate result=new Candidate();
        int[] queue=new int[n];
        // Several gradient thresholds rather than assuming white paper on a dark background.
        for(int threshold:new int[]{32,18,9,5}) {
            boolean[] edge=new boolean[n];
            for(int y=3;y<h-3;y++) for(int x=3;x<w-3;x++) {
                int k=y*w+x;
                if(grad[k]>=threshold) edge[k]=true;
                // Bridge very small discontinuities without growing the contour outward.
                else if((grad[k-1]>=threshold&&grad[k+1]>=threshold)
                    ||(grad[k-w]>=threshold&&grad[k+w]>=threshold)) edge[k]=true;
            }
            evaluate(edge, false, smooth, w, h, queue, result);
            if(live && result.score>=1.55 && !result.hasSeam(smooth,w,h)) return normalized(result,w,h);
        }
        // Edge contours can join with wood grain or table seams. Independently
        // propose solid bright/dark regions, but still verify all four boundaries.
        int[] hist=new int[256]; int count=0;
        for(int y=3;y<h-3;y++) for(int x=3;x<w-3;x++) {
            hist[Math.max(0,Math.min(255,Math.round(smooth[y*w+x]))) ]++; count++;
        }
        int[] percentiles={30,45,55,65,75,85};
        java.util.TreeSet<Integer> levels=new java.util.TreeSet<>();
        for(int percentile:percentiles) {
            int sum=0;
            for(int level=0;level<256;level++) {
                sum+=hist[level];
                if(sum>=count*percentile/100) { levels.add(level); break; }
            }
        }
        // A small number of adaptively selected thresholds, plus useful
        // middle intensities. 3x3 majority suppresses thin background texture.
        // Midpoints between nearby histogram modes can separate stacked sheets
        // whose luminance differs only by a small shadow.
        for(int i=8;i<248;i++) {
            if(hist[i]<count*.008 || hist[i]<hist[i-1] || hist[i]<hist[i+1]) continue;
            for(int j=i+6;j<=Math.min(247,i+30);j++) {
                if(hist[j]>=count*.008 && hist[j]>=hist[j-1] && hist[j]>=hist[j+1]) {
                    levels.add((i+j)/2); break;
                }
            }
        }
        levels.add(112); levels.add(160); levels.add(170); levels.add(180); levels.add(190); levels.add(200);
        int lastLevel=-20;
        for(int level:levels) {
            if(level-lastLevel<3) continue;
            lastLevel=level;
            for(boolean bright:new boolean[]{true,false}) {
                boolean[] raw=new boolean[n], mask=new boolean[n];
                for(int y=2;y<h-2;y++)for(int x=2;x<w-2;x++) {
                    int k=y*w+x; raw[k]=bright?smooth[k]>=level:smooth[k]<level;
                }
                for(int y=2;y<h-2;y++)for(int x=2;x<w-2;x++) {
                    int k=y*w+x, votes=0;
                    if(raw[k-w-1])votes++; if(raw[k-w])votes++; if(raw[k-w+1])votes++;
                    if(raw[k-1])votes++; if(raw[k])votes++; if(raw[k+1])votes++;
                    if(raw[k+w-1])votes++; if(raw[k+w])votes++; if(raw[k+w+1])votes++;
                    mask[k]=votes>=6;
                }
                evaluate(mask, true, smooth, w, h, queue, result);
                if(live && result.score>=1.55 && !result.hasSeam(smooth,w,h)) return normalized(result,w,h);
            }
        }
        if(result.quad==null || result.hasSeam(smooth,w,h)) independentEdges(smooth,w,h,result);
        return normalized(result,w,h);
    }

    // Independent straight-edge proposals: connected contours are not required.
    private static final class Line {
        final double a,b,r; final int votes;
        Line(double a,double b,double r,int votes){this.a=a;this.b=b;this.r=r;this.votes=votes;}
    }
    private static P intersect(Line a,Line b){
        double d=a.a*b.b-a.b*b.a;
        if(Math.abs(d)<.35)return null;
        return new P((a.r*b.b-a.b*b.r)/d,(a.a*b.r-a.r*b.a)/d);
    }
    private static void independentEdges(float[] l,int w,int h,Candidate result){
        int radius=(int)Math.ceil(Math.hypot(w,h)), bins=2*radius+1, angles=90;
        int[][] votes=new int[angles][bins]; double[] cs=new double[angles],sn=new double[angles];
        for(int t=0;t<angles;t++){cs[t]=Math.cos(t*Math.PI/angles);sn[t]=Math.sin(t*Math.PI/angles);}
        for(int y=4;y<h-4;y++)for(int x=4;x<w-4;x++){
            int k=y*w+x; double dx=l[k+1]-l[k-1],dy=l[k+w]-l[k-w];
            if(Math.hypot(dx,dy)<4)continue;
            int a=(int)Math.round(Math.atan2(dy,dx)*angles/Math.PI);
            for(int j=-3;j<=3;j++){int t=Math.floorMod(a+j,angles);int r=(int)Math.round(x*cs[t]+y*sn[t])+radius;votes[t][r]++;}
        }
        List<Line> lines=new ArrayList<>();
        for(int t=0;t<angles;t++)for(int r=2;r<bins-2;r++){
            int v=votes[t][r]; if(v<Math.min(w,h)*.13)continue;
            if(v<votes[t][r-1]||v<votes[t][r+1])continue;
            lines.add(new Line(cs[t],sn[t],r-radius,v));
        }
        lines.sort((a,b)->Integer.compare(b.votes,a.votes));
        List<Line> chosen=new ArrayList<>();
        for(Line a:lines){boolean duplicate=false;for(Line b:chosen){double dot=a.a*b.a+a.b*b.b;if(Math.abs(dot)>.995&&Math.abs(a.r-Math.copySign(1,dot)*b.r)<8){duplicate=true;break;}}
            if(!duplicate)chosen.add(a);if(chosen.size()>=24)break;}
        Candidate best=new Candidate();
        for(int i=0;i<chosen.size();i++)for(int j=i+1;j<chosen.size();j++){
            Line a=chosen.get(i),b=chosen.get(j);if(Math.abs(a.a*b.a+a.b*b.b)<.88)continue;
            for(int k=0;k<chosen.size();k++)for(int m=k+1;m<chosen.size();m++){
                Line c=chosen.get(k),d=chosen.get(m);if(Math.abs(c.a*d.a+c.b*d.b)<.88||Math.abs(a.a*c.a+a.b*c.b)>.65)continue;
                P p=intersect(a,c),q=intersect(b,c),r=intersect(b,d),s=intersect(a,d);if(p==null||q==null||r==null||s==null)continue;
                List<P> quad=hull(new ArrayList<>(java.util.Arrays.asList(p,q,r,s)));if(quad.size()!=4)continue;
                double value=score(quad,quad,l,w,h);if(value<=best.score)continue;
                if(interiorSeam(quad,l,w,h))continue;
                best.score=value;best.quad=quad;
            }
        }
        if(best.quad!=null&&(result.quad==null||result.hasSeam(l,w,h)||best.score>result.score+.12)){result.quad=best.quad;result.score=best.score;}
    }

    private static double[][] normalized(Candidate result,int w,int h) {
        List<P> winner=result.quad;
        if(winner==null) return new double[0][];
        int at=0;
        for(int i=1;i<4;i++) if(winner.get(i).x/w+winner.get(i).y/h < winner.get(at).x/w+winner.get(at).y/h) at=i;
        Collections.rotate(winner,-at);
        double[][] out=new double[4][2];
        for(int i=0;i<4;i++) {out[i][0]=winner.get(i).x/(w-1);out[i][1]=winner.get(i).y/(h-1);}
        return out;
    }
}
