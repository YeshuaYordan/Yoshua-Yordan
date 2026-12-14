package arcanefusion.app;

import android.app.Activity;
import android.util.AtomicFile;
import android.webkit.JavascriptInterface;

import org.json.JSONObject;

import java.io.File;
import java.nio.charset.StandardCharsets;

/**
 * Native storage for the game's save, exposed as window.AndroidSave.
 *  - A second copy of the save (files/save/save.json), so progress does not depend on localStorage alone.
 *  - The epoch log, kept in the shared Ledger (files/iap/ledger.json, one owner, one io thread). Delete My Data
 *    retires the active epoch and starts a new one; the purchase records in the same file stay (D3).
 *  - A restored-data check: no_backup/install.id is never included in Android backups, so app data without it
 *    means the data came back from a backup restore.
 * Every write is durable (Durable: AtomicFile + our own fsync + read-back check).
 */
public class SaveStore {
    private final File saveFile, marker;
    private final Ledger ledger;
    private boolean restored = false;

    public SaveStore(Activity act, Ledger ledger) {
        this.ledger = ledger;
        File files = act.getFilesDir();
        saveFile = new File(new File(files, "save"), "save.json");
        marker = new File(act.getNoBackupFilesDir(), "install.id");
        saveFile.getParentFile().mkdirs();
        boolean hasData = saveFile.exists() || new File(saveFile.getPath() + ".new").exists() || ledger.fileExisted();
        if (!marker.exists()) {
            restored = hasData;
            Durable.write(marker, ledger.hex(16).getBytes(StandardCharsets.UTF_8));
        }
    }

    private String info(JSONObject o) {
        if (o == null) return "";
        try { return o.put("restored", restored).toString(); } catch (Exception e) { return ""; }
    }

    // ---- JavaScript API ----

    /** The native copy of the save, or "" when there is none or it can't be read. */
    @JavascriptInterface
    public synchronized String load() {
        byte[] b = Durable.read(saveFile);
        return b == null ? "" : new String(b, StandardCharsets.UTF_8);
    }

    /** Writes the native copy of the save; true only when the data is on storage and reads back identical. */
    @JavascriptInterface
    public synchronized boolean write(String json) {
        if (json == null) return false;
        return Durable.write(saveFile, json.getBytes(StandardCharsets.UTF_8));
    }

    /** Removes the native copy of the save (Delete My Data). The ledger (epoch log + purchase records) stays. */
    @JavascriptInterface
    public synchronized boolean clear() {
        new AtomicFile(saveFile).delete();
        return !saveFile.exists();
    }

    /** {log, active, restored, lost, rev} as JSON. */
    @JavascriptInterface
    public String epochs() { return ledger.call(() -> info(ledger.epochInfo()), ""); }

    /** Starts the epoch log with this id when it is empty (first launch, or a save carried over). "" on failure. */
    @JavascriptInterface
    public String adoptEpoch(final String id) { return ledger.call(() -> info(ledger.adoptEpoch(id)), ""); }

    /** Retires the active epoch and starts a new one (Delete My Data). Durable before it returns; "" on failure. */
    @JavascriptInterface
    public String newEpoch() { return ledger.call(() -> info(ledger.newEpoch()), ""); }
}
