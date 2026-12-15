package com.example.moto_tracker

import android.content.ComponentName
import android.content.pm.PackageManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "moto_tracker/icon"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            if (call.method == "setIconLevel") {
                val level = call.argument<String>("level") ?: "full"
                try {
                    setIconLevel(level)
                    result.success(true)
                } catch (e: Exception) {
                    result.error("ICON_ERROR", e.message, null)
                }
            } else {
                result.notImplemented()
            }
        }
    }

    private fun setIconLevel(level: String) {
        val pm = packageManager
        val pkg = packageName
        val aliases = mapOf(
            "full" to "$pkg.IconFull",
            "good" to "$pkg.IconGood",
            "mid" to "$pkg.IconMid",
            "low" to "$pkg.IconLow",
            "critical" to "$pkg.IconCritical"
        )
        val target = aliases[level] ?: aliases["full"]!!

        // Enable target first to avoid a window with no launcher activity.
        for ((_, name) in aliases) {
            val component = ComponentName(pkg, name)
            val state = if (name == target) {
                PackageManager.COMPONENT_ENABLED_STATE_ENABLED
            } else {
                PackageManager.COMPONENT_ENABLED_STATE_DISABLED
            }
            pm.setComponentEnabledSetting(
                component,
                state,
                PackageManager.DONT_KILL_APP
            )
        }
    }
}
