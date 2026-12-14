package arcanefusion.app;

import android.util.AtomicFile;

import java.io.File;
import java.io.FileOutputStream;
import java.io.IOException;
import java.util.Arrays;

/**
 * Durable file writes: AtomicFile + our own fsync + a read-back check. AtomicFile.finishWrite can't report errors,
 * so a write only counts once the data has been read back from storage and is identical.
 */
final class Durable {
    private Durable() { }

    /** Test hook (null in the app): called at each stage of a write ("start", "write", "sync", "finish", "read") and may throw. */
    interface Fault { void at(File f, String stage) throws IOException; }
    static volatile Fault fault = null;

    private static void hit(File f, String stage) throws IOException { Fault x = fault; if (x != null) x.at(f, stage); }

    static boolean write(File f, byte[] data) {
        AtomicFile af = new AtomicFile(f);
        FileOutputStream out = null;
        try {
            hit(f, "start");
            out = af.startWrite();
            hit(f, "write");
            out.write(data);
            out.flush();
            hit(f, "sync");
            out.getFD().sync(); // throws SyncFailedException if the data didn't reach storage
            hit(f, "finish");
            af.finishWrite(out);
            out = null;
            byte[] back = read(f);
            return back != null && Arrays.equals(back, data);
        } catch (Exception e) {
            if (out != null) try { af.failWrite(out); } catch (Exception ignored) { }
            return false;
        }
    }

    static byte[] read(File f) {
        try { hit(f, "read"); return new AtomicFile(f).readFully(); } catch (Exception e) { return null; }
    }
}
