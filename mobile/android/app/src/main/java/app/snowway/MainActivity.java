package app.snowway;

import android.content.Intent;
import android.net.Uri;
import android.os.Bundle;
import android.webkit.WebView;
import androidx.activity.OnBackPressedCallback;
import com.getcapacitor.BridgeActivity;

public class MainActivity extends BridgeActivity {

    @Override
    public void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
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
