package org.bloodbit;

import java.io.File;
import java.io.FileOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.net.HttpURLConnection;
import java.net.URL;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.LinkedBlockingQueue;
import java.util.concurrent.ScheduledFuture;
import java.util.concurrent.ScheduledThreadPoolExecutor;
import java.util.concurrent.ThreadPoolExecutor;
import java.util.concurrent.TimeUnit;
import java.util.function.BooleanSupplier;
import java.util.function.Consumer;

/** One request of `packages/host/door.blood`. The server can be a bad one, so nothing that it says is believed. This file knows nothing of Android: `sh tools/mobile/fetch/run.sh` tries it on a computer. */
final class Fetch implements Runnable {
    private static final int MOST_MOVES = 5, AT_ONCE = 24;
    static long longest = 120000;
    /** Hears why something did not come. */
    static Consumer<String> ear = words -> {};
    private static final Map<String, Fetch> ALL = new ConcurrentHashMap<>();
    private static final ThreadPoolExecutor HANDS = new ThreadPoolExecutor(AT_ONCE, AT_ONCE, 20, TimeUnit.SECONDS, new LinkedBlockingQueue<>(), Fetch::quiet);
    private static final ScheduledThreadPoolExecutor CLOCK = new ScheduledThreadPoolExecutor(1, Fetch::quiet);

    static {
        HANDS.allowCoreThreadTimeOut(true);
        CLOCK.setRemoveOnCancelPolicy(true);
    }

    private static Thread quiet(Runnable work) {
        Thread one = new Thread(work, "door");
        one.setDaemon(true);
        return one;
    }

    private final String address;
    private final File to, answer;
    private final long at, size, most;
    private final int silence;
    private final boolean moves, free;
    private final BooleanSupplier pays;
    private HttpURLConnection line;
    private boolean stopped, late;

    /** `pays`: the network of now costs the player money. */
    Fetch(String address, String to, String answer, long at, long size, long most, int silence, boolean moves, boolean free, BooleanSupplier pays) {
        this.address = address;
        this.to = new File(to);
        this.answer = new File(answer);
        this.at = at;
        this.size = size;
        this.most = most;
        this.silence = silence;
        this.moves = moves;
        this.free = free;
        this.pays = pays;
    }

    void begin() {
        ALL.put(to.getPath(), this);
        HANDS.execute(this);
    }

    static void stop(String to) {
        Fetch one = ALL.remove(new File(to).getPath());
        if (one != null) one.end(true);
    }

    private synchronized void end(boolean forGood) {
        if (forGood) stopped = true; else late = true;
        if (forGood) to.delete();
        HttpURLConnection open = line;
        // To close a line can mean to write on it.
        if (open != null) quiet(open::disconnect).start();
    }

    private synchronized void check() throws IOException {
        if (stopped || late) throw new IOException("nobody waits for it");
    }

    private synchronized void take(HttpURLConnection next) throws IOException {
        line = next;
        check();
    }

    private synchronized OutputStream open() throws IOException {
        check();
        return new FileOutputStream(to);
    }

    @Override public void run() {
        String said = "000";
        ScheduledFuture<?> bell = CLOCK.schedule(() -> end(false), longest, TimeUnit.MILLISECONDS);
        try {
            check();
            said = free && pays.getAsBoolean() ? "pay" : bring();
        } catch (Exception | OutOfMemoryError lost) {
            // Whoever asked sees 000, and asks again.
            if (!stopped) ear.accept(address + " did not come: " + lost);
            if (size == 0) to.delete();
        }
        bell.cancel(false);
        finish(said);
    }

    private synchronized void finish(String said) {
        ALL.remove(to.getPath(), this);
        if (line != null) line.disconnect();
        if (stopped) {
            to.delete();
            return;
        }
        try {
            Files.write(answer.toPath(), said.getBytes(StandardCharsets.UTF_8));
        } catch (IOException full) {
            to.delete();
        }
    }

    /** Only `https`, and `http` to this same device for a test. An address that came by `https` never leads there. */
    private static boolean allowed(URL to, URL from) {
        if (to.getUserInfo() != null || to.getHost().isEmpty()) return false;
        if (to.getProtocol().equals("https")) return true;
        boolean here = to.getHost().equals("localhost") || to.getHost().equals("127.0.0.1");
        return here && to.getProtocol().equals("http") && (from == null || from.getProtocol().equals("http"));
    }

    private String bring() throws IOException {
        URL from = null, now = new URL(address);
        for (int moved = 0; ; moved++) {
            if (!allowed(now, from)) return "000";
            HttpURLConnection next = (HttpURLConnection) now.openConnection();
            next.setInstanceFollowRedirects(false);
            next.setUseCaches(false);
            next.setConnectTimeout(silence * 1000);
            next.setReadTimeout(silence * 1000);
            next.setRequestProperty("Accept-Encoding", "identity");
            next.setRequestProperty("User-Agent", "bloodbit");
            if (size > 0) next.setRequestProperty("Range", "bytes=" + at + "-" + (at + size - 1));
            take(next);
            int number = next.getResponseCode();
            boolean leads = number == 301 || number == 302 || number == 303 || number == 307 || number == 308;
            if (leads && moves) {
                String where = next.getHeaderField("Location");
                if (where == null || moved == MOST_MOVES) return "000";
                from = now;
                now = new URL(now, where);
                next.disconnect();
                continue;
            }
            if (number == 206 && (size == 0 || !begins(next.getHeaderField("Content-Range")))) return "000";
            if (number != 200 && number != 206) return number >= 100 && number <= 999 ? String.valueOf(number) : "000";
            return keep(next, number == 200 && size > 0 ? at : 0) ? String.valueOf(number) : "000";
        }
    }

    private boolean begins(String range) { return range != null && range.startsWith("bytes " + at + "-"); }

    /** A server that knows no ranges sends all from the first byte, so `skip` comes before what is wanted. */
    private boolean keep(HttpURLConnection next, long skip) throws IOException {
        long told = next.getContentLengthLong();
        if (size == 0 && told > most) return false;
        long came = 0;
        try (InputStream input = next.getInputStream(); OutputStream output = open()) {
            byte[] buffer = new byte[65536];
            for (int count; (size == 0 || came < size) && (count = input.read(buffer)) != -1; ) {
                check();
                int start = (int) Math.min(skip, count);
                skip -= start;
                long room = size == 0 ? most - came : size - came;
                if (size == 0 && count > room) { to.delete(); return false; }
                int taken = (int) Math.min(count - start, room);
                output.write(buffer, start, taken);
                came += taken;
            }
        }
        boolean whole = size > 0 ? came == size : told < 0 || came == told;
        if (!whole && size == 0) to.delete();
        return whole;
    }
}
