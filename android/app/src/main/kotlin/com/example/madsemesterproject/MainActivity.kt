package com.example.madsemesterproject

import android.content.Intent
import android.os.Bundle
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    private val CHANNEL = "app.share/intent"
    private var initialSharedText: String? = null
    private var initialScanId: String? = null
    private var flutterChannel: MethodChannel? = null
    private var pendingSharedText: String? = null
    private var pendingScanId: String? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        extractIntentData(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        extractIntentData(intent)

        pendingScanId?.let { scanId ->
            flutterChannel?.invokeMethod("openScanDetails", scanId)
            pendingScanId = null
        }
        pendingSharedText?.let { text ->
            flutterChannel?.invokeMethod("onSharedText", text)
            pendingSharedText = null
        }
    }

    private fun extractIntentData(intent: Intent?) {
        val scanId = intent?.getStringExtra("scan_id")
        if (!scanId.isNullOrBlank()) {
            pendingScanId = scanId
            if (initialScanId == null) {
                initialScanId = scanId
            }
        }

        if (intent?.action == Intent.ACTION_SEND && intent.type == "text/plain") {
            val text = intent.getStringExtra(Intent.EXTRA_TEXT)
            if (!text.isNullOrBlank()) {
                pendingSharedText = text
                if (initialSharedText == null) {
                    initialSharedText = text
                }
            }
        } else if (intent?.action == Intent.ACTION_VIEW && intent.data != null) {
            val url = intent.data.toString()
            if (!url.isBlank()) {
                pendingSharedText = url
                if (initialSharedText == null) {
                    initialSharedText = url
                }
            }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        flutterChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        flutterChannel?.setMethodCallHandler { call, result ->
            if (call.method == "getInitialSharedText") {
                val text = initialSharedText
                initialSharedText = null
                result.success(text)
            } else if (call.method == "getInitialScanId") {
                val scanId = initialScanId
                initialScanId = null
                result.success(scanId)
            } else {
                result.notImplemented()
            }
        }

        pendingScanId?.let { scanId ->
            flutterChannel?.invokeMethod("openScanDetails", scanId)
            pendingScanId = null
        }
        pendingSharedText?.let { text ->
            flutterChannel?.invokeMethod("onSharedText", text)
            pendingSharedText = null
        }
    }
}
