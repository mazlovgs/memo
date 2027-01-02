import java.util.concurrent.*;
import java.io.File;
import java.util.LinkedHashMap;
import java.util.Iterator;
import java.util.Map;
import java.util.Objects;

/** Bound pending preview work; never run PDF rendering on the caller/UI thread. */
public final class PreviewQueueV717 {
    private PreviewQueueV717() {}
    private static final long MIB=1024L*1024;
    /** Budget compressed PNGs only; also respect the actual app heap and available RAM. */
    public static long previewBudget(long totalRam, long heap, long availableRam, boolean lowRam) {
        long tier=totalRam<=2*1024*MIB?8:totalRam<=4*1024*MIB?16:
                totalRam<=6*1024*MIB?32:totalRam<=8*1024*MIB?48:64;
        if(lowRam)tier=Math.min(tier,8);
        return Math.max(0,Math.min(tier*MIB,Math.min(heap/8,availableRam/16)));
    }
    /** Activity-local, byte-budgeted cache. Only immutable preview PNGs, never exports or OCR. */
    public static final class Cache {
        public static final class Key {
            final String path; final long length, modified; final int page, side;
            private Key(File file, int page, int side) throws java.io.IOException {
                path=file.getCanonicalPath(); length=file.length(); modified=file.lastModified();
                this.page=page; this.side=side;
            }
            @Override public boolean equals(Object other) {
                if (!(other instanceof Key)) return false;
                Key k=(Key)other;
                return page==k.page && side==k.side && length==k.length && modified==k.modified && path.equals(k.path);
            }
            @Override public int hashCode(){return Objects.hash(path,length,modified,page,side);}
        }
        private long limit;
        private final int maxEntries;
        private final LinkedHashMap<Key,byte[]> entries=new LinkedHashMap<>(16,.75f,true);
        private long bytes, generation;
        public Cache(long limit){this(limit,32);}
        public Cache(long limit,int maxEntries){if(limit<0||maxEntries<1)throw new IllegalArgumentException();this.limit=limit;this.maxEntries=maxEntries;}
        public synchronized void resize(long newLimit){
            if(newLimit<0)throw new IllegalArgumentException();
            if(newLimit==limit)return;
            limit=newLimit; generation++;
            Iterator<Map.Entry<Key,byte[]>> it=entries.entrySet().iterator();
            while(it.hasNext() && bytes>limit){bytes-=it.next().getValue().length;it.remove();}
        }
        public synchronized long limit(){return limit;}
        public static Key key(File f,int page,int side) throws java.io.IOException {
            if(!f.isFile())throw new java.io.FileNotFoundException(f.toString());
            return new Key(f,page,side);
        }
        public synchronized long generation(){return generation;}
        public synchronized byte[] get(Key k){return entries.get(k);}
        public synchronized void put(Key k,byte[] png,long epoch){
            if(epoch!=generation || png.length>limit || png.length==0)return;
            byte[] old=entries.remove(k);if(old!=null)bytes-=old.length;
            Iterator<Map.Entry<Key,byte[]>> it=entries.entrySet().iterator();
            while(it.hasNext() && (bytes+png.length>limit || entries.size()>=maxEntries)){
                bytes-=it.next().getValue().length;it.remove();
            }
            entries.put(k,png);bytes+=png.length;
        }
        public synchronized void clear(){entries.clear();bytes=0;generation++;}
        public synchronized long bytes(){return bytes;}
    }
    public static ThreadPoolExecutor create(int workers, int pending) {
        return new ThreadPoolExecutor(workers, workers, 0L, TimeUnit.MILLISECONDS,
                new ArrayBlockingQueue<Runnable>(pending), new ThreadPoolExecutor.AbortPolicy());
    }
}
