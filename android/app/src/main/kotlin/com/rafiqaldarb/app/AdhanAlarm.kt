package com.rafiqaldarb.app

import android.app.Activity
import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.graphics.BitmapFactory
import android.graphics.Color
import android.graphics.drawable.GradientDrawable
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.MediaPlayer
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.HandlerThread
import android.os.IBinder
import android.os.PowerManager
import android.view.Gravity
import android.view.ViewGroup
import android.view.WindowManager
import android.view.animation.LinearInterpolator
import android.widget.Button
import android.widget.FrameLayout
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.RemoteViews
import android.widget.TextView
import org.json.JSONArray
import org.json.JSONObject

/**
 * جدولة وتشغيل الأذان الفعلي بمنبهات أندرويد الدقيقة،
 * من غير أي حزمة خارجية. الأحداث تأتي من Dart وتُخزن هنا
 * حتى يعاد جدولتها بعد إعادة تشغيل الهاتف.
 */
object AdhanAlarmStore {
    private const val PREFS = "adhan_alarms"
    private const val KEY_EVENTS = "events_json"
    const val ACTION_FIRE = "com.rafiqaldarb.app.ADHAN_FIRE"
    const val ACTION_STOP = "com.rafiqaldarb.app.ADHAN_STOP"
    const val CHANNEL_ID = "adhan_alerts"
    const val CHANNEL_ID_QUIET = "adhan_alerts_quiet" // شاشة كاملة: بلا مستطيل منبثق

    fun scheduleAll(context: Context, events: List<Map<String, Any?>>) {
        // إلغاء منبهات الجدولة السابقة اللي مش في الجدولة الجديدة،
        // عشان ما تفضلش منبهات قديمة بمواقيت أو إعدادات ملغية.
        val newIds = events.mapNotNull {
            (it["id"] as? Number)?.toInt()
        }.toSet()
        val oldJson = context
            .getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .getString(KEY_EVENTS, null)
        if (oldJson != null) {
            try {
                val oldArray = JSONArray(oldJson)
                val alarmManager = context
                    .getSystemService(Context.ALARM_SERVICE)
                    as AlarmManager
                for (i in 0 until oldArray.length()) {
                    val oldId = oldArray.optJSONObject(i)
                        ?.optInt("id", 0) ?: 0
                    if (oldId != 0 && oldId !in newIds) {
                        val staleIntent = Intent(
                            context,
                            AdhanAlarmReceiver::class.java,
                        ).apply { action = ACTION_FIRE }
                        val stalePending = PendingIntent.getBroadcast(
                            context,
                            oldId,
                            staleIntent,
                            PendingIntent.FLAG_NO_CREATE or
                                PendingIntent.FLAG_IMMUTABLE,
                        )
                        if (stalePending != null) {
                            alarmManager.cancel(stalePending)
                            stalePending.cancel()
                        }
                    }
                }
            } catch (_: Exception) {
                // تجاهل: الجدولة الجديدة هتغطي نفس المعرفات.
            }
        }
        val array = JSONArray()
        for (event in events) {
            val obj = JSONObject()
            for ((key, value) in event) {
                obj.put(key, value ?: JSONObject.NULL)
            }
            array.put(obj)
        }
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .edit()
            .putString(KEY_EVENTS, array.toString())
            .apply()
        scheduleStored(context)
    }

    fun scheduleStored(context: Context) {
        val json = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .getString(KEY_EVENTS, null) ?: return
        val array = try {
            JSONArray(json)
        } catch (_: Exception) {
            return
        }
        val alarmManager =
            context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val now = System.currentTimeMillis()
        val canExact = Build.VERSION.SDK_INT < Build.VERSION_CODES.S ||
            alarmManager.canScheduleExactAlarms()
        for (i in 0 until array.length()) {
            val event = array.optJSONObject(i) ?: continue
            val time = event.optLong("timeMillis", 0L)
            val id = event.optInt("id", 0)
            if (time <= now || id == 0) {
                continue
            }
            val intent = Intent(context, AdhanAlarmReceiver::class.java).apply {
                action = ACTION_FIRE
                putExtra("eventJson", event.toString())
            }
            val pending = PendingIntent.getBroadcast(
                context,
                id,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or
                    PendingIntent.FLAG_IMMUTABLE,
            )
            try {
                if (canExact) {
                    alarmManager.setExactAndAllowWhileIdle(
                        AlarmManager.RTC_WAKEUP,
                        time,
                        pending,
                    )
                } else {
                    // من غير إذن المنبه الدقيق: منبه ساعة، وهو أقوى
                    // بديل ومش بيخضع لتأجيل Doze وMIUI زي المنبه
                    // غير الدقيق اللي كان بيضيع الأذان صامتًا.
                    val showIntent = PendingIntent.getActivity(
                        context,
                        id,
                        Intent(context, MainActivity::class.java),
                        PendingIntent.FLAG_UPDATE_CURRENT or
                            PendingIntent.FLAG_IMMUTABLE,
                    )
                    alarmManager.setAlarmClock(
                        AlarmManager.AlarmClockInfo(time, showIntent),
                        pending,
                    )
                }
            } catch (_: SecurityException) {
                val showIntent = PendingIntent.getActivity(
                    context,
                    id,
                    Intent(context, MainActivity::class.java),
                    PendingIntent.FLAG_UPDATE_CURRENT or
                        PendingIntent.FLAG_IMMUTABLE,
                )
                alarmManager.setAlarmClock(
                    AlarmManager.AlarmClockInfo(time, showIntent),
                    pending,
                )
            }
        }
    }

