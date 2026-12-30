package com.rafiqaldarb.app

import android.Manifest
import android.app.AlarmManager
import android.app.NotificationManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import android.content.ActivityNotFoundException
import android.media.AudioManager
import android.media.ToneGenerator
import android.os.Handler
import android.os.Looper
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "rafiq_al_darb/native"
    private val qiblaSensorChannelName = "rafiq_al_darb/qibla_sensors"
    private val adhanChannelName = "rafiq_al_darb/adhan_alarm"
    private val recitationChannelName = "rafiq_al_darb/recitation"
    private var qiblaSensorHandler: QiblaSensorHandler? = null
    private var recitationChannel: MethodChannel? = null
    private var recitationStopReceiver: BroadcastReceiver? = null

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
                    "tasbihVibrate" -> {
                        result.success(
                            vibrateTasbih(
                                call.argument<Boolean>("goal") ?: false,
                            ),
                        )
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, adhanChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "scheduleAdhanAlarms" -> {
                        @Suppress("UNCHECKED_CAST")
                        val events = call.arguments as? List<Map<String, Any?>>
                            ?: emptyList()
                        AdhanAlarmStore.scheduleAll(this, events)
                        result.success(null)
                    }
                    "requestAdhanPermissions" ->
                        result.success(checkAdhanPermissions())
                    "checkAdhanPermissions" ->
                        result.success(checkAdhanPermissions())
                    "openAdhanPermissionSetting" -> {
                        openAdhanPermissionSetting(
                            call.argument<String>("step") ?: "",
                        )
                        result.success(null)
                    }
                    "stopScheduledPlayback" -> {
                        // إيقاف صوت تنبيه مجدول شغال (الصلاة على
                        // النبي) من جوه التطبيق، مش من الإشعار بس.
                        AdhanPlayer.stop(this)
                        result.success(null)
                    }
                    "scheduleTestAdhan" -> {
                        AdhanAlarmStore.scheduleTest(this)
                        result.success(null)
                    }
                    "setPersistentNotification" -> {
                        setPersistentNotification(
                            call.argument<Boolean>("enabled") ?: false,
                            call.argument<String>("title") ?: "",
                            call.argument<Number>("whenMillis")?.toLong() ?: 0L,
                        )
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }

        // خدمة التلاوة الأمامية: التشغيل يكمل والشاشة مقفولة،
        // وزرار إيقاف الإشعار يوصل لـ Dart يوقف المشغل.
        val recitationChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            recitationChannelName,
        )
        this.recitationChannel = recitationChannel
        recitationChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "startRecitationService" -> {
                    RecitationService.start(
                        this,
                        call.argument<String>("title")
                            ?: "تلاوة القرآن الكريم",
                        call.argument<String>("text") ?: "",
                    )
                    result.success(null)
                }
                "stopRecitationService" -> {
                    RecitationService.stop(this)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
        if (recitationStopReceiver == null) {
            val receiver = object : BroadcastReceiver() {
                override fun onReceive(context: Context, intent: Intent) {
                    // إيقاف الإشعار، وإيقاف الصوتيات مؤقتًا وقت
                    // الأذان واستئنافها بعده، كلها توصل لـ Dart.
                    val method = when (intent.action) {
                        RecitationService.ACTION_PAUSE_REQUEST ->
                            "pauseForAdhan"
                        RecitationService.ACTION_RESUME_REQUEST ->
                            "resumeAfterAdhan"
                        else -> "stopRequested"
                    }
                    recitationChannel.invokeMethod(method, null)
                }
            }
            recitationStopReceiver = receiver
            val filter = IntentFilter(
                RecitationService.ACTION_STOP_REQUEST,
            ).apply {
                addAction(RecitationService.ACTION_PAUSE_REQUEST)
                addAction(RecitationService.ACTION_RESUME_REQUEST)
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                registerReceiver(receiver, filter, Context.RECEIVER_NOT_EXPORTED)
            } else {
                @Suppress("UnspecifiedRegisterReceiverFlag")
                registerReceiver(receiver, filter)
            }
        }
    }

    /**
     * اهتزاز التسبيح الأصلي بأقصى قوة متاحة على الجهاز:
     * تكة واحدة واضحة مع كل دوسة، وثلاث نبضات أطول عند إكمال الهدف.
     */
    private fun vibrateTasbih(goal: Boolean): Boolean {
        val vibrator = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val manager = getSystemService(Context.VIBRATOR_MANAGER_SERVICE)
                as? VibratorManager
            manager?.defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
        } ?: return false
        if (!vibrator.hasVibrator()) return false

        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val effect = if (goal) {
                    VibrationEffect.createWaveform(
                        longArrayOf(0L, 220L, 100L, 220L, 100L, 360L),
                        intArrayOf(0, 255, 0, 255, 0, 255),
                        -1,
                    )
                } else {
                    VibrationEffect.createOneShot(90L, 255)
                }
                vibrator.vibrate(effect)
            } else if (goal) {
                @Suppress("DEPRECATION")
                vibrator.vibrate(
                    longArrayOf(0L, 220L, 100L, 220L, 100L, 360L),
                    -1,
                )
            } else {
                @Suppress("DEPRECATION")
                vibrator.vibrate(90L)
            }
            true
        } catch (_: Exception) {
            false
        }
    }

    /** حالة أذونات الأذان من غير فتح أي صفحة إعدادات تلقائيًا. */
    private fun checkAdhanPermissions(): Map<String, Boolean> {
        var notifications = true
        if (Build.VERSION.SDK_INT >= 33) {
            notifications = checkSelfPermission(
                Manifest.permission.POST_NOTIFICATIONS,
            ) == PackageManager.PERMISSION_GRANTED
        }
        val notificationManager =
            getSystemService(Context.NOTIFICATION_SERVICE)
                as NotificationManager
        notifications = notifications &&
            notificationManager.areNotificationsEnabled()
        val alarmManager =
            getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val exact = Build.VERSION.SDK_INT < Build.VERSION_CODES.S ||
            alarmManager.canScheduleExactAlarms()
        var fullScreen = true
        if (Build.VERSION.SDK_INT >= 34) {
            fullScreen = notificationManager.canUseFullScreenIntent()
        }
        val power = getSystemService(Context.POWER_SERVICE)
            as android.os.PowerManager
        val battery = power.isIgnoringBatteryOptimizations(packageName)
        return mapOf(
            "notifications" to notifications,
            "exactAlarm" to exact,
            "fullScreen" to fullScreen,
            "battery" to battery,
        )
    }

    /** يفتح مكان خطوة إذن واحدة في إعدادات النظام. */
    private fun openAdhanPermissionSetting(step: String) {
        try {
            when (step) {
                "notifications" -> {
                    if (Build.VERSION.SDK_INT >= 33 &&
                        checkSelfPermission(
                            Manifest.permission.POST_NOTIFICATIONS,
                        ) != PackageManager.PERMISSION_GRANTED
                    ) {
                        requestPermissions(
                            arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                            7301,
                        )
                    } else {
                        startActivity(
                            Intent(
                                Settings.ACTION_APP_NOTIFICATION_SETTINGS,
                            ).putExtra(
                                Settings.EXTRA_APP_PACKAGE,
                                packageName,
                            ),
                        )
                    }
                }
                "notificationDisplay" -> {
                    // صفحة إشعارات التطبيق في الهاتف: منها تتفعل
                    // الإشعارات المنبثقة وعرضها على شاشة القفل.
                    startActivity(
                        Intent(
                            Settings.ACTION_APP_NOTIFICATION_SETTINGS,
                        ).putExtra(
                            Settings.EXTRA_APP_PACKAGE,
                            packageName,
                        ),
                    )
                }
                "exactAlarm" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                        startActivity(
                            Intent(
                                Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM,
                                Uri.parse("package:$packageName"),
                            ),
                        )
                    }
                }
                "fullScreen" -> {
                    if (Build.VERSION.SDK_INT >= 34) {
                        startActivity(
                            Intent(
                                Settings
                                    .ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT,
                                Uri.parse("package:$packageName"),
                            ),
                        )
                    }
                }
                "battery" -> {
                    startActivity(
                        Intent(
                            Settings
                                .ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS,
                            Uri.parse("package:$packageName"),
                        ),
                    )
                }
                "lockScreenDisplay", "backgroundPopup" -> {
                    // إذن MIUI الخاص: «العرض على شاشة القفل»
                    // و«عرض النوافذ المنبثقة أثناء العمل في
                    // الخلفية» من صفحة أذونات التطبيق؛ من غيرهم
                    // شاشة عرض الأذان ما تظهرش فوق القفل ولو
                    // كل أذونات أندرويد مفعلة.
                    val miui = Intent().apply {
                        setClassName(
                            "com.miui.securitycenter",
                            "com.miui.permcenter.permissions" +
                                ".PermissionsEditorActivity",
                        )
                        putExtra("extra_pkgname", packageName)
                    }
                    try {
                        startActivity(miui)
                    } catch (_: Exception) {
                        startActivity(
                            Intent(
                                Settings
                                    .ACTION_APPLICATION_DETAILS_SETTINGS,
                                Uri.parse("package:$packageName"),
                            ),
                        )
                    }
                }
                "autostart" -> {
                    val miui = Intent().apply {
                        setClassName(
                            "com.miui.securitycenter",
                            "com.miui.permcenter.autostart" +
                                ".AutoStartManagementActivity",
                        )
                    }
                    try {
                        startActivity(miui)
                    } catch (_: Exception) {
                        startActivity(
                            Intent(
                                Settings
                                    .ACTION_APPLICATION_DETAILS_SETTINGS,
                                Uri.parse("package:$packageName"),
                            ),
                        )
                    }
                }
            }
        } catch (_: Exception) {
            // لو صفحة الإعدادات مش متاحة على الجهاز، لا تعطيل.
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

    override fun dispatchKeyEvent(event: android.view.KeyEvent): Boolean {
        if ((event.keyCode == android.view.KeyEvent.KEYCODE_VOLUME_UP ||
                event.keyCode == android.view.KeyEvent.KEYCODE_VOLUME_DOWN) &&
            event.action == android.view.KeyEvent.ACTION_DOWN &&
            AdhanPlayer.stopByVolumeEnabled && AdhanPlayer.isPlaying
        ) {
            AdhanPlayer.stop(this)
            return true
        }
        return super.dispatchKeyEvent(event)
    }

    /** الإشعار الدائم بالصلاة القادمة وعدها التنازلي. */
    private fun setPersistentNotification(
        enabled: Boolean,
        title: String,
        whenMillis: Long,
    ) {
        val manager = getSystemService(NOTIFICATION_SERVICE)
            as android.app.NotificationManager
        if (!enabled || whenMillis <= System.currentTimeMillis()) {
            manager.cancel(PERSISTENT_NOTIFICATION_ID)
            return
        }
        if (android.os.Build.VERSION.SDK_INT >=
            android.os.Build.VERSION_CODES.O
        ) {
            manager.createNotificationChannel(
                android.app.NotificationChannel(
                    "persistent_prayer",
                    "الإشعار الدائم",
                    android.app.NotificationManager.IMPORTANCE_LOW,
                ),
            )
        }
        val launch = android.content.Intent(
            this,
            MainActivity::class.java,
        ).apply {
            flags = android.content.Intent.FLAG_ACTIVITY_SINGLE_TOP
        }
        val pending = android.app.PendingIntent.getActivity(
            this,
            PERSISTENT_NOTIFICATION_ID,
            launch,
            android.app.PendingIntent.FLAG_UPDATE_CURRENT or
                android.app.PendingIntent.FLAG_IMMUTABLE,
        )
        val builder = if (android.os.Build.VERSION.SDK_INT >=
            android.os.Build.VERSION_CODES.O
        ) {
            android.app.Notification.Builder(this, "persistent_prayer")
        } else {
            @Suppress("DEPRECATION")
            android.app.Notification.Builder(this)
        }
        builder
            .setSmallIcon(android.R.drawable.ic_lock_idle_alarm)
            .setContentTitle(title)
            .setContentText("رفيق الدرب")
            .setSubText("رفيق الدرب")
            .setColor(RafiqNotificationStyle.GREEN)
            .setColorized(true)
            .setOngoing(true)
            .setAutoCancel(false)
            .setShowWhen(true)
            .setWhen(whenMillis)
            .setUsesChronometer(true)
            .setChronometerCountDown(true)
            .setContentIntent(pending)
        try {
            builder.setLargeIcon(
                android.graphics.BitmapFactory.decodeResource(
                    resources,
                    R.mipmap.ic_launcher,
                ),
            )
        } catch (_: Exception) {
            // الأيقونة الكبيرة تجميلية؛ فشلها لا يمنع الإشعار.
        }
        try {
            manager.notify(PERSISTENT_NOTIFICATION_ID, builder.build())
        } catch (_: SecurityException) {
            // إذن الإشعارات مش ممنوح.
        }
    }

    companion object {
        private const val PERSISTENT_NOTIFICATION_ID = 730100
    }

    override fun onPause() {
        stopQiblaBeepInternal()
        super.onPause()
    }

    override fun onDestroy() {
        recitationStopReceiver?.let {
            try {
                unregisterReceiver(it)
            } catch (_: Exception) {
                // تجاهل لو المستقبل مش مسجل أصلًا.
            }
        }
        recitationStopReceiver = null
        recitationChannel = null
        stopQiblaBeepInternal()
        qiblaSensorHandler?.dispose()
        qiblaSensorHandler = null
        super.onDestroy()
    }
}
