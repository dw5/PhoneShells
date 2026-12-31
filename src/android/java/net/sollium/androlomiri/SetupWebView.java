package net.sollium.androlomiri;

import android.app.Activity;
import android.content.Intent;
import android.view.Gravity;
import android.view.View;
import android.view.ViewGroup;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import android.widget.PopupWindow;

/**
 * Shows the first-run setup progress (or unsupported-device page) in a fullscreen WebView on the
 * activity's UI thread. Android's WebView and PopupWindow must always be created and accessed on
 * the main UI thread; re-entering {@code show} on resume or screen rotation reuses the existing
 * WebView instead of spawning a duplicate one.
 */
public final class SetupWebView {
    private static Activity currentActivity;
    private static WebView webView;
    private static PopupWindow popup;
    private static String currentUrl;
    /** Where the setup page goes when everything is installed. */
    private static final String FINISHED_URL = "androlomiri://finished";
    private static boolean finished;

    private SetupWebView() {}

    public static void show(final Activity activity, final String url) {
        activity.runOnUiThread(new Runnable() {
            @Override
            public void run() {
                showOnUiThread(activity, url);
            }
        });
    }

    private static void showOnUiThread(final Activity activity, final String url) {
        if (finished) {
            restart(activity);
            return;
        }
        if (currentActivity == activity && webView != null && popup != null) {
            if (!url.equals(currentUrl)) {
                currentUrl = url;
                webView.loadUrl(url);
            }
            if (!popup.isShowing()) {
                attachPopup(activity, popup);
            }
            return;
        }

        dismissCurrent();

        currentActivity = activity;
        currentUrl = url;

        webView = new WebView(activity);
        webView.getSettings().setJavaScriptEnabled(true);
        webView.setWebViewClient(new WebViewClient() {
            @Override
            @SuppressWarnings("deprecation") // The replacement needs API 24's WebResourceRequest.
            public boolean shouldOverrideUrlLoading(WebView view, String target) {
                if (!FINISHED_URL.equals(target)) {
                    return false;
                }
                finished = true;
                // Android doesn't let an app in the background open anything. In that case it
                // restarts when the user comes back, through `show`.
                if (activity.hasWindowFocus() || (popup != null && popup.isShowing() && view.hasWindowFocus())) {
                    restart(activity);
                }
                return true;
            }
        });
        webView.loadUrl(url);

        popup = new PopupWindow(
                webView,
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT);
        attachPopup(activity, popup);
    }

    private static void restart(Activity activity) {
        activity.startActivity(new Intent(activity, RestartActivity.class)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK));
    }

    private static void attachPopup(final Activity activity, final PopupWindow targetPopup) {
        final View decorView = activity.getWindow().getDecorView();
        decorView.post(new Runnable() {
            @Override
            public void run() {
                if (currentActivity != activity
                        || popup != targetPopup
                        || activity.isFinishing()
                        || activity.isDestroyed()
                        || targetPopup.isShowing()) {
                    return;
                }
                targetPopup.showAtLocation(decorView, Gravity.CENTER, 0, 0);
            }
        });
    }

    private static void dismissCurrent() {
        if (popup != null) {
            try {
                if (popup.isShowing()) {
                    popup.dismiss();
                }
            } catch (IllegalArgumentException ignored) {
                // Activity window was already detached.
            }
            popup = null;
        }
        if (webView != null) {
            webView.destroy();
            webView = null;
        }
        currentActivity = null;
        currentUrl = null;
    }
}