    /** تنبيه تجريبي بعد دقيقة عشان المستخدم يتأكد بنفسه. */
    fun scheduleTest(context: Context) {
        val event = JSONObject().apply {
            put("id", 739999)
            put("timeMillis", System.currentTimeMillis() + 60_000L)
            put("kind", "reminder")
            put("prayer", "isha")
            put("titleAr", "تنبيه تجريبي من رفيق الدرب")
            put("titleEn", "Rafiq Al Darb test alert")
            put("asset", "assets/reminders/approaching_isha.mp3")
            put("volume", 0.9)
            put("overrideVolume", true)
            put("fullScreen", false)
            put("themeAsset", "assets/adhan_themes/default.jpg")
            put("voiceNameAr", "")
            put("isFajrVoice", false)
        }
        val alarmManager =
            context.getSystemService(Context.ALARM_SERVICE)
                as AlarmManager
        val intent = Intent(context, AdhanAlarmReceiver::class.java)
            .apply {
                action = ACTION_FIRE
                putExtra("eventJson", event.toString())
            }
        val pending = PendingIntent.getBroadcast(
            context,
            739999,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or
                PendingIntent.FLAG_IMMUTABLE,
        )
        val time = event.optLong("timeMillis")
        val canExact = Build.VERSION.SDK_INT < Build.VERSION_CODES.S ||
            alarmManager.canScheduleExactAlarms()
        try {
            if (canExact) {
                alarmManager.setExactAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP,
                    time,
                    pending,
                )
            } else {
                val showIntent = PendingIntent.getActivity(
                    context,
                    739999,
                    Intent(context, MainActivity::class.java),
                    PendingIntent.FLAG_UPDATE_CURRENT or
                        PendingIntent.FLAG_IMMUTABLE,
                )
                alarmManager.setAlarmClock(
                    AlarmManager.AlarmClockInfo(time, showIntent),
                    pending,
                )
            }
        } catch (_: SecurityException) {
            alarmManager.setAndAllowWhileIdle(
                AlarmManager.RTC_WAKEUP,
                time,
                pending,
            )
        }
    }

    fun ensureChannel(context: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            return
        }
        val manager =
            context.getSystemService(Context.NOTIFICATION_SERVICE)
                as NotificationManager
        if (manager.getNotificationChannel(CHANNEL_ID) == null) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "تنبيهات الأذان",
                NotificationManager.IMPORTANCE_HIGH,
            ).apply {
                description = "أذان الصلوات والتذكير قبلها والإقامة"
                setSound(null, null)
                enableVibration(true)
            }
            manager.createNotificationChannel(channel)
        }
        if (manager.getNotificationChannel(CHANNEL_ID_QUIET) == null) {
            // أهمية منخفضة: الإشعار موجود في الستارة بزر الإيقاف
            // بس ما ينطش مستطيل أبيض فوق شاشة عرض الأذان.
            val quiet = NotificationChannel(
                CHANNEL_ID_QUIET,
                "أذان بشاشة كاملة",
                NotificationManager.IMPORTANCE_LOW,
            ).apply {
                description = "إشعار هادئ أثناء عرض شاشة الأذان"
                setSound(null, null)
                enableVibration(false)
            }
            manager.createNotificationChannel(quiet)
        }
    }
}


/**
 * شكل موحد مميز لكل إشعارات التطبيق: خلفية خضراء داكنة
 * بخط كريمي عريض واضح وإطار وزر إيقاف ذهبي، عشان أي إشعار
 * يتعرف فورًا إنه تبع رفيق الدرب، مش مستطيل أبيض بخط رفيع.
 */
object RafiqNotificationStyle {
    val GREEN: Int = 0xFF072B23.toInt()
    val CREAM: Int = 0xFFFFF7E8.toInt()
    val GOLD: Int = 0xFFD6AD65.toInt()

    fun apply(
        builder: Notification.Builder,
        context: Context,
        title: String,
        text: String,
        stopPending: PendingIntent? = null,
    ): Notification.Builder {
        val views = RemoteViews(
            context.packageName,
            R.layout.notification_rafiq,
        ).apply {
            setTextViewText(R.id.notif_title, title)
            setTextViewText(R.id.notif_text, text)
            setViewVisibility(
                R.id.notif_text,
                if (text.isEmpty()) android.view.View.GONE
                else android.view.View.VISIBLE,
            )
            if (stopPending != null) {
                setViewVisibility(
                    R.id.notif_stop,
                    android.view.View.VISIBLE,
                )
                setOnClickPendingIntent(R.id.notif_stop, stopPending)
            } else {
                setViewVisibility(
                    R.id.notif_stop,
                    android.view.View.GONE,
                )
            }
        }
        val bigViews = RemoteViews(
            context.packageName,
            R.layout.notification_rafiq_big,
        ).apply {
            setTextViewText(R.id.notif_title, title)
            setTextViewText(R.id.notif_text, text)
            setViewVisibility(
                R.id.notif_text,
                if (text.isEmpty()) android.view.View.GONE
                else android.view.View.VISIBLE,
            )
            if (stopPending != null) {
                setViewVisibility(
                    R.id.notif_stop,
                    android.view.View.VISIBLE,
                )
                setOnClickPendingIntent(R.id.notif_stop, stopPending)
            } else {
                setViewVisibility(
                    R.id.notif_stop,
                    android.view.View.GONE,
                )
            }
        }
        builder
            .setContentTitle(title)
            .setContentText(text)
            .setSubText("رفيق الدرب")
            .setColor(GREEN)
            .setColorized(true)
            .setCustomContentView(views)
            .setCustomBigContentView(bigViews)
            .setStyle(Notification.DecoratedCustomViewStyle())
        try {
            builder.setLargeIcon(
                BitmapFactory.decodeResource(
                    context.resources,
                    R.mipmap.ic_launcher,
                ),
            )
        } catch (_: Exception) {
            // الأيقونة الكبيرة تجميلية؛ فشلها لا يمنع الإشعار.
        }
        return builder
    }
}

