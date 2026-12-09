package arcanefusion.app;

import android.app.Activity;
import android.content.ActivityNotFoundException;
import android.content.Intent;
import android.net.Uri;
import android.webkit.JavascriptInterface;

/** window.AndroidApp: Rate (Play Store page), Share (share sheet) and Exit for the game's Settings and Back dialog. */
public class AppBridge {
    private final Activity act;

    AppBridge(Activity act) { this.act = act; }

    @JavascriptInterface
    public void rate() {
        act.runOnUiThread(() -> {
            String id = act.getPackageName();
            try {
                act.startActivity(new Intent(Intent.ACTION_VIEW, Uri.parse("market://details?id=" + id)));
            } catch (ActivityNotFoundException e) {
                try {
                    act.startActivity(new Intent(Intent.ACTION_VIEW, Uri.parse("https://play.google.com/store/apps/details?id=" + id)));
                } catch (ActivityNotFoundException ignored) { }
            }
        });
    }

    @JavascriptInterface
    public void share(final String text) {
        act.runOnUiThread(() -> {
            Intent send = new Intent(Intent.ACTION_SEND);
            send.setType("text/plain");
            send.putExtra(Intent.EXTRA_SUBJECT, "Arcane Fusion");
            send.putExtra(Intent.EXTRA_TEXT, text);
            try { act.startActivity(Intent.createChooser(send, "Share Arcane Fusion")); } catch (ActivityNotFoundException ignored) { }
        });
    }

    @JavascriptInterface
    public void exit() {
        act.runOnUiThread(act::finish);
    }
}
