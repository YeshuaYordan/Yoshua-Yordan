package arcanefusion.app;

import android.app.Activity;
import android.webkit.JavascriptInterface;
import android.webkit.WebView;

import com.android.billingclient.api.AcknowledgePurchaseParams;
import com.android.billingclient.api.BillingClient;
import com.android.billingclient.api.BillingClientStateListener;
import com.android.billingclient.api.BillingFlowParams;
import com.android.billingclient.api.BillingResult;
import com.android.billingclient.api.ConsumeParams;
import com.android.billingclient.api.PendingPurchasesParams;
import com.android.billingclient.api.ProductDetails;
import com.android.billingclient.api.Purchase;
import com.android.billingclient.api.PurchasesUpdatedListener;
import com.android.billingclient.api.QueryProductDetailsParams;
import com.android.billingclient.api.QueryPurchasesParams;

import org.json.JSONObject;

import java.util.ArrayList;
import java.util.Collections;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

/**
 * Google Play Billing 8 adapter, exposed as window.AndroidBilling. It only talks to Google Play; the purchase flow
 * and its durable records live in IapFlow + Ledger. The game grants items only from __purchases(...).
 * JS API: buy(productId, key), granted(token, json), ready(), prices().
 */
public class PlayBilling implements PurchasesUpdatedListener {
    static final String[] PRODUCTS = { "gems_250", "gems_1500", "gems_4000", "gems_10000", "gems_35000", "gems_100000",
            "speed_2x", "starter_deal", "hex_deal", "pick2_deal", "no_ads",
            "special_totem", "special_flight", "special_midas", "special_mirror", "special_hourglass", "special_bulwark",
            "special_seer", "special_chainlink", "special_chalice", "special_hex" };

    private final Activity act;
    private final WebView web;
    private final BillingClient client;
    private final IapFlow flow;
    private volatile String waitProduct = null, waitKey = null, waitReq = null; // one purchase at a time
    private volatile String prices = "{}";
    private volatile boolean destroyed = false;

    PlayBilling(Activity act, WebView web, Ledger ledger) {
        this.act = act;
        this.web = web;
        client = BillingClient.newBuilder(act)
                .setListener(this)
                .enablePendingPurchases(PendingPurchasesParams.newBuilder().enableOneTimeProducts().build())
                .enableAutoServiceReconnection()
                .build();
        flow = new IapFlow(ledger, this::finish, this::js);
        connect();
    }

    private void connect() {
        client.startConnection(new BillingClientStateListener() {
            @Override public void onBillingSetupFinished(BillingResult r) {
                if (r.getResponseCode() == BillingClient.BillingResponseCode.OK) { restore(); loadPrices(); }
            }
            @Override public void onBillingServiceDisconnected() { }
        });
    }

    /** Launch, resume and reconnect: ask Play for every unfinished / owned purchase and run them through the flow. */
    void restore() { act.runOnUiThread(this::restoreNow); } // Play calls stay on the UI thread, as in the code-10 app

    private void restoreNow() {
        if (destroyed) return;
        if (!client.isReady()) { connect(); return; }
        client.queryPurchasesAsync(QueryPurchasesParams.newBuilder().setProductType(BillingClient.ProductType.INAPP).build(),
                (r, list) -> { if (r.getResponseCode() == BillingClient.BillingResponseCode.OK && list != null) flow.onPurchases(convert(list), null, true); });
    }

    void onPageGone() { flow.pageGone(); }
    void onResume() { restore(); }

    private static List<IapFlow.P> convert(List<Purchase> list) {
        List<IapFlow.P> out = new ArrayList<>();
        for (Purchase p : list) {
            if (p.getProducts().isEmpty()) continue;
            int s = p.getPurchaseState();
            if (s != Purchase.PurchaseState.PURCHASED && s != Purchase.PurchaseState.PENDING) continue;
            out.add(new IapFlow.P(p.getPurchaseToken(), p.getProducts().get(0), s == Purchase.PurchaseState.PURCHASED ? "PURCHASED" : "PENDING",
                    p.isAcknowledged(), p.getPurchaseTime(), p.getOrderId()));
        }
        return out;
    }

