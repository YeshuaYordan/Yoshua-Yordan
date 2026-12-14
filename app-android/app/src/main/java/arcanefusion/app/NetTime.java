package arcanefusion.app;

import org.json.JSONObject;

/**
 * T11: trusted time that changing the phone's clock can't move.
 * A network time sample is stored as an anchor together with the monotonic clock (elapsedRealtime) at that moment;
 * "now" is then anchor + elapsed time since, so it never reads the wall clock. The anchor is kept on storage with the boot
 * count, so it stays valid offline after an app restart (same boot). After a reboot it is dropped until the next network sample;
 * until then now() returns 0 and the game falls back to the phone clock (with its "clock went back" guard), so nobody is locked out.
 * Pure Java (no Android classes) so it can be tested on the JVM; TimeBridge plugs in the Android clock, source and storage.
 */
final class NetTime {
    interface Clock { long elapsed(); long boot(); } // monotonic ms since boot, boot count (-1 = unknown)
    interface Source { long fetch() throws Exception; } // network time in ms (already corrected for the round trip), <= 0 = none
    interface Store { String read(); boolean write(String s); }

    static final long MIN_VALID = 1735689600000L; // 2025-01-01: anything earlier is a broken source
    static final long REFRESH_MS = 15 * 60_000L, RETRY_MS = 30_000L;

    private final Clock clock; private final Source source; private final Store store;
    private long net = 0, el = 0, boot = -1, lastTry = Long.MIN_VALUE / 2, lastOk = Long.MIN_VALUE / 2;
    private boolean fromDisk = false;
    int fetches = 0; // tests

    NetTime(Clock clock, Source source, Store store) {
        this.clock = clock; this.source = source; this.store = store;
        try {
            String s = store.read();
            if (s != null && !s.isEmpty()) {
                JSONObject o = new JSONObject(s);
                long n = o.getLong("net"), e = o.getLong("el"), b = o.optLong("boot", -1);
                if (n >= MIN_VALID && e >= 0) { net = n; el = e; boot = b; fromDisk = true; }
            }
        } catch (Exception ignored) { } // damaged file: no anchor
    }

    private boolean valid() {
        if (net <= 0) return false;
        if (clock.elapsed() < el) return false; // the monotonic clock restarted: a reboot
        if (fromDisk) { long b = clock.boot(); return b >= 0 && b == boot; } // a stored anchor needs proof it's the same boot
        return true;
    }

    /** Trusted time in ms, or 0 when there is none (offline since the last reboot). */
    synchronized long now() { return valid() ? net + (clock.elapsed() - el) : 0; }

    synchronized String sourceName() { return !valid() ? "none" : fromDisk ? "stored" : "net"; }

    /** Takes a new network sample when due (every 15 min, 30 s after a failure). Runs the network part outside the lock. */
    boolean refresh() {
        synchronized (this) {
            long e = clock.elapsed();
            if (valid() && e - lastOk < REFRESH_MS) return false;
            if (e - lastTry < RETRY_MS) return false;
            lastTry = e;
        }
        long t; long at;
        try { fetches++; t = source.fetch(); at = clock.elapsed(); } catch (Exception ex) { return false; }
        if (t < MIN_VALID) return false;
        synchronized (this) {
            net = t; el = at; boot = clock.boot(); fromDisk = false; lastOk = at;
            try { store.write(new JSONObject().put("net", net).put("el", el).put("boot", boot).toString()); } catch (Exception ignored) { }
        }
        return true;
    }
}