/** مشغل الصوت: أصل رئيسي ثم الدعاء بعده إن وُجد، بزر إيقاف. */
object AdhanPlayer {
    private var player: MediaPlayer? = null
    private var wakeLock: PowerManager.WakeLock? = null
    private var savedStreamVolume: Int? = null
    var startedAtMillis: Long = 0L
        private set
    var durationMillis: Int = 0
        private set
    var currentTitle: String = ""
        private set
    /** موضع الصوت الحالي فعليًا عشان كلمات الأذان تتزامن معاه. */
    val currentPositionMillis: Int
        get() = try {
            player?.currentPosition ?: 0
        } catch (_: Exception) {
            0
        }
    /** الصوت التاني (الدعاء بعد الأذان) شغال: الكلمات تقف على آخر جملة. */
    @Volatile
    var playingSecondAsset: Boolean = false
        private set
    private var screenWakeLock: PowerManager.WakeLock? = null
    private var completion: (() -> Unit)? = null
    /** تنادى لما الأذان يقف من بره (قلب/إشعار) عشان الشاشة تقفل. */
    var onExternalStop: (() -> Unit)? = null
    /** إيقاف الأذان بأزرار الصوت لو المستخدم فعّله. */
    var stopByVolumeEnabled: Boolean = false
        private set
    /** رقم إشعار الصوت الحالي عشان يتشال لما يقف أو يخلص. */
    var currentNotificationId: Int = 730001
    val isPlaying: Boolean get() = player != null
    /** الخدمة الأمامية بدأت فعليًا ونادت startForeground. */
    @Volatile
    var serviceForeground: Boolean = false
    /** طلب إيقاف وصل قبل ما الخدمة تبدأ: تستهلكه عند بدئها. */
    @Volatile
    private var pendingServiceStop: Boolean = false
    /** الصوتيات (إذاعة/تلاوة) اتوقفت مؤقتًا عشان الأذان. */
    @Volatile
    private var recitationPausedForAdhan: Boolean = false

    private fun pauseRecitationForAdhan(context: Context) {
        if (recitationPausedForAdhan) return
        recitationPausedForAdhan = true
        // نبلغ Dart يوقف مشغل الإذاعة/التلاوة مؤقتًا لحد ما
        // الأذان يخلص، بدل ما الصوتين يشتغلوا فوق بعض.
        context.sendBroadcast(
            Intent(RecitationService.ACTION_PAUSE_REQUEST)
                .setPackage(context.packageName),
        )
    }

    private fun resumeRecitationAfterAdhan(context: Context) {
        if (!recitationPausedForAdhan) return
        recitationPausedForAdhan = false
        context.sendBroadcast(
            Intent(RecitationService.ACTION_RESUME_REQUEST)
                .setPackage(context.packageName),
        )
    }

    fun consumePendingServiceStop(): Boolean {
        val pending = pendingServiceStop
        pendingServiceStop = false
        return pending
    }

    private var sensorManager: SensorManager? = null
    private var sensorThread: HandlerThread? = null
    private var flipListener: SensorEventListener? = null
    private var sawFaceUp = false
    private var faceDownSince = 0L

    @Synchronized
    fun play(context: Context, event: JSONObject, onDone: () -> Unit) {
        // ممنوع إيقاف الخدمة هنا: المستقبل لسه بادئها بـ
        // startForegroundService، وإيقافها قبل ما تنادي
        // startForeground بيخلي النظام يقتل العملية كلها
        // (ForegroundServiceDidNotStartInTime) فيموت الصوت
        // وتفضل شاشة العرض من غير صوت وكلماتها واقفة.
        stopInternal(context, stopService = false, resumeRecitation = false)
        pendingServiceStop = false
        durationMillis = 0
        startedAtMillis = 0L
        playingSecondAsset = false
        val asset = event.optString("asset")
        val second = event.optString("secondAsset")
            .takeIf { it.isNotEmpty() && it != "null" }
        val volume = event.optDouble("volume", 0.7).toFloat()
            .coerceIn(0f, 1f)
        currentTitle = event.optString("titleAr")
        stopByVolumeEnabled = event.optBoolean("stopByVolume", false) &&
            event.optString("kind") == "adhan"
        completion = onDone
        if (event.optString("kind") == "adhan") {
            pauseRecitationForAdhan(context)
        } else {
            // صوت تنبيه تاني حل محل أذان كان موقف الصوتيات:
            // ترجع تشتغل بدل ما تفضل واقفة.
            resumeRecitationAfterAdhan(context)
        }
        if (event.optBoolean("stopByFlip", false)) {
            startFlipWatcher(context.applicationContext)
        }

        val power = context.getSystemService(Context.POWER_SERVICE)
            as PowerManager
        if (event.optBoolean("fullScreen", false) &&
            event.optString("kind") == "adhan"
        ) {
            // إيقاظ الشاشة نفسها مع الأذان عشان شاشة العرض
            // تنور فوق القفل، مش تفضل سودة لحد البصمة.
            @Suppress("DEPRECATION")
            screenWakeLock = power.newWakeLock(
                PowerManager.SCREEN_BRIGHT_WAKE_LOCK or
                    PowerManager.ACQUIRE_CAUSES_WAKEUP,
                "rafiqaldarb:adhan-screen",
            ).apply { acquire(15 * 60 * 1000L) }
        }
        wakeLock = power.newWakeLock(
            PowerManager.PARTIAL_WAKE_LOCK,
            "rafiqaldarb:adhan",
        ).apply { acquire(15 * 60 * 1000L) }

        if (event.optBoolean("overrideVolume", true)) {
            val audio = context.getSystemService(Context.AUDIO_SERVICE)
                as AudioManager
            savedStreamVolume =
                audio.getStreamVolume(AudioManager.STREAM_ALARM)
            val max = audio.getStreamMaxVolume(AudioManager.STREAM_ALARM)
            val target = (volume * max).toInt().coerceIn(1, max)
            try {
                audio.setStreamVolume(AudioManager.STREAM_ALARM, target, 0)
            } catch (_: SecurityException) {
                // وضع عدم الإزعاج قد يمنع التغيير.
            }
        }

        // مستوى الصوت يطبق على مجرى المنبه نفسه عشان زراير
        // الهاتف توطي وتعلي الأذان وهو شغال، مش كسب ثابت في المشغل.
        val playerVolume = if (event.optBoolean("overrideVolume", true)) 1f else volume
        playAsset(context, asset, playerVolume) {
            if (second != null) {
                playingSecondAsset = true
                playAsset(context, second, playerVolume) {
                    finish(context, onDone)
                }
            } else {
                finish(context, onDone)
            }
        }
    }