    // ---- JavaScript API ----

    /** The game has loaded its save: send it every purchase (again). */
    @JavascriptInterface
    public void ready() { flow.ready(); restore(); }

    /** The game granted this token and saved; json = {epoch, seq, credit, rb, cards}. */
    @JavascriptInterface
    public void granted(String token, String json) { flow.granted(token, json); }

    /** True while a purchase sheet is open / unanswered (the game keeps Buy locked). */
    @JavascriptInterface
    public boolean busy() { return waitKey != null; }

    /** Local prices from Google Play: {productId: {p: formatted price, m: price in micros, c: currency code}}. */
    @JavascriptInterface
    public String prices() { return prices; }

    @JavascriptInterface
    public void buy(final String productId, final String key) {
        act.runOnUiThread(() -> launch(productId, key, null));
    }

    /** T4: Pick 2. The choice is stored durably (req:<reqId>) before the Google Play sheet opens. */
    @JavascriptInterface
    public void buyPick(final String productId, final String key, final String reqId, final String choiceJson) {
        act.runOnUiThread(() -> {
            if (waitKey != null) { done(key, false, "Another purchase is still open"); return; }
            waitKey = key; waitProduct = productId; // hold the lock while the request is written
            flow.request(reqId, productId, choiceJson, System.currentTimeMillis(), ok -> act.runOnUiThread(() -> {
                waitKey = null; waitProduct = null;
                if (!ok) { done(key, false, "Couldn't save your choice. Try again."); return; }
                launch(productId, key, reqId);
            }));
        });
    }

    private void launch(String productId, String key, String reqId) {
        if (waitKey != null) { done(key, false, "Another purchase is still open"); flow.voidRequest(reqId); return; }
        if (!client.isReady()) { connect(); done(key, false, "Store not connected, try again"); flow.voidRequest(reqId); return; }
        waitProduct = productId; waitKey = key; waitReq = reqId;
        QueryProductDetailsParams params = QueryProductDetailsParams.newBuilder()
                .setProductList(Collections.singletonList(QueryProductDetailsParams.Product.newBuilder()
                        .setProductId(productId).setProductType(BillingClient.ProductType.INAPP).build()))
                .build();
        client.queryProductDetailsAsync(params, (r, result) -> act.runOnUiThread(() -> {
            List<ProductDetails> list = result == null ? null : result.getProductDetailsList();
            if (r.getResponseCode() != BillingClient.BillingResponseCode.OK) { fail(why(r)); return; }
            if (list == null || list.isEmpty()) { fail("Item not found on Google Play (" + productId + ")"); return; }
            BillingFlowParams fp = BillingFlowParams.newBuilder()
                    .setProductDetailsParamsList(Collections.singletonList(
                            BillingFlowParams.ProductDetailsParams.newBuilder().setProductDetails(list.get(0)).build()))
                    .build();
            BillingResult res = client.launchBillingFlow(act, fp);
            if (res.getResponseCode() != BillingClient.BillingResponseCode.OK) fail(why(res));
        }));
    }

    private void fail(String why) { String k = waitKey; flow.voidRequest(waitReq); waitKey = null; waitProduct = null; waitReq = null; if (k != null) done(k, false, why); }

    @Override
    public void onPurchasesUpdated(BillingResult r, List<Purchase> purchases) {
        act.runOnUiThread(() -> {
            int code = r.getResponseCode();
            if (code == BillingClient.BillingResponseCode.OK && purchases != null) {
                Map<String, String> keys = new HashMap<>();
                if (waitKey != null) keys.put(waitProduct, waitKey);
                String req = waitReq;
                waitKey = null; waitProduct = null; waitReq = null;
                flow.onPurchases(convert(purchases), keys, false, req); // the game answers the waiting buy from __purchases
            } else if (code == BillingClient.BillingResponseCode.ITEM_ALREADY_OWNED) {
                fail("Your earlier purchase of this item is being finished. Try again in a moment.");
                restore(); // runs the unfinished purchase through the flow (it gets consumed / acknowledged)
            } else {
                fail(code == BillingClient.BillingResponseCode.USER_CANCELED ? "cancelled" : why(r));
            }
        });
    }

