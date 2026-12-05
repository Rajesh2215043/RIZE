package com.rize.alarm.rize.receivers

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import androidx.core.content.ContextCompat
import com.rize.alarm.rize.alarm.AlarmCalculatorNative
import com.rize.alarm.rize.alarm.AlarmScheduler
import com.rize.alarm.rize.alarm.RizeAlarmStore
import com.rize.alarm.rize.services.AlarmForegroundService
import org.json.JSONArray
import org.json.JSONObject

class BootReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action ?: return
        val relevant = setOf(
            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_LOCKED_BOOT_COMPLETED,
            Intent.ACTION_MY_PACKAGE_REPLACED,
            Intent.ACTION_TIME_CHANGED,
            Intent.ACTION_TIMEZONE_CHANGED,
            "android.intent.action.QUICKBOOT_POWERON"
        )
        if (!relevant.contains(action)) return

        val now = System.currentTimeMillis()
        val alarms = RizeAlarmStore.getAllAlarms(context)

        for (alarm in alarms) {
            val alarmId = alarm.optString("id")
            if (!alarm.optBoolean("isEnabled", false)) continue

            val storedTrigger = RizeAlarmStore.getTriggerTime(context, alarmId)
            if (storedTrigger != null && storedTrigger <= now) {
                val lagMs = now - storedTrigger
                if (lagMs <= 2 * 60 * 1000L) {
                    // Within 2-minute tolerance: fire immediately
                    val serviceIntent = Intent(context, AlarmForegroundService::class.java).apply {
                        this.action = AlarmForegroundService.ACTION_START
                        putExtra(AlarmForegroundService.EXTRA_ALARM_JSON, alarm.toString())
                    }
                    ContextCompat.startForegroundService(context, serviceIntent)
                } else {
                    // Record missed alarm event for Flutter SQLite history
                    val challenges = alarm.optJSONArray("challenges") ?: JSONArray()
                    val types = JSONArray()
                    var diff = "medium"
                    for (i in 0 until challenges.length()) {
                        val c = challenges.optJSONObject(i) ?: continue
                        types.put(c.optString("type", "math"))
                        if (i == 0) diff = c.optString("difficulty", "medium")
                    }
                    RizeAlarmStore.enqueuePendingEvent(
                        context,
                        JSONObject().apply {
                            put("eventType", "missed")
                            put("alarmId", alarmId)
                            put("alarmLabel", alarm.optString("label", "Alarm"))
                            put("scheduledTimeMillis", storedTrigger)
                            put("challengeTypes", types)
                            put("difficulty", diff)
                            put("snoozeCount", 0)
                        }
                    )
                }

                // Disable one-time alarm if it elapsed
                val repeatDays = alarm.optJSONArray("repeatDays")
                if (repeatDays == null || repeatDays.length() == 0) {
                    alarm.put("isEnabled", false)
                    alarm.put("updatedAtMillis", now)
                    RizeAlarmStore.saveAlarm(context, alarm.toString())
                    RizeAlarmStore.setTriggerTime(context, alarmId, null)
                    continue
                }
            }

            // Reschedule upcoming occurrence
            val next = AlarmCalculatorNative.nextTriggerTimeMillis(alarm, now)
            if (next != null) {
                AlarmScheduler.scheduleAlarm(context, alarm.toString(), next)
            }
        }
        com.rize.alarm.rize.widget.RizeAlarmWidgetProvider.refreshAllWidgets(context)
    }
}
