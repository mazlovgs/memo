import java.util.concurrent.*;

/** Bound pending preview work; never run PDF rendering on the caller/UI thread. */
public final class PreviewQueueV717 {
    private PreviewQueueV717() {}
    public static ThreadPoolExecutor create(int workers, int pending) {
        return new ThreadPoolExecutor(workers, workers, 0L, TimeUnit.MILLISECONDS,
                new ArrayBlockingQueue<Runnable>(pending), new ThreadPoolExecutor.AbortPolicy());
    }
}