    /** IapFlow.Store: consume gem packs, acknowledge one-time products. Called only after a durable grant record. */
    private void finish(String token, String product, boolean oneTime, IapFlow.Done d) {
        act.runOnUiThread(() -> finishNow(token, oneTime, d)); // answers go back to the io thread inside IapFlow
    }

    private void finishNow(String token, boolean oneTime, IapFlow.Done d) {
        if (destroyed) return;
        if (!client.isReady()) { connect(); d.result(false); return; }
        if (oneTime) client.acknowledgePurchase(AcknowledgePurchaseParams.newBuilder().setPurchaseToken(token).build(),
                res -> d.result(res.getResponseCode() == BillingClient.BillingResponseCode.OK));
        else client.consumeAsync(ConsumeParams.newBuilder().setPurchaseToken(token).build(),
                (res, t) -> d.result(res.getResponseCode() == BillingClient.BillingResponseCode.OK || res.getResponseCode() == BillingClient.BillingResponseCode.ITEM_NOT_OWNED));
    }

    /** T12: local prices for every product, sent to the game once Google Play answers. */
    private final JSONObject priceMap = new JSONObject();

    private void loadPrices() { // in chunks of 10 ids (older Play versions limit one details query to 20)
        for (int i = 0; i < PRODUCTS.length; i += 10) {
            List<QueryProductDetailsParams.Product> ps = new ArrayList<>();
            for (int j = i; j < Math.min(i + 10, PRODUCTS.length); j++)
                ps.add(QueryProductDetailsParams.Product.newBuilder().setProductId(PRODUCTS[j]).setProductType(BillingClient.ProductType.INAPP).build());
            client.queryProductDetailsAsync(QueryProductDetailsParams.newBuilder().setProductList(ps).build(), (r, result) -> act.runOnUiThread(() -> addPrices(r, result)));
        }
    }

    private void addPrices(BillingResult r, com.android.billingclient.api.QueryProductDetailsResult result) {
            if (destroyed || r.getResponseCode() != BillingClient.BillingResponseCode.OK || result == null || result.getProductDetailsList() == null) return;
            try {
                JSONObject o = priceMap;
                for (ProductDetails pd : result.getProductDetailsList()) {
                    ProductDetails.OneTimePurchaseOfferDetails d = null;
                    List<ProductDetails.OneTimePurchaseOfferDetails> l = pd.getOneTimePurchaseOfferDetailsList();
                    if (l != null && !l.isEmpty()) d = l.get(0);
                    if (d == null) d = pd.getOneTimePurchaseOfferDetails();
                    if (d == null || d.getFormattedPrice() == null) continue;
                    o.put(pd.getProductId(), new JSONObject().put("p", d.getFormattedPrice()).put("m", d.getPriceAmountMicros()).put("c", d.getPriceCurrencyCode()));
                }
                prices = o.toString();
                js("window.__iapPrices&&__iapPrices(" + prices + ")");
            } catch (Exception ignored) { }
    }

    private void done(String key, boolean ok, String reason) {
        String r = reason == null ? "" : reason.replace("\\", " ").replace("'", " ").replace("\n", " ");
        js("window.__purchaseDone&&__purchaseDone('" + key.replace("'", "") + "'," + ok + ",'" + r + "')");
    }

    private static String why(BillingResult r) {
        String m = r.getDebugMessage();
        return "Google Play error " + r.getResponseCode() + (m == null || m.isEmpty() ? "" : ": " + m);
    }

    private void js(final String code) {
        act.runOnUiThread(() -> { if (!destroyed) web.evaluateJavascript(code, null); });
    }

    void destroy() { destroyed = true; flow.stop(); client.endConnection(); } // a recreated activity starts its own flow
}
