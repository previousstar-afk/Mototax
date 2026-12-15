package com.mototax.app

import android.annotation.SuppressLint
import android.content.pm.ApplicationInfo
import android.graphics.Color
import android.os.Bundle
import android.webkit.JavascriptInterface
import android.webkit.WebView
import androidx.activity.ComponentActivity
import androidx.activity.SystemBarStyle
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import org.json.JSONObject

class MainActivity : ComponentActivity() {
    private lateinit var store: Store
    private var mig: WebView? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        enableEdgeToEdge(
            statusBarStyle = SystemBarStyle.dark(Color.TRANSPARENT),
            navigationBarStyle = SystemBarStyle.dark(Color.TRANSPARENT),
        )
        super.onCreate(savedInstanceState)
        store = Store(applicationContext)
        val debuggable = (applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE) != 0
        var demo = DemoOpts()
        if (debuggable && intent.getBooleanExtra("demo", false)) {
            store.replace(demoData())
            demo = DemoOpts(
                tab = intent.getIntExtra("tab", 0),
                sheet = intent.getStringExtra("sheet")?.takeIf { it.isNotBlank() },
                tour = intent.getBooleanExtra("tour", false),
                month = intent.getBooleanExtra("month", false),
            )
        } else if (!store.hasData()) {
            migrateFromWebVersion()
        }
        setContent { MototaxApp(store, demo) }
    }

    /** Reads data saved by the earlier web-based version (WebView localStorage) once. */
    inner class Bridge {
        @JavascriptInterface
        fun got(raw: String?) {
            runOnUiThread {
                if (!raw.isNullOrBlank() && !store.hasData()) {
                    try { store.replace(fromJson(JSONObject(raw))) } catch (e: Exception) { }
                }
                mig?.destroy()
                mig = null
            }
        }
    }

    @SuppressLint("SetJavaScriptEnabled")
    private fun migrateFromWebVersion() {
        try {
            val wv = WebView(this)
            mig = wv
            wv.settings.javaScriptEnabled = true
            wv.settings.domStorageEnabled = true
            wv.addJavascriptInterface(Bridge(), "Mig")
            wv.loadUrl("file:///android_asset/migrate.html")
        } catch (e: Exception) {
            mig = null
        }
    }
}
