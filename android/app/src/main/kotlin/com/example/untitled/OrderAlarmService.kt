package com.example.untitled

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.net.Uri
import android.os.Build
import android.os.IBinder
import android.os.PowerManager
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import android.util.Log
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import java.util.Collections

class OrderAlarmService : Service() {

    private var mediaPlayer: MediaPlayer? = null
    private var wakeLock: PowerManager.WakeLock? = null
    private var isVibrating: Boolean = false

    override fun onCreate() {
        super.onCreate()
        ensureForegroundChannel(applicationContext)
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val action = intent?.action ?: ACTION_START

        if (action == ACTION_STOP) {
            isRinging = false
            activeOrderIds.clear()
            stopAudioAndVibration()
            releaseWakeLock()
            stopForegroundCompat()
            stopSelf()
            return START_NOT_STICKY
        }

        val incomingOrderId = intent?.getStringExtra(EXTRA_ORDER_ID)?.trim()
        if (!incomingOrderId.isNullOrEmpty()) {
            activeOrderIds.add(incomingOrderId)
        }
        val incomingTitle = intent?.getStringExtra(EXTRA_TITLE)?.trim()
        if (!incomingTitle.isNullOrEmpty()) {
            latestTitle = incomingTitle
        }
        val incomingBody = intent?.getStringExtra(EXTRA_BODY)?.trim()
        if (!incomingBody.isNullOrEmpty()) {
            latestBody = incomingBody
        }

        isRinging = true
        val notification = buildForegroundNotification(applicationContext, latestTitle, latestBody)
        startForegroundCompat(notification)

        acquireWakeLock()
        startAudioLoop()
        startVibrationLoop()

        return START_STICKY
    }

    override fun onTaskRemoved(rootIntent: Intent?) {
        // Intentionally do NOT stop the alarm when swiped from recents;
        // keep ringing in background until an order is Accepted or Rejected.
        super.onTaskRemoved(rootIntent)
    }

    override fun onDestroy() {
        isRinging = false
        stopAudioAndVibration()
        releaseWakeLock()
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    private fun startForegroundCompat(notification: Notification) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(
                NOTIFICATION_ID,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK
            )
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
    }

