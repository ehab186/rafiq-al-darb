package com.rafiqaldarb.app

import android.content.Intent
import android.content.ActivityNotFoundException
import android.content.pm.PackageManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "rafiq_al_darb/native"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "appVersion" -> result.success(appVersion())
                    "shareText" -> shareText(call.argument<String>("text"), result)
                    else -> result.notImplemented()
                }
            }
    }

    private fun shareText(text: String?, result: MethodChannel.Result) {
        if (text.isNullOrBlank()) {
            result.error("EMPTY_TEXT", "Text to share is empty", null)
            return
        }
        val sendIntent = Intent(Intent.ACTION_SEND).apply {
            type = "text/plain"
            putExtra(Intent.EXTRA_TEXT, text)
        }
        try {
            startActivity(Intent.createChooser(sendIntent, null))
            result.success(true)
        } catch (error: ActivityNotFoundException) {
            result.error("NO_SHARE_TARGET", "No share target is available", null)
        }
    }

    @Suppress("DEPRECATION")
    private fun appVersion(): String? {
        return try {
            val packageInfo = packageManager.getPackageInfo(packageName, 0)
            packageInfo.versionName
        } catch (error: PackageManager.NameNotFoundException) {
            null
        }
    }
}
