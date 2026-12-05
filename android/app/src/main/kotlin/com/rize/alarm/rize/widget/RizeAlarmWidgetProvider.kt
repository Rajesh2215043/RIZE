package com.rize.alarm.rize.widget

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.view.View
import android.widget.RemoteViews
import com.rize.alarm.rize.MainActivity
import com.rize.alarm.rize.R
import com.rize.alarm.rize.alarm.AlarmCalculatorNative
import com.rize.alarm.rize.alarm.AlarmScheduler
import com.rize.alarm.rize.alarm.RizeAlarmStore
import com.rize.alarm.rize.services.AlarmForegroundService
import org.json.JSONObject
import kotlin.math.ceil

class RizeAlarmWidgetProvider : AppWidgetProvider() {

    companion object {
        const val ACTION_WIDGET_TOGGLE = "com.rize.alarm.rize.ACTION_WIDGET_TOGGLE"
        private const val EXTRA_ALARM_ID = "widget_alarm_id"

        fun refreshAllWidgets(context: Context) {
            try {
                val manager = AppWidgetManager.getInstance(context)
                val component = ComponentName(context, RizeAlarmWidgetProvider::class.java)
                val ids = manager.getAppWidgetIds(component)
                if (ids.isEmpty()) return
                for (id in ids) {
                    updateSingleWidget(context, manager, id)
                }
            } catch (_: Exception) {
            }
        }

        private fun updateSingleWidget(
            context: Context,
            manager: AppWidgetManager,
            appWidgetId: Int
        ) {
            val views = RemoteViews(context.packageName, R.layout.rize_alarm_widget)

            val openIntent = Intent(context, MainActivity::class.java).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
            }
            val openPi = PendingIntent.getActivity(
                context,
                9100 + appWidgetId,
                openIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.widget_root, openPi)

            val alarms = RizeAlarmStore.getAllAlarms(context)
            val now = System.currentTimeMillis()
            val use24Hour = RizeAlarmStore.use24HourFormat(context)

            var bestAlarm: JSONObject? = null
            var bestTrigger = Long.MAX_VALUE

            for (alarm in alarms) {
                val trigger = AlarmCalculatorNative.nextTriggerTimeMillis(alarm, now) ?: continue
                if (trigger < bestTrigger) {
                    bestTrigger = trigger
                    bestAlarm = alarm
                }
            }

            if (bestAlarm != null) {
                val alarmId = bestAlarm.optString("id")
                val hour = bestAlarm.optInt("hour", 7)
                val minute = bestAlarm.optInt("minute", 0)
                val label = bestAlarm.optString("label", "Wake Up")
                val timeStr = formatTime(hour, minute, use24Hour)
                val remaining = formatCountdown(bestTrigger - now)

                views.setTextViewText(R.id.widget_eyebrow, "NEXT ALARM")
                views.setTextViewText(R.id.widget_time, timeStr)
                views.setTextViewText(R.id.widget_subtitle, "in $remaining · $label")
                views.setViewVisibility(R.id.widget_toggle_btn, View.VISIBLE)
                views.setTextViewText(R.id.widget_toggle_btn, "ON")
                views.setTextColor(R.id.widget_toggle_btn, Color.BLACK)
                views.setInt(
                    R.id.widget_toggle_btn,
                    "setBackgroundResource",
                    R.drawable.rize_widget_pill_on
                )
                views.setOnClickPendingIntent(
                    R.id.widget_toggle_btn,
                    buildTogglePi(context, appWidgetId, alarmId)
                )
            } else if (alarms.isNotEmpty()) {
                val first = alarms.sortedBy {
                    it.optInt("hour", 7) * 60 + it.optInt("minute", 0)
                }.first()
                val alarmId = first.optString("id")
                val hour = first.optInt("hour", 7)
                val minute = first.optInt("minute", 0)
                val label = first.optString("label", "Wake Up")
                val timeStr = formatTime(hour, minute, use24Hour)

                views.setTextViewText(R.id.widget_eyebrow, "ALARM PAUSED")
                views.setTextViewText(R.id.widget_time, timeStr)
                views.setTextViewText(R.id.widget_subtitle, "Off · $label")
                views.setViewVisibility(R.id.widget_toggle_btn, View.VISIBLE)
                views.setTextViewText(R.id.widget_toggle_btn, "OFF")
                views.setTextColor(R.id.widget_toggle_btn, Color.parseColor("#D4D4D8"))
                views.setInt(
                    R.id.widget_toggle_btn,
                    "setBackgroundResource",
                    R.drawable.rize_widget_pill_off
                )
                views.setOnClickPendingIntent(
                    R.id.widget_toggle_btn,
                    buildTogglePi(context, appWidgetId, alarmId)
                )
            } else {
                views.setTextViewText(R.id.widget_eyebrow, "RIZE ALARM")
                views.setTextViewText(R.id.widget_time, "No alarms")
                views.setTextViewText(R.id.widget_subtitle, "Tap to add your wake-up mission")
                views.setViewVisibility(R.id.widget_toggle_btn, View.GONE)
            }

            manager.updateAppWidget(appWidgetId, views)
        }