    /**
     * إيقاف الأذان بقلب الهاتف على وجهه: لازم نشوفه الأول مش
     * مقلوب (عشان لو كان مقلوب أصلًا وقت الأذان ما يقفش فورًا)،
     * وبعدين يفضل مقلوب على وجهه لحظة قصيرة فيقف.
     */
    private fun startFlipWatcher(context: Context) {
        stopFlipWatcher()
        sawFaceUp = false
        faceDownSince = 0L
        val manager = context.getSystemService(Context.SENSOR_SERVICE)
            as? SensorManager ?: return
        val sensor = manager.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
            ?: return
        val listener = object : SensorEventListener {
            override fun onSensorChanged(event: SensorEvent) {
                val x = event.values[0]
                val y = event.values[1]
                val z = event.values[2]
                if (z > -2f) {
                    sawFaceUp = true
                    faceDownSince = 0L
                    return
                }
                val faceDown = z < -6.5f &&
                    kotlin.math.abs(x) < 6f && kotlin.math.abs(y) < 6f
                if (!sawFaceUp || !faceDown) {
                    if (!faceDown) faceDownSince = 0L
                    return
                }
                val now = System.currentTimeMillis()
                if (faceDownSince == 0L) {
                    faceDownSince = now
                } else if (now - faceDownSince >= 500L) {
                    stopFlipWatcher()
                    stop(context)
                }
            }

            override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}
        }
        sensorManager = manager
        flipListener = listener
        // خيط مخصص للحساس: أحداثه على الخيط الرئيسي والشاشة
        // مقفولة ممكن تتأخر أو تقف على بعض الهواتف.
        val thread = HandlerThread("adhan-flip").apply { start() }
        sensorThread = thread
        manager.registerListener(
            listener,
            sensor,
            SensorManager.SENSOR_DELAY_NORMAL,
            Handler(thread.looper),
        )
    }

    private fun stopFlipWatcher() {
        try {
            flipListener?.let { sensorManager?.unregisterListener(it) }
        } catch (_: Exception) {
            // تجاهل.
        }
        flipListener = null
        sensorManager = null
        sensorThread?.quitSafely()
        sensorThread = null
    }

    private fun playAsset(
        context: Context,
        asset: String,
        volume: Float,
        onComplete: () -> Unit,
    ) {
        try {
            val fd = context.assets.openFd("flutter_assets/$asset")
            val mediaPlayer = MediaPlayer()
            player = mediaPlayer
            mediaPlayer.setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ALARM)
                    .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                    .build(),
            )
            mediaPlayer.setDataSource(
                fd.fileDescriptor,
                fd.startOffset,
                fd.length,
            )
            fd.close()
            mediaPlayer.setVolume(volume, volume)
            mediaPlayer.setOnCompletionListener {
                it.release()
                if (player === it) {
                    player = null
                }
                onComplete()
            }
            mediaPlayer.setOnErrorListener { mp, _, _ ->
                mp.release()
                if (player === mp) {
                    player = null
                }
                onComplete()
                true
            }
            // تجهيز غير متزامن: prepare() المتزامن على الخيط الرئيسي
            // كان بيجمد الواجهة ويطلع «التطبيق لا يستجيب».
            mediaPlayer.setOnPreparedListener {
                durationMillis = it.duration
                startedAtMillis = System.currentTimeMillis()
                it.start()
            }
            mediaPlayer.prepareAsync()
        } catch (_: Exception) {
            onComplete()
        }
    }

    private fun finish(context: Context, onDone: () -> Unit) {
        stopInternal(context)
        completion = null
        // انتهاء الصوت أو فشله يقفل شاشة العرض كمان، بدل ما
        // تفضل معروضة صامتة وكلماتها واقفة على أول جملة.
        onExternalStop?.invoke()
        onDone()
    }

    @Synchronized
    fun stop(context: Context) {
        stopInternal(context)
        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE)
            as NotificationManager
        manager.cancel(currentNotificationId)
        manager.cancel(AdhanAlarmReceiver.NOTIFICATION_ID)
        onExternalStop?.invoke()
        val done = completion
        completion = null
        done?.invoke()
    }

    private fun stopInternal(
        context: Context,
        stopService: Boolean = true,
        resumeRecitation: Boolean = true,
    ) {
        if (resumeRecitation) {
            // الأذان خلص أو اتوقف: الصوتيات اللي كانت شغالة
            // قبله ترجع تشتغل لوحدها.
            resumeRecitationAfterAdhan(context)
        }
        if (stopService) {
            if (serviceForeground) {
                try {
                    context.stopService(
                        Intent(
                            context,
                            AdhanPlaybackService::class.java,
                        ),
                    )
                } catch (_: Exception) {
                    // تجاهل.
                }
            } else {
                // الخدمة لسه ما بدأتش: إيقافها دلوقتي يقتل
                // العملية، فبنعلم طلب الإيقاف وهي تستهلكه
                // بعد startForeground وتقفل نفسها.
                pendingServiceStop = true
            }
        }
        stopByVolumeEnabled = false
        stopFlipWatcher()
        try {
            player?.stop()
        } catch (_: Exception) {
            // تجاهل.
        }
        player?.release()
        player = null
        savedStreamVolume?.let { saved ->
            val audio = context.getSystemService(Context.AUDIO_SERVICE)
                as AudioManager
            try {
                audio.setStreamVolume(AudioManager.STREAM_ALARM, saved, 0)
            } catch (_: SecurityException) {
                // تجاهل.
            }
        }
        savedStreamVolume = null
        try {
            if (wakeLock?.isHeld == true) {
                wakeLock?.release()
            }
        } catch (_: Exception) {
            // تجاهل.
        }
        wakeLock = null
        try {
            if (screenWakeLock?.isHeld == true) {
                screenWakeLock?.release()
            }
        } catch (_: Exception) {
            // تجاهل.
        }
        screenWakeLock = null
        playingSecondAsset = false
    }
}

