package com.rize.alarm.rize.alarm

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import com.rize.alarm.rize.MainActivity
import com.rize.alarm.rize.receivers.AlarmReceiver
import com.rize.alarm.rize.widget.RizeAlarmWidgetProvider
import org.json.JSONObject
import java.util.Calendar

data class ScheduleOutcome(
    val success: Boolean,
    val scheduledExact: Boolean,
    val error: String? = null
)

object AlarmScheduler {
    const val EXTRA_ALARM_ID = "extra_alarm_id"
    const val EXTRA_IS_SNOOZE = "extra_is_snooze"
    private const val BEDTIME_REQUEST_CODE = 900101
    private const val MORNING_REQUEST_CODE = 900102
    private const val POST_WAKE_CHECK_REQUEST_CODE = 900201
    private const val POST_WAKE_RETRIGGER_REQUEST_CODE = 900202

    fun scheduleAlarm(context: Context, alarmJson: String, triggerTimeMillis: Long): ScheduleOutcome {
        return try {
            val obj = JSONObject(alarmJson)
            val alarmId = obj.getString("id")
            val nativeId = obj.optInt("nativeId", alarmId.hashCode() and 0x7fffffff)

            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && !alarmManager.canScheduleExactAlarms()) {
                return ScheduleOutcome(
                    success = false,
                    scheduledExact = false,
                    error = "Exact alarm scheduling permission is disabled. Open Alarm Permissions to grant access."
                )
            }

            // Persist alarm & trigger timestamp first
            RizeAlarmStore.saveAlarm(context, alarmJson)
            RizeAlarmStore.setTriggerTime(context, alarmId, triggerTimeMillis)

            val pendingIntent = buildAlarmPendingIntent(context, alarmId, nativeId, isSnooze = false)
            alarmManager.cancel(pendingIntent)

            val showIntent = PendingIntent.getActivity(
                context,
                nativeId + 1,
                Intent(context, MainActivity::class.java),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )

            val clockInfo = AlarmManager.AlarmClockInfo(triggerTimeMillis, showIntent)
            alarmManager.setAlarmClock(clockInfo, pendingIntent)

            RizeAlarmWidgetProvider.refreshAllWidgets(context)
            ScheduleOutcome(success = true, scheduledExact = true)
        } catch (e: SecurityException) {
            ScheduleOutcome(
                success = false,
                scheduledExact = false,
                error = "Android denied exact alarm permission: ${e.message}"
            )
        } catch (e: Exception) {
            ScheduleOutcome(
                success = false,
                scheduledExact = false,
                error = "Failed to schedule alarm: ${e.message}"
            )
        }
    }

    fun scheduleSnooze(context: Context, alarmId: String, nativeId: Int, triggerTimeMillis: Long): Boolean {
        return try {
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && !alarmManager.canScheduleExactAlarms()) {
                return false
            }
            val pendingIntent = buildAlarmPendingIntent(context, alarmId, nativeId + 50000, isSnooze = true)
            alarmManager.cancel(pendingIntent)
            val showIntent = PendingIntent.getActivity(
                context,
                nativeId + 50001,
                Intent(context, AlarmActivity::class.java),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            alarmManager.setAlarmClock(
                AlarmManager.AlarmClockInfo(triggerTimeMillis, showIntent),
                pendingIntent
            )
            RizeAlarmWidgetProvider.refreshAllWidgets(context)
            true
        } catch (_: Exception) {
            false
        }
    }

    fun cancelAlarm(context: Context, alarmId: String, nativeId: Int) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        alarmManager.cancel(buildAlarmPendingIntent(context, alarmId, nativeId, isSnooze = false))
        alarmManager.cancel(buildAlarmPendingIntent(context, alarmId, nativeId + 50000, isSnooze = true))
        RizeAlarmStore.setTriggerTime(context, alarmId, null)
        RizeAlarmWidgetProvider.refreshAllWidgets(context)
    }

    fun rescheduleAllFromStore(context: Context) {
        val alarms = RizeAlarmStore.getAllAlarms(context)
        val now = System.currentTimeMillis()
        for (alarm in alarms) {
            val alarmId = alarm.optString("id")
            val nativeId = alarm.optInt("nativeId", alarmId.hashCode() and 0x7fffffff)
            if (!alarm.optBoolean("isEnabled", false)) {
                cancelAlarm(context, alarmId, nativeId)
                continue
            }
            val next = AlarmCalculatorNative.nextTriggerTimeMillis(alarm, now) ?: continue
            scheduleAlarm(context, alarm.toString(), next)
        }
        RizeAlarmWidgetProvider.refreshAllWidgets(context)
    }

    fun schedulePostWakeCheck(context: Context, alarmJson: String, delayMinutes: Int) {
        try {
            cancelPostWakeChecks(context)
            RizeAlarmStore.savePendingPostWakeAlarmJson(context, alarmJson)
            val triggerAt = System.currentTimeMillis() + delayMinutes.coerceIn(1, 15) * 60_000L
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            val pi = buildPostWakeIntent(context, AlarmReceiver.ACTION_POST_WAKE_CHECK, POST_WAKE_CHECK_REQUEST_CODE)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && alarmManager.canScheduleExactAlarms()) {
                alarmManager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAt, pi)
            } else {
                alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAt, pi)
            }
        } catch (_: Exception) {
        }
    }

    fun schedulePostWakeRetrigger(context: Context, delaySeconds: Int = 60) {
        try {
            val triggerAt = System.currentTimeMillis() + delaySeconds * 1000L
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            val pi = buildPostWakeIntent(
                context,
                AlarmReceiver.ACTION_POST_WAKE_RETRIGGER,
                POST_WAKE_RETRIGGER_REQUEST_CODE
            )
            alarmManager.cancel(pi)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && alarmManager.canScheduleExactAlarms()) {
                val showIntent = PendingIntent.getActivity(
                    context,
                    POST_WAKE_RETRIGGER_REQUEST_CODE + 1,
                    Intent(context, AlarmActivity::class.java),
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )
                alarmManager.setAlarmClock(AlarmManager.AlarmClockInfo(triggerAt, showIntent), pi)
            } else {
                alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAt, pi)
            }
        } catch (_: Exception) {
        }
    }

    fun cancelPostWakeChecks(context: Context) {
        try {
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            alarmManager.cancel(
                buildPostWakeIntent(context, AlarmReceiver.ACTION_POST_WAKE_CHECK, POST_WAKE_CHECK_REQUEST_CODE)
            )
            alarmManager.cancel(
                buildPostWakeIntent(context, AlarmReceiver.ACTION_POST_WAKE_RETRIGGER, POST_WAKE_RETRIGGER_REQUEST_CODE)
            )
            RizeAlarmStore.savePendingPostWakeAlarmJson(context, null)
        } catch (_: Exception) {
        }
    }

    fun scheduleReminder(context: Context, isBedtime: Boolean, enabled: Boolean, hour: Int, minute: Int) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val requestCode = if (isBedtime) BEDTIME_REQUEST_CODE else MORNING_REQUEST_CODE
        val action = if (isBedtime) AlarmReceiver.ACTION_BEDTIME_REMINDER else AlarmReceiver.ACTION_MORNING_REMINDER

        val intent = Intent(context, AlarmReceiver::class.java).apply { this.action = action }
        val pi = PendingIntent.getBroadcast(
            context,
            requestCode,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        alarmManager.cancel(pi)
        if (!enabled) return

        val cal = Calendar.getInstance().apply {
            set(Calendar.HOUR_OF_DAY, hour)
            set(Calendar.MINUTE, minute)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
            if (!isBedtime) add(Calendar.MINUTE, 15)
            if (timeInMillis <= System.currentTimeMillis()) add(Calendar.DAY_OF_YEAR, 1)
        }
        alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, cal.timeInMillis, pi)
    }

    private fun buildPostWakeIntent(context: Context, action: String, requestCode: Int): PendingIntent {
        val intent = Intent(context, AlarmReceiver::class.java).apply {
            this.action = action
        }
        return PendingIntent.getBroadcast(
            context,
            requestCode,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }

    private fun buildAlarmPendingIntent(
        context: Context,
        alarmId: String,
        requestCode: Int,
        isSnooze: Boolean
    ): PendingIntent {
        val intent = Intent(context, AlarmReceiver::class.java).apply {
            action = AlarmReceiver.ACTION_TRIGGER_ALARM
            putExtra(EXTRA_ALARM_ID, alarmId)
            putExtra(EXTRA_IS_SNOOZE, isSnooze)
        }
        return PendingIntent.getBroadcast(
            context,
            requestCode,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }
}
