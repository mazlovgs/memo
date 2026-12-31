import java.util.concurrent.*;
import java.util.concurrent.atomic.AtomicBoolean;

/** Bounded alternate native work. No queue, no interrupt/recycle of a running
 * JNI call: a timed out task retains its reservation until it actually exits. */
public final class OfficeTaskV692 {
    public enum State { COMPLETE, BUSY, TIMEOUT, FAILED }
    public static final class Result<T> {
        public final State state; public final T value;
        Result(State state,T value){this.state=state;this.value=value;}
    }
    private final AtomicBoolean reserved=new AtomicBoolean();
    private final ExecutorService worker=Executors.newSingleThreadExecutor(r->{Thread t=new Thread(r,"Tospik-alternate-ocr");t.setDaemon(true);return t;});
    public boolean busy(){return reserved.get();}
    public <T> Result<T> run(Callable<T> task,Runnable discard,long budgetMillis,Runnable checkpoint){
        if(!reserved.compareAndSet(false,true)){discard.run();return new Result<>(State.BUSY,null);}
        Future<T> future;
        try{future=worker.submit(()->{try{return task.call();}finally{try{discard.run();}finally{reserved.set(false);}}});}
        catch(RuntimeException e){try{discard.run();}finally{reserved.set(false);}throw e;}
        long deadline=System.nanoTime()+TimeUnit.MILLISECONDS.toNanos(budgetMillis);
        for(;;){
            checkpoint.run();
            long remain=deadline-System.nanoTime();
            if(remain<=0)return new Result<>(State.TIMEOUT,null);
            try{return new Result<>(State.COMPLETE,future.get(Math.min(remain,TimeUnit.MILLISECONDS.toNanos(100)),TimeUnit.NANOSECONDS));}
            catch(TimeoutException e){/* poll real cancellation */}
            catch(ExecutionException e){return new Result<>(State.FAILED,null);}
            catch(InterruptedException e){Thread.currentThread().interrupt();throw new CancellationException("Interrupted");}
        }
    }
}
