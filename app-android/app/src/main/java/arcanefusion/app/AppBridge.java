package arcanefusion.app;

import android.app.Activity;
import android.content.ActivityNotFoundException;
import android.content.Intent;
import android.net.Uri;
import android.webkit.JavascriptInterface;

import com.google.android.play.core.review.ReviewInfo;
import com.google.android.play.core.review.ReviewManager;
import com.google.android.play.core.review.ReviewManagerFactory;

/** window.AndroidApp: Rate (Play Store page), in-app review (Google's sheet), Share (share sheet) and Exit for the game's Settings and Back dialog. */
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

    /** Google's in-app review sheet. Google decides if it shows (quota); falls through silently otherwise. */
    @JavascriptInterface
    public void review() {
        act.runOnUiThread(() -> {
            try {
                ReviewManager rm = ReviewManagerFactory.create(act);
                rm.requestReviewFlow().addOnCompleteListener(task -> {
                    if (!task.isSuccessful() || act.isFinishing()) return;
                    ReviewInfo info = task.getResult();
                    rm.launchReviewFlow(act, info);
                });
            } catch (RuntimeException ignored) { }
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
