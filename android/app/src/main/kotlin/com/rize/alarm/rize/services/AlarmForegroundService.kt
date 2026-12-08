package com.rize.alarm.rize.services

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.os.IBinder
import android.os.PowerManager
import android.provider.Settings
import androidx.core.app.NotificationCompat
import com.rize.alarm.rize.R
import com.rize.alarm.rize.alarm.AlarmActivity
import com.rize.alarm.rize.alarm.AlarmCalculatorNative
import com.rize.alarm.rize.alarm.RizeAlarmStore
import org.json.JSONObject
import java.util.concurrent.ConcurrentHashMap

class AlarmForegroundService : Service() {

    companion object {
        const val ACTION_START = "com.rize.alarm.rize.ACTION_START_ALARM"
        const val ACTION_STOP = "com.rize.alarm.rize.ACTION_STOP_ALARM"
        const val EXTRA_ALARM_JSON = "extra_alarm_json"
        const val EXTRA_IS_TEST = "extra_is_test"
        const val EXTRA_IS_SNOOZE = "extra_is_snooze"
        const val EXTRA_IS_POST_WAKE_RETRIGGER = "extra_is_post_wake_retrigger"

        const val CHANNEL_ID = "rize_alarm_ringing_channel"
        const val NOTIFICATION_ID = 41001

        private val eventListeners = ConcurrentHashMap<Any, (Map<String, Any?>) -> Unit>()
        var onAlarmStoppedCallback: (() -> Unit)? = null

        fun addEventListener(owner: Any, listener: (Map<String, Any?>) -> Unit) {
            eventListeners[owner] = listener
        }

        fun removeEventListener(owner: Any) {
            eventListeners.remove(owner)
        }

        fun emitEvent(event: Map<String, Any?>) {
            eventListeners.values.forEach { listener ->
                try {
                    listener.invoke(event)
                } catch (_: Exception) {
                }
            }
        }
    }

