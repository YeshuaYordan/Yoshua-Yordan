package arcanefusion.app;

import org.json.JSONArray;
import org.json.JSONObject;

import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.concurrent.TimeUnit;

/**
 * Purchase flow (Phase 00 T2). Each step only after the previous one succeeded:
 *  J1  Play reports a purchase (PURCHASED or PENDING) -> durable "seen" record -> only then is it sent to the game.
 *  2   The game reconciles the token, grants, saves (T1) and calls granted(token, {epoch, seq, credit, rb, cards}).
 *  J3  durable "granted" record -> only then consume (gem packs) or acknowledge (one-time products).
 *  J4/J5 on success a durable "finished" record. Failed writes and failed consume/acknowledge calls retry with backoff
 *      (1 s, 5 s, 30 s, then every 60 s) and again on every launch, resume and reconnect (Play refunds purchases that
 *      are not acknowledged within 3 days).
 * Everything here runs on the ledger's single io thread. Plain Java (no Play classes) so it can be tested on the JVM.
 */
final class IapFlow {
    /** A purchase as Google Play reports it. */
    static final class P {
        final String token, product, state, orderId; // state: PURCHASED or PENDING
        final boolean ack;
        final long time;
        P(String token, String product, String state, boolean ack, long time, String orderId) {
            this.token = token; this.product = product; this.state = state; this.ack = ack; this.time = time; this.orderId = orderId == null ? "" : orderId;
        }
    }

    /** Consume (gem packs) or acknowledge (one-time products) on Google Play. */
    interface Store { void finish(String token, String product, boolean oneTime, Done done); }
    interface Done { void result(boolean ok); }
    /** Runs JavaScript in the game page. */
    interface Page { void send(String js); }

    static final String PICK = "pick2_deal";
    static long[] RETRY_MS = { 1000, 5000, 30000, 60000 };

    final Ledger L;
    private final Store store;
    private final Page page;
    private boolean ready = false; // the game has loaded its save and asked for purchases
    private volatile boolean stopped = false; // the activity that owned this flow is gone
    private final Map<String, P> seen = new HashMap<>(); // purchases Play listed in this process
    private final Map<String, String> keys = new HashMap<>(); // token -> the game's waiting buy key
    private final Map<String, JSONObject> grants = new HashMap<>(); // grants whose J3 write still has to succeed
    private final Map<String, Integer> tries = new HashMap<>();
    private final Set<String> scheduled = new HashSet<>(), finishing = new HashSet<>();

    IapFlow(Ledger ledger, Store store, Page page) { this.L = ledger; this.store = store; this.page = page; }

    static boolean oneTime(String id) {
        return id.startsWith("special_") || id.equals("speed_2x") || id.equals("starter_deal") || id.equals("hex_deal") || id.equals("pick2_deal") || id.equals("no_ads");
    }

    // ---- entry points (any thread) ----

    /** Purchases from onPurchasesUpdated (key = the game's waiting buy for that product) or a full query (complete = true). */
    void onPurchases(final List<P> list, final Map<String, String> keyByProduct, final boolean complete) { onPurchases(list, keyByProduct, complete, null); }

    /** reqId = the Pick 2 request whose Google Play sheet produced these purchases (null for restores). */
    void onPurchases(final List<P> list, final Map<String, String> keyByProduct, final boolean complete, final String reqId) {
        L.io.execute(() -> {
            for (P p : list) j1(p, keyByProduct == null ? null : keyByProduct.get(p.product), PICK.equals(p.product) ? reqId : null);
            if (complete) sweep(list);
        });
    }

    /** T4: store the Pick 2 choice durably; done(true) only then may the Google Play sheet open. */
    void request(final String reqId, final String product, final String choiceJson, final long at, final Done done) {
        L.io.execute(() -> {
            boolean ok;
            try { ok = L.recordRequest(reqId, product, new org.json.JSONArray(choiceJson), at); } catch (Exception e) { ok = false; }
            done.result(ok);
        });
    }

    /** T4: cancel / error / launch failure: the request can never bind. */
    void voidRequest(final String reqId) {
        if (reqId == null) return;
        L.io.execute(() -> { boolean ok; try { ok = L.voidRequest(reqId); } catch (Exception e) { ok = false; } if (!ok) retry("void:" + reqId, () -> voidRequest(reqId)); });
    }

    /** The game page is ready (save loaded): send every purchase Play listed, including ones sent before a reload. */
    void ready() { L.io.execute(() -> { ready = true; for (P p : seen.values()) if (L.entry(p.token) != null) deliver(p); }); }

    /** The page is reloading: hold messages until it says ready again. */
    void pageGone() { L.io.execute(() -> ready = false); }

