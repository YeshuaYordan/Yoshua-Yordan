package arcanefusion.app;

import android.annotation.SuppressLint;
import android.app.Activity;
import android.content.pm.ActivityInfo;
import android.os.Bundle;
import android.view.View;
import android.view.WindowInsets;
import android.view.WindowInsetsController;
import android.webkit.WebResourceRequest;
import android.webkit.WebResourceResponse;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import androidx.webkit.WebViewAssetLoader;

public class MainActivity extends Activity {
    private WebView web;
    private PlayBilling billing;
    private PlayGamesBridge games;
    private AdsBridge ads;
    private TimeBridge time;
    private float safeTop = 0;

    @SuppressLint("SetJavaScriptEnabled")
    @Override
    protected void onCreate(Bundle state) {
        super.onCreate(state);
        // Portrait on phones only. No orientation lock in the manifest (Play: large screens must allow rotation and resizing);
        // on tablets / foldables the game is shown letterboxed in any orientation.
        if (getResources().getConfiguration().smallestScreenWidthDp < 600) setRequestedOrientation(ActivityInfo.SCREEN_ORIENTATION_PORTRAIT);
        buildWeb();
        // Android 13+ back gesture (predictive back is on by default when targeting Android 16): the game handles it (closes a panel,
        // pauses, or asks "Exit the game?"); if the page can't answer, the game goes to the background as before
        if (android.os.Build.VERSION.SDK_INT >= 33)
            getOnBackInvokedDispatcher().registerOnBackInvokedCallback(android.window.OnBackInvokedDispatcher.PRIORITY_DEFAULT, this::handleBack);
        hideBars();
        if (state != null) web.restoreState(state);
        else web.loadUrl(GAME_URL);
    }

    private static final String GAME_URL = "https://appassets.androidplatform.net/assets/game/index.html";
    private int crashes = 0;
    private long lastCrash = 0;

    /** The WebView, its client and every JS bridge (they all hold the WebView, so a new WebView gets new bridges). */
    @SuppressLint("SetJavaScriptEnabled")
    private void buildWeb() {
        final WebViewAssetLoader loader = new WebViewAssetLoader.Builder()
                .addPathHandler("/assets/", new WebViewAssetLoader.AssetsPathHandler(this))
                .build();
        web = new WebView(this);
        web.setBackgroundColor(0xff000000);
        WebSettings s = web.getSettings();
        s.setJavaScriptEnabled(true);
        s.setDomStorageEnabled(true);
        s.setDatabaseEnabled(true);
        s.setMediaPlaybackRequiresUserGesture(false);
        s.setTextZoom(100);
        s.setAllowFileAccess(false);
        s.setAllowContentAccess(false);
        web.setWebViewClient(new WebViewClient() {
            @Override
            public WebResourceResponse shouldInterceptRequest(WebView v, WebResourceRequest r) {
                return loader.shouldInterceptRequest(r.getUrl());
            }
            @Override
            public void onPageStarted(WebView v, String url, android.graphics.Bitmap icon) { if (billing != null) billing.onPageGone(); }
            @Override
            public void onPageFinished(WebView v, String url) { sendSafeTop(); if (games != null) games.notifyPage(); } // billing waits for the game's AndroidBilling.ready()
            @Override
            public boolean onRenderProcessGone(WebView v, android.webkit.RenderProcessGoneDetail d) { // T9: WebView renderer crashed or was killed for memory
                if (v != web) { v.destroy(); return true; }
                long now = android.os.SystemClock.elapsedRealtime();
                if (now - lastCrash < 60000) crashes++; else crashes = 1;
                lastCrash = now;
                if (crashes > 3) { finish(); return true; } // keeps crashing: close instead of looping (the save is on storage)
                recreateWeb();
                return true;
            }
            @Override
            public boolean shouldOverrideUrlLoading(WebView v, WebResourceRequest r) {
                return !"appassets.androidplatform.net".equals(r.getUrl().getHost());
            }
        });
        Ledger ledger = Ledger.get(getFilesDir()); // one owner of files/iap/ledger.json (epoch log + purchase records)
        billing = new PlayBilling(this, web, ledger);
        web.addJavascriptInterface(billing, "AndroidBilling");
        games = new PlayGamesBridge(this, web);
        web.addJavascriptInterface(games, "AndroidGames");
        ads = new AdsBridge(this, web);
        web.addJavascriptInterface(ads, "AndroidAds");
        web.addJavascriptInterface(new AppBridge(this), "AndroidApp");
        web.addJavascriptInterface(new SaveStore(this, ledger), "AndroidSave"); // native save copy + epoch log (Phase 00 T1)
        if (time == null) time = new TimeBridge(this); // T11: one per activity (kept when the WebView is rebuilt)
        web.addJavascriptInterface(time, "AndroidTime");
        web.setOnApplyWindowInsetsListener((v, insets) -> {
            int top = 0;
            if (android.os.Build.VERSION.SDK_INT >= 28 && insets.getDisplayCutout() != null) top = insets.getDisplayCutout().getSafeInsetTop();
            safeTop = top / getResources().getDisplayMetrics().density;
            sendSafeTop();
            return v.onApplyWindowInsets(insets);
        });
        setContentView(web);
    }

    /** T9: a dead renderer can't be reused: drop the WebView and its bridges, build new ones and reload the game (it loads its save). */
    private void recreateWeb() {
        WebView old = web;
        if (billing != null) billing.destroy();
        billing = null; games = null; ads = null;
        android.view.ViewGroup parent = (android.view.ViewGroup) old.getParent();
        if (parent != null) parent.removeView(old);
        old.destroy();
        buildWeb();
        hideBars();
        web.loadUrl(GAME_URL);
    }

    private void hideBars() {
        if (android.os.Build.VERSION.SDK_INT >= 30) {
            WindowInsetsController c = getWindow().getInsetsController();
            if (c != null) {
                c.hide(WindowInsets.Type.systemBars());
                c.setSystemBarsBehavior(WindowInsetsController.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE);
            }
        } else {
            getWindow().getDecorView().setSystemUiVisibility(View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY
                    | View.SYSTEM_UI_FLAG_FULLSCREEN | View.SYSTEM_UI_FLAG_HIDE_NAVIGATION
                    | View.SYSTEM_UI_FLAG_LAYOUT_STABLE | View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN
                    | View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION);
        }
    }

    private void sendSafeTop() { web.evaluateJavascript("window.setSafeTop&&setSafeTop(" + safeTop + ")", null); }

    @Override public void onWindowFocusChanged(boolean has) { super.onWindowFocusChanged(has); if (has) hideBars(); }
    @Override protected void onPause() { super.onPause(); web.evaluateJavascript("window.setAway&&setAway(true)", null); web.onPause(); }
    @Override protected void onResume() { super.onResume(); web.onResume(); web.evaluateJavascript("window.setAway&&setAway(false)", null); hideBars(); if (billing != null) billing.onResume(); if (time != null) time.refreshAsync(); }
    @Override protected void onSaveInstanceState(Bundle out) { super.onSaveInstanceState(out); web.saveState(out); }
    private void handleBack() {
        web.evaluateJavascript("window.onBackKey?onBackKey():false", v -> { if (!"true".equals(v)) moveTaskToBack(true); });
    }
    @Override public void onBackPressed() { handleBack(); }
    @Override protected void onDestroy() { if (billing != null) billing.destroy(); if (time != null) time.destroy(); web.destroy(); super.onDestroy(); }
}
