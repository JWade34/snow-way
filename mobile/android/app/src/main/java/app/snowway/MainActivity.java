package app.snowway;

import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.content.Intent;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.webkit.WebView;
import androidx.activity.OnBackPressedCallback;
import com.getcapacitor.BridgeActivity;

public class MainActivity extends BridgeActivity {

    @Override
    public void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        createNotificationChannels();
        // Android's Back gesture goes to the previous page, like a browser. On the first page it leaves the app.
        getOnBackPressedDispatcher().addCallback(this, new OnBackPressedCallback(true) {
            @Override
            public void handleOnBackPressed() {
                WebView web = bridge == null ? null : bridge.getWebView();
                if (web != null && web.canGoBack()) {
                    web.goBack();
                } else {
                    setEnabled(false);
                    getOnBackPressedDispatcher().onBackPressed();
                    setEnabled(true);
                }
            }
        });
        openSnowWayLink(getIntent());
    }

    @Override
    protected void onNewIntent(Intent intent) {
        super.onNewIntent(intent);
        openSnowWayLink(intent);
    }

    // Notification channels: people can mute or change each kind in Android settings. Fcm::CHANNELS (server) names them.
    private void createNotificationChannels() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return;
        NotificationManager manager = getSystemService(NotificationManager.class);
        if (manager == null) return;
        manager.createNotificationChannel(channel("powder", "Powder alerts", "Big storms at the resorts you follow, and your crews' alerts.", NotificationManager.IMPORTANCE_HIGH));
        manager.createNotificationChannel(channel("weekly", "Thursday Powder Report", "The week's 3 snowiest resorts, once a week.", NotificationManager.IMPORTANCE_DEFAULT));
        manager.createNotificationChannel(channel("deals", "Gear sales", "A few big ski gear sales a season.", NotificationManager.IMPORTANCE_LOW));
    }

    private NotificationChannel channel(String id, String name, String description, int importance) {
        NotificationChannel c = new NotificationChannel(id, name, importance);
        c.setDescription(description);
        return c;
    }

    // A tapped snowway.app link (search result, text message, email) opens that page in the app, not the home page.
    private void openSnowWayLink(Intent intent) {
        if (intent == null || bridge == null) return;
        Uri uri = intent.getData();
        if (uri == null || !"https".equals(uri.getScheme()) || !"snowway.app".equals(uri.getHost())) return;
        Uri.Builder url = uri.buildUpon();
        if (uri.getQueryParameter("utm_source") == null) url.appendQueryParameter("utm_source", "android_app").appendQueryParameter("utm_medium", "app_link");
        bridge.getWebView().loadUrl(url.build().toString());
    }
}
