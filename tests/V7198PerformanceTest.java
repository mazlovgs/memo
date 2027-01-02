import java.io.File;
import java.nio.file.Files;
public class V7198PerformanceTest {
    static void check(boolean b){if(!b)throw new AssertionError();}
    public static void main(String[] args)throws Exception{
        File f=File.createTempFile("preview", ".pdf");
        try{
            Files.write(f.toPath(),new byte[]{1});
            PreviewQueueV717.Cache c=new PreviewQueueV717.Cache(10);
            long g=c.generation();
            var a=PreviewQueueV717.Cache.key(f,0,2000);var b=PreviewQueueV717.Cache.key(f,1,2000);var d=PreviewQueueV717.Cache.key(f,0,300);
            byte[] png=new byte[4];c.put(a,png,g);c.put(b,new byte[4],g);check(c.get(a)==png);
            c.put(d,new byte[4],g);check(c.get(b)==null&&c.get(a)==png&&c.bytes()==8);
            c.put(b,new byte[11],g);check(c.bytes()==8&&c.get(b)==null);
            Files.write(f.toPath(),new byte[]{1,2});check(c.get(PreviewQueueV717.Cache.key(f,0,2000))==null);
            c.clear();c.put(a,png,g);check(c.bytes()==0&&c.get(a)==null);
            g=c.generation();var many=new PreviewQueueV717.Cache(10000);for(int i=0;i<100;i++)many.put(PreviewQueueV717.Cache.key(f,i,300),new byte[1],many.generation());check(many.bytes()==32);
            long m=1024L*1024, gb=1024*m;
            long[] ram={2,4,6,8,12}, expected={8,16,32,48,64};
            for(int i=0;i<ram.length;i++)check(PreviewQueueV717.previewBudget(ram[i]*gb,512*m,4*gb,false)==expected[i]*m);
            check(PreviewQueueV717.previewBudget(12*gb,128*m,4*gb,false)==16*m);
            check(PreviewQueueV717.previewBudget(12*gb,512*m,64*m,false)==4*m);
            check(PreviewQueueV717.previewBudget(12*gb,512*m,4*gb,true)==8*m);
            check(PreviewQueueV717.previewBudget(12*gb,512*m,0,false)==0);
            var adaptive=new PreviewQueueV717.Cache(10000,128);
            for(int i=0;i<1000;i++)adaptive.put(PreviewQueueV717.Cache.key(f,i,300),new byte[4],adaptive.generation());
            check(adaptive.bytes()==128*4);
            long oldEpoch=adaptive.generation();adaptive.resize(8);check(adaptive.bytes()==8);
            check(adaptive.get(PreviewQueueV717.Cache.key(f,999,300))!=null);
            check(adaptive.get(PreviewQueueV717.Cache.key(f,997,300))==null);
            adaptive.put(a,png,oldEpoch);check(adaptive.get(a)==null);
            adaptive.resize(0);adaptive.put(a,png,adaptive.generation());check(adaptive.bytes()==0);
            adaptive.resize(100);adaptive.put(a,png,adaptive.generation());check(adaptive.bytes()==4);
            System.out.println("V7198 PASS: LRU, byte/entry limits, resolution separation, source change, trim generation, adaptive budget, 1000 requests, resize and recovery");
        }finally{f.delete();}
    }
}
