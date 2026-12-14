package arcanefusion.app;

import org.json.JSONArray;
import org.json.JSONObject;

import java.io.File;
import java.nio.charset.StandardCharsets;
import java.security.SecureRandom;
import java.util.concurrent.Callable;
import java.util.concurrent.Executors;
import java.util.concurrent.ScheduledExecutorService;
import java.util.zip.CRC32;

/**
 * The native ledger, files/iap/ledger.json: the only owner of that file (one instance per process).
 * Holds the epoch log (Phase 00 T1) and the purchase records (T2). It is durable evidence only: it never grants anything.
 * File = first line: CRC32 of the body (decimal), second line: the body {rev, epochLog, entries, requests}.
 * Every change runs on one background thread and counts only after a durable write whose read-back has the same CRC and rev.
 * Survives the in-game Delete My Data (D3); excluded from Android backups.
 */
final class Ledger {
    static final String SEEN = "seen", GRANTED = "granted", FINISHED = "finished";

    final File file;
    final ScheduledExecutorService io;
    private final SecureRandom rng = new SecureRandom();
    private JSONObject data; // only touched on the io thread
    private final boolean existed;

    private static Ledger shared;

    /** The one ledger of this app process. */
    static synchronized Ledger get(File filesDir) {
        if (shared == null) shared = new Ledger(new File(new File(filesDir, "iap"), "ledger.json"), Executors.newSingleThreadScheduledExecutor());
        return shared;
    }

    Ledger(File file, ScheduledExecutorService io) {
        this.file = file;
        this.io = io;
        file.getParentFile().mkdirs();
        existed = file.exists() || new File(file.getPath() + ".new").exists();
        data = load();
    }

    boolean fileExisted() { return existed; }

    // ---- file ----
    static long crc(String s) { CRC32 c = new CRC32(); c.update(s.getBytes(StandardCharsets.UTF_8)); return c.getValue(); }

    /** Parses "crc\nbody"; null when the CRC doesn't match or the text is broken. */
    static JSONObject parse(byte[] b) {
        if (b == null) return null;
        try {
            String s = new String(b, StandardCharsets.UTF_8);
            int nl = s.indexOf('\n');
            String body = s.substring(nl + 1);
            if (Long.parseLong(s.substring(0, nl).trim()) != crc(body)) return null;
            return new JSONObject(body);
        } catch (Exception e) { return null; }
    }

    private JSONObject load() {
        byte[] b = Durable.read(file);
        JSONObject o = parse(b);
        if (o != null) return o;
        o = new JSONObject();
        try {
            o.put("rev", 0);
            o.put("epochLog", new JSONArray());
            o.put("entries", new JSONObject());
            o.put("requests", new JSONObject());
            if (b != null) {
                o.put("lost", true); // a ledger existed but can't be read: keep the broken bytes aside, never silently replace them
                Durable.write(new File(file.getPath() + ".corrupt"), b);
            }
        } catch (Exception ignored) { }
        return o;
    }

    /** Writes next durably (rev + 1) and checks the read-back CRC and rev. Only then does it become the ledger. Call on io. */
    private boolean commit(JSONObject next) {
        try {
            long rev = data.optLong("rev", 0) + 1;
            next.put("rev", rev);
            String body = next.toString();
            byte[] bytes = (crc(body) + "\n" + body).getBytes(StandardCharsets.UTF_8);
            if (!Durable.write(file, bytes)) return false;
            JSONObject back = parse(Durable.read(file));
            if (back == null || back.optLong("rev", -1) != rev) return false;
            data = next;
            return true;
        } catch (Exception e) {
            return false;
        }
    }

    private JSONObject copy() throws Exception { JSONObject c = new JSONObject(data.toString()); c.remove("lost"); return c; }

    /** Runs on the io thread and waits for the answer (for JavaScript-interface calls). */
    <T> T call(Callable<T> c, T fallback) {
        try { return io.submit(c).get(); } catch (Exception e) { return fallback; }
    }

    String hex(int bytes) {
        byte[] b = new byte[bytes];
        rng.nextBytes(b);
        StringBuilder sb = new StringBuilder();
        for (byte x : b) sb.append(String.format("%02x", x & 0xff));
        return sb.toString();
    }