    private var wakeLock: PowerManager.WakeLock? = null

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_STOP) {
            stopSelfCleanly()
            return START_NOT_STICKY
        }

        val alarmJsonRaw = intent?.getStringExtra(EXTRA_ALARM_JSON)
        if (alarmJsonRaw == null) {
            stopSelfCleanly()
            return START_NOT_STICKY
        }

        val alarm = try {
            JSONObject(alarmJsonRaw)
        } catch (_: Exception) {
            stopSelfCleanly()
            return START_NOT_STICKY
        }

        val isTest = intent.getBooleanExtra(EXTRA_IS_TEST, false)
        val isSnooze = intent.getBooleanExtra(EXTRA_IS_SNOOZE, false)
        val isPostWakeRetrigger = intent.getBooleanExtra(EXTRA_IS_POST_WAKE_RETRIGGER, false)

        ensureNotificationChannel()
        acquireWakeLock()

        val existingRaw = RizeAlarmStore.getActiveSession(this)
        val existing = existingRaw?.let { try { JSONObject(it) } catch (_: Exception) { null } }
        val alarmId = alarm.getString("id")
        val label = alarm.optString("label", "Wake Up")

        val sessionObj = if (existing != null && existing.optString("alarmId") == alarmId && isSnooze) {
            existing.apply {
                put("isSnoozed", false)
                remove("snoozedUntilMillis")
            }
        } else {
            val now = System.currentTimeMillis()
            JSONObject().apply {
                put("alarmId", alarmId)
                put("alarmLabel", label)
                put("scheduledTimeMillis", now)
                put("triggeredAtMillis", now)
                put("snoozeCount", 0)
                put("currentChallengeIndex", 0)
                put("challenges", AlarmCalculatorNative.buildSessionChallenges(alarm))
                put("currentChallengeProgress", JSONObject())
                put("isSnoozed", false)
                put("isTestSession", isTest)
            }
        }
        RizeAlarmStore.saveActiveSession(this, sessionObj.toString())
        RizeAlarmStore.saveActiveAlarmJson(this, alarm.toString())

        val notification = buildAlarmNotification(label)
        startForeground(NOTIFICATION_ID, notification)

        val targetVolume = if (isPostWakeRetrigger) 1.0f else alarm.optDouble("volume", 0.85).toFloat()
        val gradual = alarm.optBoolean("gradualVolume", true) && !isTest && !isPostWakeRetrigger

        AlarmAudioEngine.startAlarmPlayback(
            context = this,
            soundId = alarm.optString("soundId", "digital_thunder"),
            customUri = if (alarm.isNull("customSoundUri")) null else alarm.optString("customSoundUri"),
            targetVolume = targetVolume,
            gradualVolume = gradual,
            vibrate = alarm.optBoolean("vibrate", true),
            vibrationPattern = alarm.optString("vibrationPattern", "pulse"),
            useBuiltInSpeaker = RizeAlarmStore.useBuiltInSpeaker(this),
            enforceVolumeFloor = RizeAlarmStore.enforceVolumeFloor(this),
            minVolumeFloorPercent = RizeAlarmStore.minVolumeFloorPercent(this)
        )

        if (!isTest && Settings.canDrawOverlays(this)) {
            if (!(AlarmActivity.isActivityRunning && AlarmActivity.isActivityInForeground)) {
                try {
                    AlarmActivity.isLaunchPending = true
                    val launchIntent = Intent(this, AlarmActivity::class.java).apply {
                        addFlags(
                            Intent.FLAG_ACTIVITY_NEW_TASK or
                                Intent.FLAG_ACTIVITY_REORDER_TO_FRONT or
                                Intent.FLAG_ACTIVITY_SINGLE_TOP
                        )
                    }
                    startActivity(launchIntent)
                } catch (_: Exception) {
                    AlarmActivity.isLaunchPending = false
                }
            }
        }

        emitEvent(mapOf("type" to "alarmTriggered", "alarmId" to alarmId))
        return START_STICKY
    }

    private fun buildAlarmNotification(alarmLabel: String): Notification {
        val fullScreenIntent = Intent(this, AlarmActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
        }
        val fullScreenPendingIntent = PendingIntent.getActivity(
            this,
            NOTIFICATION_ID,
            fullScreenIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher_foreground)
            .setContentTitle("RIZE • $alarmLabel")
            .setContentText("Complete your wake-up challenge to stop the alarm")
            .setPriority(NotificationCompat.PRIORITY_MAX)
            .setCategory(NotificationCompat.CATEGORY_ALARM)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setOngoing(true)
            .setAutoCancel(false)
            .setContentIntent(fullScreenPendingIntent)
            .setFullScreenIntent(fullScreenPendingIntent, true)
            .build()
    }

    private fun ensureNotificationChannel() {
        val mgr = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val existing = mgr.getNotificationChannel(CHANNEL_ID)
        if (existing == null) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "RIZE Active Alarms",
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = "High-priority alerts for ringing RIZE alarms"
                setBypassDnd(true)
                lockscreenVisibility = Notification.VISIBILITY_PUBLIC
                setSound(null, null)
                enableVibration(false)
            }
            mgr.createNotificationChannel(channel)
        }
    }

    private fun acquireWakeLock() {
        if (wakeLock?.isHeld == true) return
        val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
        wakeLock = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "RIZE:AlarmServiceWakeLock").apply {
            acquire(15 * 60 * 1000L)
        }
    }

    private fun releaseWakeLock() {
        try {
            if (wakeLock?.isHeld == true) {
                wakeLock?.release()
            }
        } catch (_: Exception) {
        }
        wakeLock = null
    }

    private fun stopSelfCleanly() {
        AlarmActivity.isLaunchPending = false
        AlarmAudioEngine.stopAlarmPlayback(this)
        releaseWakeLock()
        stopForeground(STOP_FOREGROUND_REMOVE)
        val mgr = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        mgr.cancel(NOTIFICATION_ID)
        onAlarmStoppedCallback?.invoke()
        stopSelf()
    }

    override fun onDestroy() {
        AlarmAudioEngine.stopAlarmPlayback(this)
        releaseWakeLock()
        super.onDestroy()
    }
}