        private fun buildTogglePi(
            context: Context,
            widgetId: Int,
            alarmId: String
        ): PendingIntent {
            val intent = Intent(context, RizeAlarmWidgetProvider::class.java).apply {
                action = ACTION_WIDGET_TOGGLE
                putExtra(EXTRA_ALARM_ID, alarmId)
            }
            return PendingIntent.getBroadcast(
                context,
                9500 + widgetId,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
        }

        private fun formatTime(hour: Int, minute: Int, use24Hour: Boolean): String {
            val minPad = minute.toString().padStart(2, '0')
            if (use24Hour) {
                return "${hour.toString().padStart(2, '0')}:$minPad"
            }
            val h12 = if (hour % 12 == 0) 12 else hour % 12
            val period = if (hour >= 12) "pm" else "am"
            return "$h12:$minPad $period"
        }

        private fun formatCountdown(diffMillis: Long): String {
            if (diffMillis <= 60_000L) return "less than 1m"
            val totalMin = ceil(diffMillis / 60_000.0).toInt()
            val days = totalMin / (24 * 60)
            val hours = (totalMin % (24 * 60)) / 60
            val mins = totalMin % 60
            return when {
                days > 0 -> "${days}d ${hours}h"
                hours > 0 && mins > 0 -> "${hours}h ${mins}m"
                hours > 0 -> "${hours}h"
                else -> "${mins}m"
            }
        }
    }

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (id in appWidgetIds) {
            updateSingleWidget(context, appWidgetManager, id)
        }
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        if (intent.action == ACTION_WIDGET_TOGGLE) {
            val alarmId = intent.getStringExtra(EXTRA_ALARM_ID) ?: return
            val alarm = RizeAlarmStore.getAlarmById(context, alarmId) ?: return
            val nextEnabled = !alarm.optBoolean("isEnabled", false)
            val nativeId = alarm.optInt("nativeId", alarmId.hashCode() and 0x7fffffff)
            alarm.put("isEnabled", nextEnabled)
            alarm.put("updatedAtMillis", System.currentTimeMillis())

            if (nextEnabled) {
                val trigger = AlarmCalculatorNative.nextTriggerTimeMillis(alarm)
                if (trigger != null) {
                    AlarmScheduler.scheduleAlarm(context, alarm.toString(), trigger)
                }
            } else {
                RizeAlarmStore.saveAlarm(context, alarm.toString())
                AlarmScheduler.cancelAlarm(context, alarmId, nativeId)
            }

            AlarmForegroundService.emitEvent(mapOf("type" to "alarmsChanged"))
            refreshAllWidgets(context)
        }
    }
}