/**
 * الصامت أثناء الصلاة: يحفظ وضع الرنين الحالي ويكتم الهاتف
 * (اهتزاز)، ويرجعه زي ما كان بعد الصلاة. لو النظام منع التغيير
 * بسبب وضع عدم الإزعاج، يفشل بهدوء من غير ما يعطل حاجة.
 */
object SilentMode {
    private const val PREFS = "silent_mode"
    private const val KEY_SAVED = "saved_ringer_mode"

    fun apply(context: Context) {
        try {
            val audio = context.getSystemService(Context.AUDIO_SERVICE)
                as AudioManager
            val prefs = context.getSharedPreferences(
                PREFS,
                Context.MODE_PRIVATE,
            )
            if (!prefs.contains(KEY_SAVED)) {
                prefs.edit()
                    .putInt(KEY_SAVED, audio.ringerMode)
                    .apply()
            }
            audio.ringerMode = AudioManager.RINGER_MODE_VIBRATE
        } catch (_: Exception) {
            // عدم الإزعاج قد يمنع تغيير وضع الرنين.
        }
    }

    fun restore(context: Context) {
        try {
            val prefs = context.getSharedPreferences(
                PREFS,
                Context.MODE_PRIVATE,
            )
            if (!prefs.contains(KEY_SAVED)) {
                return
            }
            val saved = prefs.getInt(
                KEY_SAVED,
                AudioManager.RINGER_MODE_NORMAL,
            )
            prefs.edit().remove(KEY_SAVED).apply()
            val audio = context.getSystemService(Context.AUDIO_SERVICE)
                as AudioManager
            audio.ringerMode = saved
        } catch (_: Exception) {
            // تجاهل.
        }
    }
}

