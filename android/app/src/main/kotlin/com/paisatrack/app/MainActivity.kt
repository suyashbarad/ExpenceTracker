package com.paisatrack.app

import android.content.Intent
import android.os.Bundle
import com.paisatrack.app.widget.WidgetDataHelper
import com.paisatrack.app.widget.WidgetDateChangeReceiver
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    companion object {
        const val CHANNEL_NAME = "com.paisatrack.app/widget"
        const val EXTRA_QUICK_ADD_TYPE = "quick_add_type"
    }

    private var methodChannel: MethodChannel? = null
    private var pendingQuickAddType: String? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        extractQuickAddType(intent)
        WidgetDateChangeReceiver.scheduleMidnightRefresh(this)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val quickType = intent.getStringExtra(EXTRA_QUICK_ADD_TYPE)
        if (quickType == "expense" || quickType == "income") {
            if (methodChannel != null) {
                methodChannel?.invokeMethod("onQuickAdd", quickType)
            } else {
                pendingQuickAddType = quickType
            }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        methodChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL_NAME
        )
        methodChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "updateWidgets" -> {
                    WidgetDataHelper.refreshAllWidgets(applicationContext)
                    WidgetDateChangeReceiver.scheduleMidnightRefresh(applicationContext)
                    result.success(null)
                }
                "getInitialQuickAdd" -> {
                    val value = pendingQuickAddType
                    pendingQuickAddType = null
                    result.success(value)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun extractQuickAddType(intent: Intent?) {
        val quickType = intent?.getStringExtra(EXTRA_QUICK_ADD_TYPE)
        if (quickType == "expense" || quickType == "income") {
            pendingQuickAddType = quickType
        }
    }
}