    /** The game granted the token and its save succeeded. */
    void granted(final String token, final String json) {
        L.io.execute(() -> {
            try { grants.put(token, new JSONObject(json)); } catch (Exception e) { return; }
            j3(token);
        });
    }

    // ---- steps (io thread) ----

    private void j1(P p, String key, String reqId) {
        seen.put(p.token, p);
        if (key != null) keys.put(p.token, key);
        boolean ok;
        try { ok = L.recordSeen(p, reqId); } catch (Exception e) { ok = false; }
        if (!ok) { retry("seen:" + p.token, () -> { P q = seen.get(p.token); if (q != null) j1(q, null, reqId); }); return; } // nothing sent, granted or finished
        tries.remove("seen:" + p.token);
        deliver(p);
        JSONObject e = L.entry(p.token);
        if (e != null && Ledger.GRANTED.equals(e.optString("st"))) j4(p.token); // granted before (e.g. crash before consume): finish it
    }

    private void deliver(P p) {
        if (!ready || stopped) return; // sent by ready()
        try {
            JSONObject m = new JSONObject();
            m.put("token", p.token).put("product", p.product).put("state", p.state).put("ack", p.ack).put("time", p.time).put("orderId", p.orderId);
            String key = keys.remove(p.token);
            if (key != null) m.put("key", key);
            JSONObject e = L.entry(p.token);
            if (e != null) {
                JSONObject rec = new JSONObject().put("st", e.optString("st"));
                if (e.has("g")) rec.put("g", e.getJSONObject("g"));
                if (e.has("cards")) rec.put("cards", e.getJSONArray("cards")); // T4: Pick 2 choice bound to this token
                m.put("rec", rec);
            }
            page.send("window.__purchases&&__purchases(" + new JSONArray().put(m) + ")");
        } catch (Exception ignored) { }
    }

    private void j3(String token) {
        JSONObject g = grants.get(token);
        if (g == null) return;
        boolean ok;
        try { ok = L.recordGranted(token, g); } catch (Exception e) { ok = false; }
        if (!ok) {
            if (L.entry(token) == null) { grants.remove(token); return; } // never seen: ignore
            retry("grant:" + token, () -> j3(token));
            return;
        }
        grants.remove(token);
        tries.remove("grant:" + token);
        j4(token);
    }

    /** Consume / acknowledge, only for a durable grant of a purchase Play reports as PURCHASED. */
    private void j4(String token) {
        JSONObject e = L.entry(token);
        if (e == null || !Ledger.GRANTED.equals(e.optString("st"))) return;
        P p = seen.get(token);
        if (p != null && !"PURCHASED".equals(p.state)) return; // pending payments are never finished
        String product = e.optString("p");
        boolean one = oneTime(product);
        if (one && e.optBoolean("ack")) { j5(token); return; } // already acknowledged (e.g. restored on a new install)
        if (stopped || !finishing.add(token)) return;
        store.finish(token, product, one, ok -> L.io.execute(() -> {
            finishing.remove(token);
            if (ok) { tries.remove("finish:" + token); j5(token); }
            else retry("finish:" + token, () -> j4(token));
        }));
    }

    private void j5(String token) {
        boolean ok;
        try { ok = L.recordFinished(token); } catch (Exception e) { ok = false; }
        if (!ok) retry("fin:" + token, () -> j5(token));
        else tries.remove("fin:" + token);
    }

    /** After a complete query: a granted gem pack Play no longer lists was consumed (its "finished" write was lost). */
    private void sweep(List<P> list) {
        Set<String> listed = new HashSet<>();
        for (P p : list) listed.add(p.token);
        JSONObject es = L.entries();
        for (java.util.Iterator<String> it = es.keys(); it.hasNext(); ) {
            String t = it.next();
            JSONObject e = es.optJSONObject(t);
            if (e != null && Ledger.GRANTED.equals(e.optString("st")) && !listed.contains(t) && !oneTime(e.optString("p"))) j5(t);
        }
    }

    private void retry(String what, Runnable r) {
        if (!scheduled.add(what)) return;
        int n = tries.merge(what, 1, Integer::sum);
        long ms = RETRY_MS[Math.min(n - 1, RETRY_MS.length - 1)];
        L.io.schedule(() -> { scheduled.remove(what); if (!stopped) r.run(); }, ms, TimeUnit.MILLISECONDS);
    }

    /** Stops sending, finishing and retrying (activity destroyed; the next activity runs a new flow on the same ledger). */
    void stop() { stopped = true; }

    /** For tests and diagnostics. */
    int pendingRetries() { return scheduled.size(); }
}