class AdhanAlarmReceiver : BroadcastReceiver() {
    companion object {
        const val NOTIFICATION_ID = 730001
    }

    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_MY_PACKAGE_REPLACED,
            -> {
                AdhanAlarmStore.scheduleStored(context)
                return
            }
            AdhanAlarmStore.ACTION_STOP -> {
                AdhanPlayer.stop(context)
                return
            }
        }
        val json = intent.getStringExtra("eventJson") ?: return
        val event = try {
            JSONObject(json)
        } catch (_: Exception) {
            return
        }
        // الصامت أثناء الصلاة: كتم وإرجاع من غير إشعار ولا صوت.
        when (event.optString("kind")) {
            "silent_on" -> {
                SilentMode.apply(context)
                return
            }
            "silent_off" -> {
                SilentMode.restore(context)
                return
            }
        }
        AdhanAlarmStore.ensureChannel(context)
        val notificationId = notificationIdFor(event)
        showNotification(context, event, notificationId)
        if (event.optString("asset").isEmpty()) {
            // تنبيه إشعاري بس من غير صوت: الإشعار يفضل في الستارة.
            return
        }
        // من غير goAsync محجوز طول الأذان: حجز البث دقائق كان
        // بيخلي النظام يعتبر التطبيق لا يستجيب. الصوت شغال
        // بقفل إيقاظ وشاشة العرض/الإشعار ماسكين العملية.
        AdhanPlayer.currentNotificationId = notificationId
        // الخدمة الأمامية هي صاحبة التشغيل: تنادي
        // startForeground الأول وبعدين تشغل الصوت، فما فيش
        // سباق بين بدء الخدمة وإيقافها يقتل العملية والصوت.
        try {
            val serviceIntent = Intent(
                context,
                AdhanPlaybackService::class.java,
            ).apply {
                putExtra("eventJson", event.toString())
                putExtra("notificationId", notificationId)
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(serviceIntent)
            } else {
                context.startService(serviceIntent)
            }
        } catch (_: Exception) {
            // النظام منع الخدمة: الصوت يشتغل مباشرة من غيرها.
            AdhanPlayer.play(context, event) {
                val manager = context.getSystemService(
                    Context.NOTIFICATION_SERVICE,
                ) as NotificationManager
                manager.cancel(notificationId)
            }
        }
    }

    /** رقم إشعار الحدث: الأذان وتذكيره وإقامته برقم ثابت،
     *  وتنبيهات الإعدادات العامة لكل واحدة رقمها. نفس الرقم
     *  بيتلغي لما الصوت يخلص أو المستخدم يدوس إيقاف. */
    private fun notificationIdFor(event: JSONObject): Int {
        return if (event.optString("kind") == "adhan" ||
            event.optString("kind") == "reminder" ||
            event.optString("kind") == "iqama"
        ) {
            NOTIFICATION_ID
        } else {
            NOTIFICATION_ID + 100 + (event.optInt("id", 0) % 1000)
        }
    }

    private fun showNotification(
        context: Context,
        event: JSONObject,
        notificationId: Int,
    ) {
        val title = event.optString("titleAr", "الأذان")
        val stopIntent = Intent(context, AdhanAlarmReceiver::class.java)
            .apply { action = AdhanAlarmStore.ACTION_STOP }
        val stopPending = PendingIntent.getBroadcast(
            context,
            NOTIFICATION_ID + 1,
            stopIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val fullScreenAdhan = event.optBoolean("fullScreen", false) &&
            event.optString("kind") == "adhan"
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            // قناة عالية الأهمية شرط لعمل نية ملء الشاشة والهاتف
            // مقفل؛ القناة الهادية كانت بتمنع عرض الأذان كله.
            Notification.Builder(context, AdhanAlarmStore.CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(context)
        }
        builder
            .setSmallIcon(android.R.drawable.ic_lock_idle_alarm)
            .setCategory(Notification.CATEGORY_ALARM)
            .setPriority(Notification.PRIORITY_MAX)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            // الثبات للأذان بس؛ تنبيهات الأذكار وغيرها يقدر
            // المستخدم يزيحها، وبتتشال لوحدها لما الصوت يخلص.
            // الثبات للأذان والصلاة على النبي: إشعارها يفضل قدام
            // المستخدم بزرار إيقافه لحد ما الصوت يخلص أو يوقفه،
            // فما يختفيش والصوت يفضل شغال من غير ما يعرف يوقفه.
            .setOngoing(
                (event.optString("kind") == "adhan" ||
                    event.optString("kind") == "salawat") &&
                    event.optString("asset").isNotEmpty(),
            )
            .setAutoCancel(
                event.optString("kind") != "adhan" &&
                    event.optString("kind") != "salawat",
            )
        if (event.optString("asset").isNotEmpty()) {
            // إزاحة الإشعار توقف الصوت كمان، مش تخفي الإشعار بس.
            builder.setDeleteIntent(stopPending)
            builder.addAction(
                Notification.Action.Builder(
                    android.R.drawable.ic_media_pause,
                    "إيقاف",
                    stopPending,
                ).build(),
            )
        }

        RafiqNotificationStyle.apply(
            builder,
            context,
            title,
            event.optString("bodyAr").ifEmpty {
                event.optString("voiceNameAr")
            },
            if (event.optString("asset").isNotEmpty()) stopPending
            else null,
        )
        if (event.optBoolean("fullScreen", false) &&
            event.optString("kind") == "adhan"
        ) {
            val sceneIntent = Intent(context, AdhanSceneActivity::class.java)
                .apply {
                    flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                        Intent.FLAG_ACTIVITY_CLEAR_TOP
                    putExtra("eventJson", event.toString())
                }
            val scenePending = PendingIntent.getActivity(
                context,
                NOTIFICATION_ID + 2,
                sceneIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or
                    PendingIntent.FLAG_IMMUTABLE,
            )
            builder.setFullScreenIntent(scenePending, true)
            builder.setContentIntent(scenePending)
            // الشاشة الكاملة تفتح فورًا حتى لو الهاتف مفتوحًا على تطبيق آخر.
            try {
                context.startActivity(sceneIntent)
            } catch (_: Exception) {
                // الإشعار بملء الشاشة يكفي إن منع النظام الفتح المباشر.
            }
        }

        if (!fullScreenAdhan) {
            val openIntent = Intent(context, MainActivity::class.java)
                .apply {
                    flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                        Intent.FLAG_ACTIVITY_CLEAR_TOP
                }
            val openPending = PendingIntent.getActivity(
                context,
                NOTIFICATION_ID + 3,
                openIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or
                    PendingIntent.FLAG_IMMUTABLE,
            )
            builder.setContentIntent(openPending)
            // عرض شاشة الأذكار أثناء التنبيه: الإشعار يفتح التطبيق
            // بملء الشاشة لو المستخدم مفعّل الاختيار.
            if (event.optBoolean("fullScreen", false)) {
                builder.setFullScreenIntent(openPending, true)
            }
        }
        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE)
            as NotificationManager
        try {
            manager.notify(notificationId, builder.build())
        } catch (_: SecurityException) {
            // من غير إذن إشعارات يشتغل الصوت وحده.
        }
    }
}

