package app.snowway;

import android.content.ClipData;
import android.content.Intent;
import android.net.Uri;
import androidx.core.content.FileProvider;
import com.getcapacitor.JSObject;
import com.getcapacitor.Plugin;
import com.getcapacitor.PluginCall;
import com.getcapacitor.PluginMethod;
import com.getcapacitor.annotation.CapacitorPlugin;
import java.io.File;
import java.io.FileOutputStream;
import java.io.InputStream;
import java.io.OutputStream;
import java.net.HttpURLConnection;
import java.net.URL;

// The app's own native features on Android. The Android web view has no Web Share, so sharing goes through here.
@CapacitorPlugin(name = "SnowWay")
public class SnowWayPlugin extends Plugin {

    // "Share this storm": Android's share sheet with the picture itself plus the message and link.
    @PluginMethod
    public void shareImage(PluginCall call) {
        String raw = call.getString("url");
        String text = call.getString("text", "");
        if (raw == null) { call.reject("snowway.app image url required"); return; }
        final URL image;
        try { image = new URL(new URL("https://snowway.app/"), raw); } catch (Exception e) { call.reject("bad url"); return; }
        if (!"https".equals(image.getProtocol()) || !"snowway.app".equals(image.getHost())) { call.reject("snowway.app image url required"); return; }
        new Thread(() -> {
            try {
                HttpURLConnection conn = (HttpURLConnection) image.openConnection();
                conn.setConnectTimeout(15000);
                conn.setReadTimeout(15000);
                if (conn.getResponseCode() != 200) { call.reject("image download failed"); return; }
                File dir = new File(getContext().getCacheDir(), "share");
                dir.mkdirs();
                File file = new File(dir, "snowway.png");
                try (InputStream in = conn.getInputStream(); OutputStream out = new FileOutputStream(file)) {
                    byte[] buf = new byte[8192];
                    int n;
                    while ((n = in.read(buf)) > 0) out.write(buf, 0, n);
                }
                Uri content = FileProvider.getUriForFile(getContext(), getContext().getPackageName() + ".fileprovider", file);
                Intent send = new Intent(Intent.ACTION_SEND);
                send.setType("image/png");
                send.putExtra(Intent.EXTRA_STREAM, content);
                if (!text.isEmpty()) send.putExtra(Intent.EXTRA_TEXT, text);
                send.setClipData(ClipData.newRawUri("", content));
                send.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION);
                getActivity().runOnUiThread(() -> {
                    getActivity().startActivity(Intent.createChooser(send, null));
                    JSObject ret = new JSObject();
                    ret.put("shared", true);
                    call.resolve(ret);
                });
            } catch (Exception e) {
                call.reject("image download failed");
            }
        }).start();
    }

    // Plain message and link (crew invites, pages without a picture).
    @PluginMethod
    public void shareText(PluginCall call) {
        String text = call.getString("text", "");
        if (text.isEmpty()) { call.reject("text required"); return; }
        Intent send = new Intent(Intent.ACTION_SEND);
        send.setType("text/plain");
        send.putExtra(Intent.EXTRA_TEXT, text);
        getActivity().runOnUiThread(() -> {
            getActivity().startActivity(Intent.createChooser(send, null));
            call.resolve();
        });
    }
}
