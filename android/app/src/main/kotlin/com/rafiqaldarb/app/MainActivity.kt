package com.rafiqaldarb.app

import android.content.Intent
import android.content.ActivityNotFoundException
import android.content.pm.PackageManager
import android.media.AudioManager
import android.media.ToneGenerator
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "rafiq_al_darb/native"
    private val qiblaSensorChannelName = "rafiq_al_darb/qibla_sensors"
    private var qiblaSensorHandler: QiblaSensorHandler? = null

    private val beepHandler = Handler(Looper.getMainLooper())
    private var toneGenerator: ToneGenerator? = null
    private var beepGeneration = 0

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        qiblaSensorHandler?.dispose()
        val sensorHandler = QiblaSensorHandler(this)
        qiblaSensorHandler = sensorHandler
        EventChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            qiblaSensorChannelName,
        ).setStreamHandler(sensorHandler)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "appVersion" -> result.success(appVersion())
                    "shareText" -> shareText(call.argument<String>("text"), result)
                    "setQiblaLocation" -> setQiblaLocation(call, result)
                    "playQiblaBeep" -> result.success(playQiblaBeep())
                    "stopQiblaBeep" -> {
                        stopQiblaBeepInternal()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun setQiblaLocation(
        call: MethodCall,
        result: MethodChannel.Result,
    ) {
        val latitude = call.argument<Number>("latitude")?.toDouble()
        val longitude = call.argument<Number>("longitude")?.toDouble()
        val valid = latitude != null &&
            longitude != null &&
            latitude.isFinite() &&
            longitude.isFinite() &&
            latitude in -90.0..90.0 &&
            longitude in -180.0..180.0
        if (!valid) {
            result.error("INVALID_LOCATION", "Invalid coordinates", null)
            return
        }
        qiblaSensorHandler?.setLocation(latitude!!, longitude!!)
        result.success(null)
    }

    private fun playQiblaBeep(): Boolean {
        stopQiblaBeepInternal()
        val generator = try {
            ToneGenerator(AudioManager.STREAM_MUSIC, 100)
        } catch (_: RuntimeException) {
            null
        } ?: return false

        toneGenerator = generator
        val generation = beepGeneration
        val tone = ToneGenerator.TONE_PROP_BEEP
        return try {
            if (!generator.startTone(tone, 120)) {
                stopQiblaBeepInternal()
                return false
            }
            beepHandler.postDelayed({
                if (generation != beepGeneration) {
                    return@postDelayed
                }
                try {
                    generator.stopTone()
                } catch (_: RuntimeException) {
                    // تجاهل أخطاء إيقاف النغمة أثناء الإغلاق.
                }
            }, 140)
            beepHandler.postDelayed({
                if (generation != beepGeneration) {
                    return@postDelayed
                }
                try {
                    generator.startTone(tone, 120)
                } catch (_: RuntimeException) {
                    stopQiblaBeepInternal()
                }
            }, 300)
            beepHandler.postDelayed({
                if (generation != beepGeneration) {
                    return@postDelayed
                }
                stopQiblaBeepInternal()
            }, 460)
            true
        } catch (_: RuntimeException) {
            stopQiblaBeepInternal()
            false
        }
    }

    private fun stopQiblaBeepInternal() {
        beepGeneration++
        beepHandler.removeCallbacksAndMessages(null)
        val generator = toneGenerator
        toneGenerator = null
        if (generator != null) {
            try {
                generator.stopTone()
            } catch (_: RuntimeException) {
                // تجاهل أخطاء الإيقاف.
            }
            try {
                generator.release()
            } catch (_: RuntimeException) {
                // تجاهل أخطاء التحرير.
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

    override fun onPause() {
        stopQiblaBeepInternal()
        super.onPause()
    }

    override fun onDestroy() {
        stopQiblaBeepInternal()
        qiblaSensorHandler?.dispose()
        qiblaSensorHandler = null
        super.onDestroy()
    }
}