/** شاشة عرض الأذان الكاملة بمظهر الفرض المختار وكلمات متزامنة. */
class AdhanSceneActivity : Activity() {
    private var phraseView: TextView? = null
    private var running = true

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(true)
            setTurnScreenOn(true)
        }
        // الأعلام كمان مع الطرق الحديثة: بعض واجهات الشركات
        // (MIUI) بتتجاهل واحدة منهم، فالاتنين مع بعض أضمن
        // لظهور العرض فوق شاشة القفل من غير بصمة.
        @Suppress("DEPRECATION")
        window.addFlags(
            WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON or
                WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON,
        )
        // زراير الصوت توطي وتعلي مجرى المنبه اللي الأذان شغال عليه.
        volumeControlStream = AudioManager.STREAM_ALARM

        val event = try {
            JSONObject(intent.getStringExtra("eventJson") ?: "{}")
        } catch (_: Exception) {
            JSONObject()
        }

        val root = FrameLayout(this)
        val image = ImageView(this).apply {
            scaleType = ImageView.ScaleType.CENTER_CROP
            layoutParams = FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT,
            )
        }
        try {
            val stream = assets.open(
                "flutter_assets/" + event.optString(
                    "themeAsset",
                    "assets/adhan_themes/default.jpg",
                ),
            )
            // فك مصغر للصورة عشان ما تجمدش الشاشة وهي بتفتح.
            val options = BitmapFactory.Options().apply {
                inSampleSize = 2
            }
            image.setImageBitmap(
                BitmapFactory.decodeStream(stream, null, options),
            )
            stream.close()
        } catch (_: Exception) {
            root.setBackgroundColor(Color.rgb(10, 40, 32))
        }
        root.addView(image)
        // حركة محسوسة رايحة جاية على الصورة الطبيعية طول
        // الأذان: تقريب واضح وانزلاق، وبعدين رجوع، وهكذا.
        image.scaleX = 1.14f
        image.scaleY = 1.14f
        fun kenBurns(forward: Boolean) {
            if (!running) return
            image.animate()
                .scaleX(if (forward) 1.38f else 1.14f)
                .scaleY(if (forward) 1.38f else 1.14f)
                .translationX(if (forward) -72f else 72f)
                .translationY(if (forward) 28f else -28f)
                .setDuration(16000)
                .setInterpolator(LinearInterpolator())
                .withEndAction { kenBurns(!forward) }
                .start()
        }
        kenBurns(true)

        val column = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER_HORIZONTAL
            setPadding(48, 96, 48, 72)
            layoutParams = FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT,
            )
        }
        val title = TextView(this).apply {
            text = event.optString("titleAr", "الأذان")
            textSize = 30f
            setTextColor(Color.rgb(217, 180, 91))
            gravity = Gravity.CENTER
            setShadowLayer(18f, 0f, 3f, Color.BLACK)
        }
        phraseView = TextView(this).apply {
            text = "الله أكبر\nالله أكبر"
            textSize = 44f
            setTextColor(Color.WHITE)
            gravity = Gravity.CENTER
            setShadowLayer(24f, 0f, 4f, Color.BLACK)
            layoutParams = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                0,
                1f,
            ).apply { gravity = Gravity.CENTER }
        }
        val voice = TextView(this).apply {
            text = event.optString("voiceNameAr")
            textSize = 16f
            setTextColor(Color.WHITE)
            gravity = Gravity.CENTER
            setShadowLayer(14f, 0f, 2f, Color.BLACK)
        }
        val stop = Button(this).apply {
            text = "إيقاف"
            textSize = 15f
            setTextColor(Color.WHITE)
            isAllCaps = false
            background = GradientDrawable().apply {
                cornerRadius = 48f
                setColor(Color.argb(110, 0, 0, 0))
                setStroke(2, Color.argb(160, 217, 180, 91))
            }
            setPadding(56, 14, 56, 14)
            layoutParams = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.WRAP_CONTENT,
                ViewGroup.LayoutParams.WRAP_CONTENT,
            ).apply {
                gravity = Gravity.CENTER_HORIZONTAL
                topMargin = 20
            }
            setOnClickListener {
                AdhanPlayer.stop(this@AdhanSceneActivity)
                finish()
            }
        }
        // قلب الهاتف أو الإيقاف من الإشعار يقفل شاشة العرض كمان.
        AdhanPlayer.onExternalStop = { runOnUiThread { finish() } }
        column.addView(title)
        column.addView(phraseView)
        column.addView(voice)
        column.addView(stop)
        root.addView(column)
        setContentView(root)

        // لو العملية ماتت أو فتح الشاشة اتأخر لحد البصمة،
        // شاشة العرض ممكن تظهر والصوت مش شغال. لو الحدث
        // لسه قريب والصوت واقف، نبدأه من الخدمة عشان العرض
        // ما يفضلش صامت وكلماته واقفة.
        if (savedInstanceState == null &&
            event.optString("kind") == "adhan" &&
            event.optString("asset").isNotEmpty() &&
            !AdhanPlayer.isPlaying
        ) {
            val eventTime = event.optLong("timeMillis", 0L)
            val age = System.currentTimeMillis() - eventTime
            if (eventTime > 0 && age in -60_000L..600_000L) {
                try {
                    val serviceIntent = Intent(
                        this,
                        AdhanPlaybackService::class.java,
                    ).apply {
                        putExtra("eventJson", event.toString())
                        putExtra(
                            "notificationId",
                            AdhanPlayer.currentNotificationId,
                        )
                    }
                    if (Build.VERSION.SDK_INT >=
                        Build.VERSION_CODES.O
                    ) {
                        startForegroundService(serviceIntent)
                    } else {
                        startService(serviceIntent)
                    }
                } catch (_: Exception) {
                    // تجاهل: العرض يكمل من غير إعادة تشغيل.
                }
            }
        }

        val isFajrVoice = event.optBoolean("isFajrVoice", false)
        val phrases = mutableListOf(
            "الله أكبر\nالله أكبر",
            "الله أكبر\nالله أكبر",
            "أشهد أن لا إله إلا الله",
            "أشهد أن لا إله إلا الله",
            "أشهد أن محمدًا رسول الله",
            "أشهد أن محمدًا رسول الله",
            "حي على الصلاة",
            "حي على الصلاة",
            "حي على الفلاح",
            "حي على الفلاح",
        )
        if (isFajrVoice) {
            phrases.add("الصلاة خير من النوم")
            phrases.add("الصلاة خير من النوم")
        }
        phrases.add("الله أكبر\nالله أكبر")
        phrases.add("لا إله إلا الله")

        // أوزان مدة كل جملة تقريبًا، عشان الكلمات تمشي مع
        // صوت المؤذن جملة جملة مش بتقسيم متساوٍ يسبق أو يتأخر.
        val weights = mutableListOf(
            2.0, 2.0, 2.3, 2.3, 2.5, 2.5, 1.9, 1.9, 1.9, 1.9,
        )
        if (isFajrVoice) {
            weights.add(2.3)
            weights.add(2.3)
        }
        weights.add(2.0)
        weights.add(1.7)
        val totalWeight = weights.sum()
        val boundaries = DoubleArray(weights.size)
        var acc = 0.0
        for (i in weights.indices) {
            acc += weights[i]
            boundaries[i] = acc / totalWeight
        }

        val sceneCreatedAt = System.currentTimeMillis()
        var shownIndex = -1
        Thread {
            while (running) {
                val index = if (AdhanPlayer.playingSecondAsset) {
                    phrases.size - 1
                } else {
                    // التزامن بموضع الصوت الفعلي من المشغل؛ ولو
                    // لسه ما بدأش، تقدير مؤقت من وقت فتح الشاشة
                    // بدل الوقوف على «الله أكبر» طول العرض.
                    val duration = AdhanPlayer.durationMillis
                        .takeIf { it > 0 } ?: 240_000
                    val position = AdhanPlayer.currentPositionMillis
                        .takeIf { it > 0 }
                        ?: (System.currentTimeMillis() - sceneCreatedAt)
                            .toInt()
                    val fraction = (position.toDouble() / duration)
                        .coerceIn(0.0, 0.999)
                    boundaries.indexOfFirst { fraction < it }
                        .takeIf { it >= 0 } ?: (phrases.size - 1)
                }
                if (index != shownIndex) {
                    shownIndex = index
                    runOnUiThread {
                        val view = phraseView ?: return@runOnUiThread
                        view.text = phrases[index]
                        view.alpha = 0f
                        view.translationY = 36f
                        view.animate()
                            .alpha(1f)
                            .translationY(0f)
                            .setDuration(650)
                            .start()
                    }
                }
                try {
                    Thread.sleep(300)
                } catch (_: InterruptedException) {
                    break
                }
            }
        }.start()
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

    override fun onDestroy() {
        running = false
        AdhanPlayer.onExternalStop = null
        super.onDestroy()
    }
}

