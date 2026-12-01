package app.snowway;

import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.content.Intent;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.view.ViewGroup;
import android.webkit.WebView;
import androidx.activity.OnBackPressedCallback;
import androidx.core.graphics.Insets;
import androidx.core.view.ViewCompat;
import androidx.core.view.WindowInsetsCompat;
import androidx.swiperefreshlayout.widget.SwipeRefreshLayout;
import com.getcapacitor.BridgeActivity;
import com.getcapacitor.WebViewListener;

public class MainActivity extends BridgeActivity {

    @Override
    public void onCreate(Bundle savedInstanceState) {
        registerPlugin(SnowWayPlugin.class);
        super.onCreate(savedInstanceState);
        createNotificationChannels();
        addPullToRefresh();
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

    // Pull down at the top of a page to reload the forecast, like other Android apps.
    private void addPullToRefresh() {
        WebView web = bridge == null ? null : bridge.getWebView();
        if (web == null || !(web.getParent() instanceof ViewGroup)) return;
        ViewGroup parent = (ViewGroup) web.getParent();
        int index = parent.indexOfChild(web);
        ViewGroup.LayoutParams params = web.getLayoutParams();
        parent.removeView(web);
        SwipeRefreshLayout refresh = new SwipeRefreshLayout(this);
        refresh.setColorSchemeColors(0xFF67E8F9); // cyan-300
        refresh.setProgressBackgroundColorSchemeColor(0xFF0F172A);
        refresh.addView(web, new ViewGroup.MarginLayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT)); // Capacitor sets edge-to-edge margins on it
        parent.addView(refresh, index, params);
        // Keep the page clear of the status bar and gesture bar (Capacitor did this on the web view itself).
        ViewCompat.setOnApplyWindowInsetsListener(refresh, (v, windowInsets) -> {
            Insets bars = windowInsets.getInsets(WindowInsetsCompat.Type.systemBars() | WindowInsetsCompat.Type.displayCutout());
            if (v.getLayoutParams() instanceof ViewGroup.MarginLayoutParams) {
                ViewGroup.MarginLayoutParams mlp = (ViewGroup.MarginLayoutParams) v.getLayoutParams();
                mlp.setMargins(bars.left, bars.top, bars.right, bars.bottom);
                v.setLayoutParams(mlp);
            } else {
                v.setPadding(bars.left, bars.top, bars.right, bars.bottom);
            }
            return WindowInsetsCompat.CONSUMED;
        });
        // Only when the page is scrolled to the top, so scrolling up inside a page never triggers it.
        refresh.setOnChildScrollUpCallback((p, child) -> web.getScrollY() > 0);
        refresh.setOnRefreshListener(() -> {
            String url = web.getUrl();
            if (url != null && url.startsWith("https://snowway.app")) web.reload(); else web.loadUrl("https://snowway.app/?utm_source=android_app&utm_medium=app");
            web.postDelayed(() -> refresh.setRefreshing(false), 15000); // never leave the spinner stuck
        });
        bridge.addWebViewListener(new WebViewListener() {
            @Override
            public void onPageLoaded(WebView webView) { refresh.setRefreshing(false); }
        });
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
