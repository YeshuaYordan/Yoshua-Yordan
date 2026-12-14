package arcanefusion.app;

import android.app.Activity;
import android.os.SystemClock;
import android.provider.Settings;
import android.webkit.JavascriptInterface;

import java.io.File;
import java.net.HttpURLConnection;
import java.net.URL;
import java.nio.charset.StandardCharsets;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

/**
 * T11: window.AndroidTime for the game. now() = trusted time in ms (0 = none yet, the game then uses the phone clock with its guard).
 * Time comes from Android's own network clock (API 33+, no request of ours), else from the Date header of a tiny HTTPS request
 * (no data is sent). Sampling runs on a background thread; now() never blocks.
 */
final class TimeBridge {
    private static final String TIME_URL = "https://www.google.com/generate_204";
    private final NetTime core;
    private final ExecutorService io = Executors.newSingleThreadExecutor();

    TimeBridge(Activity a) {
        final android.content.ContentResolver cr = a.getContentResolver();
        final File f = new File(new File(a.getFilesDir(), "time"), "anchor.json");
        NetTime.Clock clock = new NetTime.Clock() {
            public long elapsed() { return SystemClock.elapsedRealtime(); }
            public long boot() { try { return Settings.Global.getInt(cr, Settings.Global.BOOT_COUNT, -1); } catch (Exception e) { return -1; } }
        };
        NetTime.Store store = new NetTime.Store() {
            public String read() { byte[] b = Durable.read(f); return b == null ? null : new String(b, StandardCharsets.UTF_8); }
            public boolean write(String s) { f.getParentFile().mkdirs(); return Durable.write(f, s.getBytes(StandardCharsets.UTF_8)); }
        };
        core = new NetTime(clock, TimeBridge::sample, store);
        refreshAsync();
    }

    private static long sample() throws Exception {
        if (android.os.Build.VERSION.SDK_INT >= 33) {
            try { return SystemClock.currentNetworkTimeClock().millis(); } catch (Exception ignored) { } // no network time yet: ask ourselves
        }
        HttpURLConnection c = (HttpURLConnection) new URL(TIME_URL).openConnection();
        try {
            c.setRequestMethod("HEAD"); c.setConnectTimeout(4000); c.setReadTimeout(4000); c.setUseCaches(false);
            long t0 = SystemClock.elapsedRealtime();
            c.getResponseCode();
            long rtt = SystemClock.elapsedRealtime() - t0, d = c.getHeaderFieldDate("Date", 0);
            return d > 0 ? d + rtt / 2 : 0;
        } finally { c.disconnect(); }
    }

    void refreshAsync() { try { io.execute(core::refresh); } catch (Exception ignored) { } }

    void destroy() { io.shutdownNow(); }

    @JavascriptInterface public String now() { refreshAsync(); return Long.toString(core.now()); }
    @JavascriptInterface public String source() { return core.sourceName(); }
}
