package com.rafiqaldarb.app

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.net.wifi.WifiManager
import android.os.Build
import android.os.IBinder
import android.os.PowerManager

/**
 * خدمة أمامية لتلاوة القرآن: تمنع النظام (خصوصًا قيود بطارية MIUI)
 * من قتل عملية التطبيق بعد قفل الشاشة، فتكمل التلاوة شغالة في
 * الخلفية ويفضل التطبيق على نفس الصفحة لما الشاشة تفتح تاني.
 * التشغيل نفسه في Dart عبر just_audio؛ الخدمة دي حماية وإشعار تحكم بس.
 */
class RecitationService : Service() {
    private var wakeLock: PowerManager.WakeLock? = null
    private var wifiLock: WifiManager.WifiLock? = null

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_STOP) {
            // زرار الإيقاف في الإشعار: نبلغ Dart يوقف المشغل، وهو
            // بيوقف الخدمة دي بدوره. ونقفل هنا كمان احتياطيًا.
            sendBroadcast(
                Intent(ACTION_STOP_REQUEST).setPackage(packageName),
            )
            stopSelf()
            return START_NOT_STICKY
        }
        val title = intent?.getStringExtra(EXTRA_TITLE)
            ?: "تلاوة القرآن الكريم"
        val text = intent?.getStringExtra(EXTRA_TEXT) ?: ""
        acquireLocks()
        val notification = buildNotification(title, text)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(
                NOTIFICATION_ID,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK,
            )
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
        return START_NOT_STICKY
    }

    override fun onDestroy() {
        releaseLocks()
        @Suppress("DEPRECATION")
        stopForeground(true)
        super.onDestroy()
    }

    /** قفل إيقاظ جزئي وقفل واي فاي عشان البث ما يقفش والشاشة مقفولة. */
    private fun acquireLocks() {
        if (wakeLock?.isHeld != true) {
            val power = getSystemService(Context.POWER_SERVICE)
                as PowerManager
            wakeLock = power.newWakeLock(
                PowerManager.PARTIAL_WAKE_LOCK,
                "rafiq_al_darb:recitation",
            ).apply {
                setReferenceCounted(false)
                acquire()
            }
        }
        if (wifiLock?.isHeld != true) {
            val wifi = applicationContext
                .getSystemService(Context.WIFI_SERVICE) as WifiManager
            val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                WifiManager.WIFI_MODE_FULL_LOW_LATENCY
            } else {
                @Suppress("DEPRECATION")
                WifiManager.WIFI_MODE_FULL
            }
            wifiLock = wifi.createWifiLock(mode, "rafiq_al_darb:recitation")
                .apply {
                    setReferenceCounted(false)
                    acquire()
                }
        }
    }

    private fun releaseLocks() {
        try {
            if (wakeLock?.isHeld == true) wakeLock?.release()
        } catch (_: Exception) {
            // تجاهل أخطاء تحرير القفل أثناء الإغلاق.
        }
        wakeLock = null
        try {
            if (wifiLock?.isHeld == true) wifiLock?.release()
        } catch (_: Exception) {
            // تجاهل أخطاء تحرير القفل أثناء الإغلاق.
        }
        wifiLock = null
    }

    private fun buildNotification(title: String, text: String): Notification {
        val manager = getSystemService(Context.NOTIFICATION_SERVICE)
            as NotificationManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "تلاوة القرآن",
                NotificationManager.IMPORTANCE_LOW,
            ).apply {
                description = "إشعار التحكم في تلاوة القرآن أثناء التشغيل"
                setShowBadge(false)
            }
            manager.createNotificationChannel(channel)
        }
        // الضغط على الإشعار يرجع لنفس مهمة التطبيق ونفس الصفحة.
        val openIntent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                Intent.FLAG_ACTIVITY_SINGLE_TOP
        }
        val openPending = PendingIntent.getActivity(
            this,
            0,
            openIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val stopIntent = Intent(this, RecitationService::class.java).apply {
            action = ACTION_STOP
        }
        val stopPending = PendingIntent.getService(
            this,
            1,
            stopIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }
        RafiqNotificationStyle.apply(
            builder,
            this,
            title,
            text,
            stopPending,
        )
        return builder
            .setSmallIcon(android.R.drawable.ic_media_play)
            .setContentIntent(openPending)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setCategory(Notification.CATEGORY_SERVICE)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .addAction(
                Notification.Action.Builder(
                    android.R.drawable.ic_media_pause,
                    "إيقاف",
                    stopPending,
                ).build(),
            )
            .build()
    }

    companion object {
        const val ACTION_STOP = "com.rafiqaldarb.app.RECITATION_STOP"
        const val ACTION_STOP_REQUEST =
            "com.rafiqaldarb.app.RECITATION_STOP_REQUEST"
        const val ACTION_PAUSE_REQUEST =
            "com.rafiqaldarb.app.RECITATION_PAUSE_REQUEST"
        const val ACTION_RESUME_REQUEST =
            "com.rafiqaldarb.app.RECITATION_RESUME_REQUEST"
        private const val EXTRA_TITLE = "title"
        private const val EXTRA_TEXT = "text"
        private const val CHANNEL_ID = "quran_recitation"
        private const val NOTIFICATION_ID = 7302

        fun start(context: Context, title: String, text: String) {
            val intent = Intent(context, RecitationService::class.java).apply {
                putExtra(EXTRA_TITLE, title)
                putExtra(EXTRA_TEXT, text)
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
        }

        fun stop(context: Context) {
            context.stopService(Intent(context, RecitationService::class.java))
        }
    }
}
