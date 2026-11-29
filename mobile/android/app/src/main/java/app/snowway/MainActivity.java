package app.snowway;

import android.content.Intent;
import android.net.Uri;
import android.os.Bundle;
import com.getcapacitor.BridgeActivity;

public class MainActivity extends BridgeActivity {

    @Override
    public void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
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