/** خدمة أمامية طول تشغيل صوت الأذان والتنبيهات. */
class AdhanPlaybackService : Service() {
    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(
        intent: Intent?,
        flags: Int,
        startId: Int,
    ): Int {
        AdhanAlarmStore.ensureChannel(this)
        val event = try {
            JSONObject(intent?.getStringExtra("eventJson") ?: "{}")
        } catch (_: Exception) {
            JSONObject()
        }
        val notificationId = intent?.getIntExtra(
            "notificationId",
            AdhanAlarmReceiver.NOTIFICATION_ID,
        ) ?: AdhanAlarmReceiver.NOTIFICATION_ID
        val stopIntent = Intent(this, AdhanAlarmReceiver::class.java)
            .apply { action = AdhanAlarmStore.ACTION_STOP }
        val stopPending = PendingIntent.getBroadcast(
            this,
            AdhanAlarmReceiver.NOTIFICATION_ID + 1,
            stopIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or
                PendingIntent.FLAG_IMMUTABLE,
        )
        val builder = Notification.Builder(
            this,
            AdhanAlarmStore.CHANNEL_ID,
        )
            .setSmallIcon(android.R.drawable.ic_lock_idle_alarm)
            .setCategory(Notification.CATEGORY_ALARM)
            .setPriority(Notification.PRIORITY_MAX)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setOngoing(true)
            .addAction(
                Notification.Action.Builder(
                    android.R.drawable.ic_media_pause,
                    "إيقاف",
                    stopPending,
                ).build(),
            )
        RafiqNotificationStyle.apply(
            builder,
            this,
            event.optString("titleAr", "الأذان"),
            event.optString("bodyAr").ifEmpty {
                event.optString("voiceNameAr")
            },
            stopPending,
        )
        if (event.optBoolean("fullScreen", false) &&
            event.optString("kind") == "adhan"
        ) {
            val sceneIntent = Intent(
                this,
                AdhanSceneActivity::class.java,
            ).apply {
                addFlags(
                    Intent.FLAG_ACTIVITY_NEW_TASK or
                        Intent.FLAG_ACTIVITY_CLEAR_TOP,
                )
                putExtra("eventJson", event.toString())
            }
            val scenePending = PendingIntent.getActivity(
                this,
                AdhanAlarmReceiver.NOTIFICATION_ID + 2,
                sceneIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or
                    PendingIntent.FLAG_IMMUTABLE,
            )
            builder.setFullScreenIntent(scenePending, true)
            builder.setContentIntent(scenePending)
        }
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                startForeground(
                    notificationId,
                    builder.build(),
                    android.content.pm.ServiceInfo
                        .FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK,
                )
            } else {
                startForeground(notificationId, builder.build())
            }
        } catch (_: Exception) {
            stopSelf()
            return START_NOT_STICKY
        }
        AdhanPlayer.serviceForeground = true
        AdhanPlayer.currentNotificationId = notificationId
        if (AdhanPlayer.consumePendingServiceStop()) {
            // إيقاف وصل قبل ما الخدمة تبدأ: نقفل من غير تشغيل.
            stopSelf()
            return START_NOT_STICKY
        }
        // التشغيل بعد startForeground مباشرة، والخدمة تقفل
        // نفسها لما الصوت يخلص أو يفشل.
        AdhanPlayer.play(this, event) {
            val manager = getSystemService(
                Context.NOTIFICATION_SERVICE,
            ) as NotificationManager
            manager.cancel(notificationId)
            stopSelf()
        }
        if (event.optBoolean("fullScreen", false) &&
            event.optString("kind") == "adhan"
        ) {
            // فتح مباشر لشاشة العرض من الخدمة الأمامية كمان،
            // فوق نية ملء الشاشة في الإشعار: بعض الهواتف
            // (MIUI) بتأجل نية الإشعار لحد فتح القفل بالبصمة،
            // والفتح المباشر مع إيقاظ الشاشة بيظهرها فوق القفل.
            try {
                startActivity(
                    Intent(this, AdhanSceneActivity::class.java).apply {
                        addFlags(
                            Intent.FLAG_ACTIVITY_NEW_TASK or
                                Intent.FLAG_ACTIVITY_CLEAR_TOP,
                        )
                        putExtra("eventJson", event.toString())
                    },
                )
            } catch (_: Exception) {
                // نية ملء الشاشة في الإشعار هي البديل.
            }
        }
        return START_NOT_STICKY
    }

    override fun onDestroy() {
        AdhanPlayer.serviceForeground = false
        super.onDestroy()
    }
}
