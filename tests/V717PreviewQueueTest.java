import java.util.concurrent.*;
import java.util.concurrent.atomic.AtomicInteger;
public class V717PreviewQueueTest {
    public static void main(String[] args) throws Exception {
        ThreadPoolExecutor q=PreviewQueueV717.create(1,8);
        CountDownLatch started=new CountDownLatch(1), release=new CountDownLatch(1);
        AtomicInteger done=new AtomicInteger();
        q.execute(()->{started.countDown();try{release.await();}catch(InterruptedException e){Thread.currentThread().interrupt();}done.incrementAndGet();});
        if(!started.await(2,TimeUnit.SECONDS))throw new AssertionError("worker");
        int rejected=0;
        try {
            for(int i=0;i<1000;i++)try{q.execute(done::incrementAndGet);}catch(RejectedExecutionException e){rejected++;}
            if(q.getQueue().size()!=8||rejected!=992||done.get()!=0)throw new AssertionError("bound/caller execution");
        } finally {release.countDown();q.shutdown();}
        if(!q.awaitTermination(3,TimeUnit.SECONDS)||done.get()!=9)throw new AssertionError("accepted tasks lost");
        try{q.execute(done::incrementAndGet);throw new AssertionError("shutdown accepted");}catch(RejectedExecutionException expected){}
        System.out.println("V717 PASS: 1000 submissions, 8 pending, 992 explicit rejections, 9 completions including active task");
    }
}