    // ---- epochs (call on io) ----
    JSONObject epochInfo() throws Exception {
        JSONObject o = new JSONObject();
        JSONArray log = data.optJSONArray("epochLog");
        o.put("log", log == null ? new JSONArray() : log);
        String active = "";
        if (log != null) for (int i = 0; i < log.length(); i++) {
            JSONObject e = log.getJSONObject(i);
            if ("active".equals(e.optString("status"))) active = e.optString("id");
        }
        o.put("active", active);
        o.put("lost", data.optBoolean("lost", false));
        o.put("rev", data.optLong("rev", 0));
        return o;
    }

    String activeEpoch() { try { return epochInfo().getString("active"); } catch (Exception e) { return ""; } }

    /** Starts the log with this id when it is empty. null on failure. */
    JSONObject adoptEpoch(String id) throws Exception {
        JSONArray log = data.optJSONArray("epochLog");
        if (log != null && log.length() > 0) return epochInfo();
        if (id == null || !id.matches("[0-9a-f]{32}")) id = hex(16);
        JSONObject next = copy();
        JSONArray nl = new JSONArray();
        nl.put(new JSONObject().put("id", id).put("idx", 0).put("status", "active"));
        next.put("epochLog", nl);
        return commit(next) ? epochInfo() : null;
    }

    /** Retires every epoch and starts a new active one. null on failure (then nothing may be deleted). */
    JSONObject newEpoch() throws Exception {
        JSONObject next = copy();
        JSONArray log = next.optJSONArray("epochLog");
        if (log == null) log = new JSONArray();
        for (int i = 0; i < log.length(); i++) log.getJSONObject(i).put("status", "retired");
        log.put(new JSONObject().put("id", hex(16)).put("idx", log.length()).put("status", "active"));
        next.put("epochLog", log);
        return commit(next) ? epochInfo() : null;
    }

    // ---- purchase records (call on io) ----
    JSONObject entry(String token) {
        JSONObject es = data.optJSONObject("entries");
        return es == null ? null : es.optJSONObject(token);
    }

    JSONObject entries() { JSONObject es = data.optJSONObject("entries"); return es == null ? new JSONObject() : es; }

    /**
     * J1: the purchase was seen (PURCHASED or PENDING). Creates the record, or updates its Play state.
     * true when the record is durable (also when nothing had to change).
     */
    boolean recordSeen(IapFlow.P p) throws Exception { return recordSeen(p, null); }

    /**
     * J1 + T4: a Pick 2 token seen for the first time is bound to its purchase request in the same durable write:
     * the request open right now (reqId), or after a restart exactly one initiated request whose time is within
     * -5 min / +30 min of Play's purchase time. Other initiated Pick 2 requests are voided (requests are single-use).
     */
    boolean recordSeen(IapFlow.P p, String reqId) throws Exception {
        JSONObject e = entry(p.token);
        boolean bindable = e == null && IapFlow.PICK.equals(p.product);
        if (!bindable && e != null && p.state.equals(e.optString("ps")) && e.optBoolean("ack") == p.ack) return true;
        JSONObject next = copy();
        JSONObject es = next.optJSONObject("entries");
        if (es == null) { es = new JSONObject(); next.put("entries", es); }
        JSONObject n = e == null ? new JSONObject().put("st", SEEN).put("seenRev", data.optLong("rev", 0) + 1).put("seenEpoch", activeEpoch()) : new JSONObject(e.toString());
        n.put("p", p.product).put("ps", p.state).put("ack", p.ack).put("t", p.time).put("o", p.orderId);
        if (bindable) bind(next, n, p, reqId);
        es.put(p.token, n);
        return commit(next);
    }

    static final long BIND_BEFORE = 5 * 60_000L, BIND_AFTER = 30 * 60_000L;