    private fun stopForegroundCompat() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            stopForeground(STOP_FOREGROUND_REMOVE)
        } else {
            @Suppress("DEPRECATION")
            stopForeground(true)
        }
    }

    private fun acquireWakeLock() {
        try {
            if (wakeLock == null) {
                val pm = getSystemService(Context.POWER_SERVICE) as? PowerManager
                wakeLock = pm?.newWakeLock(
                    PowerManager.PARTIAL_WAKE_LOCK,
                    "parindey:OrderAlarmWakeLock"
                )?.apply {
                    setReferenceCounted(false)
                }
            }
            if (wakeLock?.isHeld != true) {
                wakeLock?.acquire(30 * 60 * 1000L)
            }
        } catch (e: Exception) {
            Log.w(TAG, "WakeLock acquire failed: ${e.message}")
        }
    }

    private fun releaseWakeLock() {
        try {
            if (wakeLock?.isHeld == true) {
                wakeLock?.release()
            }
        } catch (_: Exception) {}
    }

    private fun startAudioLoop() {
        try {
            val current = mediaPlayer
            if (current != null && current.isPlaying) {
                return
            }
            releaseMediaPlayerOnly()

            val alarmAttributes = AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_ALARM)
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                .build()

            val afd = resources.openRawResourceFd(R.raw.order_ring)
            if (afd != null) {
                val player = MediaPlayer()
                player.setAudioAttributes(alarmAttributes)
                player.setDataSource(afd.fileDescriptor, afd.startOffset, afd.length)
                afd.close()
                player.isLooping = true
                player.setVolume(1.0f, 1.0f)
                player.setWakeMode(applicationContext, PowerManager.PARTIAL_WAKE_LOCK)
                player.setOnErrorListener { mp, _, _ ->
                    try {
                        mp.reset()
                    } catch (_: Exception) {}
                    mediaPlayer = null
                    if (isRinging) {
                        startAudioLoop()
                    }
                    true
                }
                player.prepare()
                player.start()
                mediaPlayer = player
            } else {
                val fallbackPlayer = MediaPlayer.create(applicationContext, R.raw.order_ring)
                fallbackPlayer?.apply {
                    setAudioAttributes(alarmAttributes)
                    isLooping = true
                    setVolume(1.0f, 1.0f)
                    start()
                }
                mediaPlayer = fallbackPlayer
            }
        } catch (e: Exception) {
            Log.e(TAG, "Failed to start MediaPlayer alarm loop: ${e.message}", e)
        }
    }

    private fun startVibrationLoop() {
        if (isVibrating) return
        try {
            val vibrator = getVibrator() ?: return
            if (!vibrator.hasVibrator()) return
            val pattern = longArrayOf(0, 800, 600)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                vibrator.vibrate(VibrationEffect.createWaveform(pattern, 0))
            } else {
                @Suppress("DEPRECATION")
                vibrator.vibrate(pattern, 0)
            }
            isVibrating = true
        } catch (e: Exception) {
            Log.w(TAG, "Failed to start vibration loop: ${e.message}")
        }
    }

    private fun stopAudioAndVibration() {
        releaseMediaPlayerOnly()
        try {
            getVibrator()?.cancel()
        } catch (_: Exception) {}
        isVibrating = false
    }

    private fun releaseMediaPlayerOnly() {
        try {
            mediaPlayer?.let { mp ->
                if (mp.isPlaying) {
                    mp.stop()
                }
                mp.reset()
                mp.release()
            }
        } catch (_: Exception) {}
        mediaPlayer = null
    }

    private fun getVibrator(): Vibrator? {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val manager = getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as? VibratorManager
            manager?.defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
        }
    }

    companion object {
        private const val TAG = "OrderAlarmService"
        const val FG_CHANNEL_ID = "orders_alarm_fg_service_v1"
        const val FALLBACK_ALARM_CHANNEL_ID = "orders_alarm_channel_v4"
        const val NOTIFICATION_ID = 9999

        const val ACTION_START = "com.example.untitled.action.START_ORDER_ALARM"
        const val ACTION_STOP = "com.example.untitled.action.STOP_ORDER_ALARM"
        const val EXTRA_ORDER_ID = "extra_order_id"
        const val EXTRA_TITLE = "extra_title"
        const val EXTRA_BODY = "extra_body"

        @Volatile
        var isRinging: Boolean = false
            private set

        private val activeOrderIds: MutableSet<String> =
            Collections.synchronizedSet(LinkedHashSet())

        @Volatile
        private var latestTitle: String = "New Order Received!"

        @Volatile
        private var latestBody: String = "Open Parindey Partner to Accept or Reject."

        @JvmStatic
        fun startAlarm(context: Context, orderId: String?, title: String?, body: String?) {
            val appCtx = context.applicationContext
            if (!orderId.isNullOrBlank()) {
                activeOrderIds.add(orderId.trim())
            }
            if (!title.isNullOrBlank()) {
                latestTitle = title.trim()
            }
            if (!body.isNullOrBlank()) {
                latestBody = body.trim()
            }

            val intent = Intent(appCtx, OrderAlarmService::class.java).apply {
                action = ACTION_START
                if (!orderId.isNullOrBlank()) putExtra(EXTRA_ORDER_ID, orderId.trim())
                putExtra(EXTRA_TITLE, latestTitle)
                putExtra(EXTRA_BODY, latestBody)
            }

            try {
                ContextCompat.startForegroundService(appCtx, intent)
            } catch (e: Exception) {
                Log.w(TAG, "startForegroundService failed, showing insistent fallback notification: ${e.message}")
                showInsistentFallbackNotification(appCtx, latestTitle, latestBody)
            }
        }

        @JvmStatic
        fun syncPendingOrders(context: Context, pendingIds: List<String>, title: String?, body: String?) {
            val appCtx = context.applicationContext
            val cleaned = pendingIds.map { it.trim() }.filter { it.isNotEmpty() }
            if (cleaned.isEmpty()) {
                stopAlarm(appCtx)
                return
            }

            synchronized(activeOrderIds) {
                activeOrderIds.clear()
                activeOrderIds.addAll(cleaned)
            }

            val firstId = cleaned.first()
            val resolvedTitle = if (!title.isNullOrBlank()) {
                title.trim()
            } else {
                "New Order Received!"
            }
            val resolvedBody = if (!body.isNullOrBlank()) {
                body.trim()
            } else if (cleaned.size > 1) {
                "${cleaned.size} pending orders waiting! Open to Accept or Reject."
            } else {
                "Order #$firstId is waiting. Open Parindey Partner to Accept or Reject."
            }

            startAlarm(appCtx, firstId, resolvedTitle, resolvedBody)
        }

        @JvmStatic
        fun resolveOrder(context: Context, orderId: String?) {
            val appCtx = context.applicationContext
            if (!orderId.isNullOrBlank()) {
                activeOrderIds.remove(orderId.trim())
            }
            if (activeOrderIds.isEmpty()) {
                stopAlarm(appCtx)
            } else if (isRinging) {
                // Refresh notification with remaining count while keeping alarm active
                startAlarm(appCtx, activeOrderIds.firstOrNull(), latestTitle, latestBody)
            }
        }

        @JvmStatic
        fun stopAlarm(context: Context) {
            val appCtx = context.applicationContext
            isRinging = false
            activeOrderIds.clear()
            try {
                appCtx.stopService(Intent(appCtx, OrderAlarmService::class.java))
            } catch (_: Exception) {}
            try {
                NotificationManagerCompat.from(appCtx).cancel(NOTIFICATION_ID)
            } catch (_: Exception) {}
        }

        private fun ensureForegroundChannel(context: Context) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
                    ?: return
                if (nm.getNotificationChannel(FG_CHANNEL_ID) == null) {
                    val channel = NotificationChannel(
                        FG_CHANNEL_ID,
                        "Active Order Alarm",
                        NotificationManager.IMPORTANCE_HIGH
                    ).apply {
                        description = "Persistent foreground alert while an incoming order awaits Accept or Reject"
                        // Sound & vibration are driven directly by MediaPlayer + Vibrator in OrderAlarmService
                        setSound(null, null)
                        enableVibration(false)
                        lockscreenVisibility = Notification.VISIBILITY_PUBLIC
                        setBypassDnd(true)
                    }
                    nm.createNotificationChannel(channel)
                }
            }
        }

        private fun buildForegroundNotification(
            context: Context,
            title: String,
            body: String
        ): Notification {
            ensureForegroundChannel(context)
            val openPendingIntent = buildOpenAppPendingIntent(context)
            val pendingCount = activeOrderIds.size
            val displayBody = if (pendingCount > 1) {
                "$pendingCount pending orders waiting! $body"
            } else {
                body
            }

            return NotificationCompat.Builder(context, FG_CHANNEL_ID)
                .setSmallIcon(R.mipmap.ic_launcher)
                .setContentTitle(title)
                .setContentText(displayBody)
                .setStyle(NotificationCompat.BigTextStyle().bigText(displayBody))
                .setPriority(NotificationCompat.PRIORITY_MAX)
                .setCategory(NotificationCompat.CATEGORY_ALARM)
                .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
                .setOngoing(true)
                .setAutoCancel(false)
                .setOnlyAlertOnce(true)
                .setColor(0xFFE23744.toInt())
                .setContentIntent(openPendingIntent)
                .setFullScreenIntent(openPendingIntent, true)
                .build()
        }

        private fun showInsistentFallbackNotification(
            context: Context,
            title: String,
            body: String
        ) {
            try {
                val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
                    ?: return
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
                    nm.getNotificationChannel(FALLBACK_ALARM_CHANNEL_ID) == null
                ) {
                    val soundUri = Uri.parse("android.resource://${context.packageName}/${R.raw.order_ring}")
                    val audioAttr = AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_ALARM)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                        .build()
                    val ch = NotificationChannel(
                        FALLBACK_ALARM_CHANNEL_ID,
                        "Order Alarm Alerts",
                        NotificationManager.IMPORTANCE_HIGH
                    ).apply {
                        setSound(soundUri, audioAttr)
                        enableVibration(true)
                        lockscreenVisibility = Notification.VISIBILITY_PUBLIC
                        setBypassDnd(true)
                    }
                    nm.createNotificationChannel(ch)
                }

                val openPendingIntent = buildOpenAppPendingIntent(context)
                val notification = NotificationCompat.Builder(context, FALLBACK_ALARM_CHANNEL_ID)
                    .setSmallIcon(R.mipmap.ic_launcher)
                    .setContentTitle(title)
                    .setContentText(body)
                    .setStyle(NotificationCompat.BigTextStyle().bigText(body))
                    .setPriority(NotificationCompat.PRIORITY_MAX)
                    .setCategory(NotificationCompat.CATEGORY_ALARM)
                    .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
                    .setOngoing(true)
                    .setAutoCancel(false)
                    .setColor(0xFFE23744.toInt())
                    .setContentIntent(openPendingIntent)
                    .setFullScreenIntent(openPendingIntent, true)
                    .build()

                notification.flags = notification.flags or Notification.FLAG_INSISTENT
                nm.notify(NOTIFICATION_ID, notification)
            } catch (e: Exception) {
                Log.e(TAG, "Insistent fallback notification failed: ${e.message}", e)
            }
        }

        private fun buildOpenAppPendingIntent(context: Context): PendingIntent {
            val openIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP
                putExtra("from_order_alarm", true)
            }
            val flags = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            return PendingIntent.getActivity(context, 0, openIntent, flags)
        }
    }
}