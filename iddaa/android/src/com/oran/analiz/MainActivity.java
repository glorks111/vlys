package com.oran.analiz;

import android.app.Activity;
import android.content.Context;
import android.content.Intent;
import android.graphics.Color;
import android.net.ConnectivityManager;
import android.net.NetworkInfo;
import android.net.Uri;
import android.os.Bundle;
import android.webkit.WebResourceRequest;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;

/** Oran eşleştirme analizi sayfasını (gh-pages/iddaa) açan basit uygulama. */
public class MainActivity extends Activity {
    static final String ADRES = "https://glorks111.github.io/vlys/iddaa/";
    static final String ALAN = "glorks111.github.io";
    private WebView web;

    @Override
    protected void onCreate(Bundle b) {
        super.onCreate(b);
        getWindow().setStatusBarColor(Color.parseColor("#0f1216"));
        web = new WebView(this);
        web.setBackgroundColor(Color.parseColor("#0f1216"));
        WebSettings s = web.getSettings();
        s.setJavaScriptEnabled(true);
        s.setDomStorageEnabled(true);
        // İnternet yoksa en son açılan sayfa önbellekten gösterilir
        s.setCacheMode(cevrimici() ? WebSettings.LOAD_DEFAULT : WebSettings.LOAD_CACHE_ELSE_NETWORK);
        web.setWebViewClient(new WebViewClient() {
            @Override
            public boolean shouldOverrideUrlLoading(WebView v, WebResourceRequest r) {
                Uri u = r.getUrl();
                if (ALAN.equals(u.getHost()) && !u.getPath().endsWith(".xlsx")) return false;
                disariAc(u);
                return true;
            }
        });
        // Excel indirme: tarayıcıya / indirme yöneticisine bırak
        web.setDownloadListener((url, ua, cd, mime, len) -> disariAc(Uri.parse(url)));
        setContentView(web);
        if (b != null) web.restoreState(b); else web.loadUrl(ADRES);
    }

    private boolean cevrimici() {
        ConnectivityManager cm = (ConnectivityManager) getSystemService(Context.CONNECTIVITY_SERVICE);
        NetworkInfo n = cm == null ? null : cm.getActiveNetworkInfo();
        return n != null && n.isConnected();
    }

    private void disariAc(Uri u) {
        try { startActivity(new Intent(Intent.ACTION_VIEW, u)); } catch (Exception ignored) { }
    }

    @Override
    protected void onResume() {
        super.onResume();
        // Uygulamaya her dönüşte en güncel analizi göster
        if (web != null && cevrimici() && web.getUrl() != null && web.getUrl().startsWith(ADRES)) web.reload();
    }

    @Override
    protected void onSaveInstanceState(Bundle b) {
        super.onSaveInstanceState(b);
        web.saveState(b);
    }

    @Override
    public void onBackPressed() {
        if (web.canGoBack()) web.goBack(); else super.onBackPressed();
    }
}