    private static void bind(JSONObject next, JSONObject n, IapFlow.P p, String reqId) throws Exception {
        JSONObject rq = next.optJSONObject("requests");
        if (rq == null) return;
        String pick = null;
        if (reqId != null) {
            JSONObject r = rq.optJSONObject(reqId);
            if (r != null && "initiated".equals(r.optString("st")) && p.product.equals(r.optString("p"))) pick = reqId;
        } else {
            java.util.List<String> open = new java.util.ArrayList<>();
            for (java.util.Iterator<String> it = rq.keys(); it.hasNext(); ) {
                String k = it.next(); JSONObject r = rq.getJSONObject(k);
                if ("initiated".equals(r.optString("st")) && p.product.equals(r.optString("p"))) open.add(k);
            }
            if (open.size() == 1) {
                long at = rq.getJSONObject(open.get(0)).optLong("at");
                if (p.time >= at - BIND_BEFORE && p.time <= at + BIND_AFTER) pick = open.get(0);
            }
        }
        for (java.util.Iterator<String> it = rq.keys(); it.hasNext(); ) { // every other open Pick 2 request is used up now
            String k = it.next(); JSONObject r = rq.getJSONObject(k);
            if (!k.equals(pick) && "initiated".equals(r.optString("st")) && p.product.equals(r.optString("p"))) r.put("st", "void");
        }
        if (pick == null) return;
        JSONObject r = rq.getJSONObject(pick);
        r.put("st", "bound").put("tok", p.token);
        n.put("req", pick).put("cards", r.optJSONArray("c"));
    }

    /** T4: the player's Pick 2 choice, durable BEFORE the Google Play sheet opens. */
    boolean recordRequest(String reqId, String product, JSONArray choice, long at) throws Exception {
        if (reqId == null || !reqId.matches("[0-9a-f]{8,32}")) return false;
        JSONObject next = copy();
        JSONObject rq = next.optJSONObject("requests");
        if (rq == null) { rq = new JSONObject(); next.put("requests", rq); }
        if (rq.has(reqId)) return false; // single-use ids
        rq.put(reqId, new JSONObject().put("p", product).put("c", choice).put("st", "initiated").put("at", at));
        return commit(next);
    }

    /** Cancel / error / launch failure / ITEM_ALREADY_OWNED: the request can never bind. */
    boolean voidRequest(String reqId) throws Exception {
        JSONObject rq = data.optJSONObject("requests");
        JSONObject r = rq == null ? null : rq.optJSONObject(reqId);
        if (r == null || !"initiated".equals(r.optString("st"))) return true;
        JSONObject next = copy();
        next.getJSONObject("requests").getJSONObject(reqId).put("st", "void");
        return commit(next);
    }

    JSONObject request(String reqId) { JSONObject rq = data.optJSONObject("requests"); return rq == null ? null : rq.optJSONObject(reqId); }

    /**
     * J3: the game granted the purchase and saved. The first grant is kept (epoch, seq, credit, cards);
     * a later rollback credit only sets rb. true when durable.
     */
    boolean recordGranted(String token, JSONObject g) throws Exception {
        JSONObject e = entry(token);
        if (e == null) return false; // never seen: the game can't grant what J1 didn't record
        JSONObject old = e.optJSONObject("g");
        boolean rb = g.optBoolean("rb", false);
        boolean addCards = old != null && !old.has("cards") && g.optJSONArray("cards") != null && g.optJSONArray("cards").length() > 0; // Pick 2 chosen in the recovery panel
        if (old != null && (!rb || old.optBoolean("rb", false)) && !addCards) return true; // already on record
        JSONObject next = copy();
        JSONObject n = next.getJSONObject("entries").getJSONObject(token);
        if (old == null) {
            JSONObject keep = new JSONObject();
            keep.put("e", g.optString("epoch", "")).put("s", g.optLong("seq", 0)).put("c", g.optLong("credit", 0)).put("rb", rb).put("comp", g.optLong("comp", 0));
            JSONArray cs = g.optJSONArray("cards");
            if (cs != null && cs.length() > 0) keep.put("cards", cs);
            n.put("g", keep);
        } else {
            if (rb) n.getJSONObject("g").put("rb", true).put("rbSeq", g.optLong("seq", 0));
            if (addCards) { n.getJSONObject("g").put("cards", g.optJSONArray("cards"));
                if (old.optLong("comp", 0) == 0 && g.optLong("comp", 0) > 0) n.getJSONObject("g").put("comp", g.optLong("comp", 0)); }
        }
        if (!FINISHED.equals(n.optString("st"))) n.put("st", GRANTED);
        return commit(next);
    }

    /** J4/J5: consumed or acknowledged on Google Play. true when durable. */
    boolean recordFinished(String token) throws Exception {
        JSONObject e = entry(token);
        if (e == null) return false;
        if (FINISHED.equals(e.optString("st"))) return true;
        JSONObject next = copy();
        next.getJSONObject("entries").getJSONObject(token).put("st", FINISHED).put("ack", true);
        return commit(next);
    }
}
