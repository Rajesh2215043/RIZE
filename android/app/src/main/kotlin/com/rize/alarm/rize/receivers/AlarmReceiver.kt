package com.rize.alarm.rize.receivers

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat
import com.rize.alarm.rize.MainActivity
import com.rize.alarm.rize.R
import com.rize.alarm.rize.alarm.AlarmCalculatorNative
import com.rize.alarm.rize.alarm.AlarmScheduler
import com.rize.alarm.rize.alarm.RizeAlarmStore
import com.rize.alarm.rize.services.AlarmForegroundService
import com.rize.alarm.rize.widget.RizeAlarmWidgetProvider
import org.json.JSONObject

class AlarmReceiver : BroadcastReceiver() {

    companion object {
        const val ACTION_TRIGGER_ALARM = "com.rize.alarm.rize.TRIGGER_ALARM"
        const val ACTION_BEDTIME_REMINDER = "com.rize.alarm.rize.BEDTIME_REMINDER"
        const val ACTION_MORNING_REMINDER = "com.rize.alarm.rize.MORNING_REMINDER"
        const val ACTION_POST_WAKE_CHECK = "com.rize.alarm.rize.POST_WAKE_CHECK"
        const val ACTION_POST_WAKE_RETRIGGER = "com.rize.alarm.rize.POST_WAKE_RETRIGGER"
        const val ACTION_CONFIRM_AWAKE = "com.rize.alarm.rize.CONFIRM_AWAKE"

        private const val REMINDER_CHANNEL_ID = "rize_routine_reminders"
        private const val POST_WAKE_CHANNEL_ID = "rize_post_wake_check"
        private const val POST_WAKE_NOTIFICATION_ID = 43001
    }

    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            ACTION_TRIGGER_ALARM -> handleAlarmTrigger(context, intent)
            ACTION_POST_WAKE_CHECK -> handlePostWakeCheck(context)
            ACTION_CONFIRM_AWAKE -> handleConfirmAwake(context)
            ACTION_POST_WAKE_RETRIGGER -> handlePostWakeRetrigger(context)
            ACTION_BEDTIME_REMINDER -> postRoutineNotification(
                context,
                42001,
                "Bedtime Wind-Down",
                "Your target bedtime has arrived. Set up tomorrow's wake-up mission in RIZE."
            )
            ACTION_MORNING_REMINDER -> postRoutineNotification(
                context,
                42002,
                "Morning Routine Check-In",
                "Stay up and keep your morning momentum going."
            )
        }
    }

    private fun handleAlarmTrigger(context: Context, intent: Intent) {
        val alarmId = intent.getStringExtra(AlarmScheduler.EXTRA_ALARM_ID) ?: return
        val isSnooze = intent.getBooleanExtra(AlarmScheduler.EXTRA_IS_SNOOZE, false)
        val alarm = RizeAlarmStore.getAlarmById(context, alarmId) ?: return

        if (!alarm.optBoolean("isEnabled", true) && !isSnooze) {
            return
        }

        val now = System.currentTimeMillis()
        // Clear expired skipUntilMillis if we've passed it
        val skipUntil = if (alarm.isNull("skipUntilMillis")) null else alarm.optLong("skipUntilMillis")
        if (skipUntil != null && skipUntil <= now) {
            alarm.remove("skipUntilMillis")
        }

        val repeatDays = alarm.optJSONArray("repeatDays")
        if (!isSnooze) {
            if (repeatDays == null || repeatDays.length() == 0) {
                alarm.put("isEnabled", false)
                alarm.put("updatedAtMillis", now)
                RizeAlarmStore.saveAlarm(context, alarm.toString())
                RizeAlarmStore.setTriggerTime(context, alarmId, null)
            } else {
                val nextTrigger = AlarmCalculatorNative.nextTriggerTimeMillis(
                    alarm,
                    now + 60_000L
                )
                if (nextTrigger != null) {
                    AlarmScheduler.scheduleAlarm(context, alarm.toString(), nextTrigger)
                }
            }
        }

        RizeAlarmWidgetProvider.refreshAllWidgets(context)

        val serviceIntent = Intent(context, AlarmForegroundService::class.java).apply {
            action = AlarmForegroundService.ACTION_START
            putExtra(AlarmForegroundService.EXTRA_ALARM_JSON, alarm.toString())
            putExtra(AlarmForegroundService.EXTRA_IS_SNOOZE, isSnooze)
            putExtra(AlarmForegroundService.EXTRA_IS_TEST, false)
        }
        ContextCompat.startForegroundService(context, serviceIntent)
    }

    private fun handlePostWakeCheck(context: Context) {
        val pendingAlarmRaw = RizeAlarmStore.getPendingPostWakeAlarmJson(context) ?: return
        val label = try {
            JSONObject(pendingAlarmRaw).optString("label", "Wake Up")
        } catch (_: Exception) {
            "Wake Up"
        }

        val mgr = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (mgr.getNotificationChannel(POST_WAKE_CHANNEL_ID) == null) {
            mgr.createNotificationChannel(
                NotificationChannel(
                    POST_WAKE_CHANNEL_ID,
                    "RIZE Post-Wake Check",
                    NotificationManager.IMPORTANCE_HIGH
                ).apply {
                    description = "Verifies you are still awake after dismissing an alarm"
                    lockscreenVisibility = Notification.VISIBILITY_PUBLIC
                    enableVibration(true)
                }
            )
        }

        val confirmIntent = Intent(context, AlarmReceiver::class.java).apply {
            action = ACTION_CONFIRM_AWAKE
        }
        val confirmPi = PendingIntent.getBroadcast(
            context,
            43002,
            confirmIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val notification = NotificationCompat.Builder(context, POST_WAKE_CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher_foreground)
            .setContentTitle("Are you still awake?")
            .setContentText("$label — Tap 'I'm Awake!' within 60s or the alarm will re-ring.")
            .setPriority(NotificationCompat.PRIORITY_MAX)
            .setCategory(NotificationCompat.CATEGORY_ALARM)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setOngoing(true)
            .setAutoCancel(false)
            .setContentIntent(confirmPi)
            .addAction(0, "I'm Awake!", confirmPi)
            .build()

        mgr.notify(POST_WAKE_NOTIFICATION_ID, notification)
        AlarmScheduler.schedulePostWakeRetrigger(context, delaySeconds = 60)
    }

    private fun handleConfirmAwake(context: Context) {
        val mgr = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        mgr.cancel(POST_WAKE_NOTIFICATION_ID)
        AlarmScheduler.cancelPostWakeChecks(context)
    }

    private fun handlePostWakeRetrigger(context: Context) {
        val mgr = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        mgr.cancel(POST_WAKE_NOTIFICATION_ID)

        val pendingRaw = RizeAlarmStore.getPendingPostWakeAlarmJson(context)
        RizeAlarmStore.savePendingPostWakeAlarmJson(context, null)
        val alarmObj = try {
            if (pendingRaw != null) JSONObject(pendingRaw) else null
        } catch (_: Exception) {
            null
        } ?: return

        val origLabel = alarmObj.optString("label", "Wake Up")
        alarmObj.put("label", "Still Awake? · $origLabel")
        alarmObj.put("volume", 1.0)
        alarmObj.put("gradualVolume", false)

        val serviceIntent = Intent(context, AlarmForegroundService::class.java).apply {
            action = AlarmForegroundService.ACTION_START
            putExtra(AlarmForegroundService.EXTRA_ALARM_JSON, alarmObj.toString())
            putExtra(AlarmForegroundService.EXTRA_IS_SNOOZE, false)
            putExtra(AlarmForegroundService.EXTRA_IS_TEST, false)
            putExtra(AlarmForegroundService.EXTRA_IS_POST_WAKE_RETRIGGER, true)
        }
        ContextCompat.startForegroundService(context, serviceIntent)
    }

    private fun postRoutineNotification(
        context: Context,
        id: Int,
        title: String,
        body: String
    ) {
        val mgr = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (mgr.getNotificationChannel(REMINDER_CHANNEL_ID) == null) {
            mgr.createNotificationChannel(
                NotificationChannel(
                    REMINDER_CHANNEL_ID,
                    "RIZE Routine Reminders",
                    NotificationManager.IMPORTANCE_DEFAULT
                )
            )
        }

        val openPi = PendingIntent.getActivity(
            context,
            id,
            Intent(context, MainActivity::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val notification = NotificationCompat.Builder(context, REMINDER_CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher_foreground)
            .setContentTitle(title)
            .setContentText(body)
            .setAutoCancel(true)
            .setContentIntent(openPi)
            .build()

        mgr.notify(id, notification)
    }
}
