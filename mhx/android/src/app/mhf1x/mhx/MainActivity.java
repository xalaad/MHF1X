package app.mhf1x.mhx;

import android.Manifest;
import android.app.Activity;
import android.content.ActivityNotFoundException;
import android.content.ClipData;
import android.content.ClipboardManager;
import android.content.Intent;
import android.graphics.Color;
import android.graphics.Insets;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.provider.Settings;
import android.view.HapticFeedbackConstants;
import android.view.View;
import android.view.WindowInsets;
import android.webkit.JavascriptInterface;
import android.webkit.WebResourceRequest;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import android.widget.FrameLayout;

/** The window: one page that comes with the app. It loads nothing from the internet. */
public final class MainActivity extends Activity implements Core.Screen {
    private static final String PAGE = "file:///android_asset/index.html", GITHUB = "https://github.com/xalaad/MHF1X";
    private static final int FOLDER = 1;
    private WebView page;
    private boolean ready;

    @Override protected void onCreate(Bundle saved) {
        super.onCreate(saved);
        FrameLayout around = new FrameLayout(this);
        around.setBackgroundColor(Color.rgb(17, 28, 18));
        page = new WebView(this);
        page.setBackgroundColor(Color.TRANSPARENT);
        page.setOverScrollMode(View.OVER_SCROLL_NEVER);
        WebSettings s = page.getSettings();
        s.setJavaScriptEnabled(true);
        s.setAllowFileAccess(false);
        s.setAllowContentAccess(false);
        s.setBlockNetworkLoads(true);
        page.setWebViewClient(new WebViewClient() {
            @Override public boolean shouldOverrideUrlLoading(WebView v, WebResourceRequest r) { return true; } // it stays on its page
            @Override public void onPageFinished(WebView v, String url) { ready = true; Core.get(MainActivity.this).take(null); }
        });
        page.addJavascriptInterface(new Presses(), "MHX");
        around.addView(page);
        setContentView(around);
        around.setOnApplyWindowInsetsListener((v, in) -> {
            if (Build.VERSION.SDK_INT >= 30) {
                Insets i = in.getInsets(WindowInsets.Type.systemBars() | WindowInsets.Type.displayCutout() | WindowInsets.Type.ime());
                v.setPadding(i.left, i.top, i.right, i.bottom);
            } else v.setPadding(in.getSystemWindowInsetLeft(), in.getSystemWindowInsetTop(), in.getSystemWindowInsetRight(), in.getSystemWindowInsetBottom());
            return in;
        });
        page.loadUrl(PAGE);
        if (saved == null) asked(getIntent());
    }

    /** From a notification: a flare to show or to join. */
    private void asked(Intent i) {
        String flare = i == null ? null : i.getStringExtra("flare");
        if (flare == null || flare.isEmpty()) return;
        Core.get(this).asked = flare;
        if (ready) Core.get(this).take(null);
    }
    @Override protected void onNewIntent(Intent i) { super.onNewIntent(i); asked(i); }

    @Override protected void onStart() { super.onStart(); Core.get(this).seen(this); }
    @Override protected void onStop() { Core.get(this).seen(null); super.onStop(); }
    @Override protected void onDestroy() { page.destroy(); super.onDestroy(); }
    @Override public void onBackPressed() { page.evaluateJavascript("back()", went -> { if (!"true".equals(went)) moveTaskToBack(true); }); }

    @Override public void show(String what, Object value) {
        if (what.equals("state")) { boolean making = Json.get(value, "making") instanceof Integer && (Integer) Json.get(value, "making") >= 0; runOnUiThread(() -> page.setKeepScreenOn(making)); }
        String call = "show(" + Json.write(what) + "," + Json.write(value) + ")";
        runOnUiThread(() -> { if (ready && !isDestroyed()) page.evaluateJavascript(call, null); });
    }

    @Override protected void onActivityResult(int what, int result, Intent data) {
        super.onActivityResult(what, result, data);
        if (what == FOLDER && result == RESULT_OK && data != null && data.getData() != null) Core.get(this).opened(data.getData());
    }

    private void open(Intent i) { try { startActivity(i); } catch (ActivityNotFoundException e) { show("note", Json.of("text", "No app on this phone can open that.", "bad", true)); } }

    private final class Presses {
        @JavascriptInterface public void send(String text) {
            Object q = Json.read(text);
            runOnUiThread(() -> {
                switch (Json.text(q, "do")) {
                    case "folder":
                        try { startActivityForResult(new Intent(Intent.ACTION_OPEN_DOCUMENT_TREE).addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION | Intent.FLAG_GRANT_WRITE_URI_PERMISSION | Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION), FOLDER); }
                        catch (ActivityNotFoundException e) { show("note", Json.of("text", "This phone has no window to choose folders.", "bad", true)); }
                        break;
                    case "ppsspp": open(new Intent(Intent.ACTION_VIEW, Uri.parse("https://www.ppsspp.org/download/"))); break;
                    case "tick": page.performHapticFeedback(HapticFeedbackConstants.VIRTUAL_KEY); break;
                    case "site": open(new Intent(Intent.ACTION_VIEW, Uri.parse("https://mhf1x.vercel.app/"))); break;
                    case "quest": if (Json.text(q, "value").matches("[a-z0-9-]+")) open(new Intent(Intent.ACTION_VIEW, Uri.parse("https://mhf1x.vercel.app/quests/" + Json.text(q, "value") + "/"))); break;
                    case "getapp": open(new Intent(Intent.ACTION_VIEW, Uri.parse(Patch.APPS + "MHX.apk"))); break;
                    case "github": open(new Intent(Intent.ACTION_VIEW, Uri.parse(GITHUB))); break;
                    case "news": open(new Intent(Intent.ACTION_VIEW, Uri.parse(GITHUB + "/releases"))); break;
                    case "problem": open(new Intent(Intent.ACTION_VIEW, Uri.parse(GITHUB + "/issues"))); break;
                    case "info": open(new Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.fromParts("package", Core.get(MainActivity.this).ppsspp(), null))); break;
                    case "hotspot": open(new Intent(Settings.ACTION_WIRELESS_SETTINGS)); break;
                    case "clip": getSystemService(ClipboardManager.class).setPrimaryClip(ClipData.newPlainText("MHX", Json.text(q, "value"))); break;
                    case "tell":
                    case "host":
                        if (Build.VERSION.SDK_INT >= 33 && Json.get(q, "on") == Boolean.TRUE) requestPermissions(new String[] { Manifest.permission.POST_NOTIFICATIONS }, 2);
                        // and then as all others
                    default: Core.get(MainActivity.this).take(q);
                }
            });
        }
    }
}
