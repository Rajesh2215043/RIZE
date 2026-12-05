package com.rize.alarm.rize.alarm

import android.content.Context
import android.content.SharedPreferences
import android.os.Build
import org.json.JSONArray
import org.json.JSONObject

object RizeAlarmStore {
    private const val PREFS_NAME = "rize_native_alarm_store"
    private const val KEY_ALARMS = "alarms_map"
    private const val KEY_TRIGGER_TIMES = "trigger_times_map"
    private const val KEY_ACTIVE_SESSION = "active_session_json"
    private const val KEY_ACTIVE_ALARM_JSON = "active_alarm_json"
    private const val KEY_PENDING_EVENTS = "pending_events_array"
    private const val KEY_SETTINGS = "native_settings_json"
    private const val KEY_PENDING_POST_WAKE_ALARM = "pending_post_wake_alarm_json"

    private fun prefs(context: Context): SharedPreferences {
        val storageContext = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            context.createDeviceProtectedStorageContext()
        } else {
            context
        }
        return storageContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
    }

    @Synchronized
    fun saveAlarm(context: Context, alarmJson: String) {
        val obj = JSONObject(alarmJson)
        val id = obj.getString("id")
        val map = getAlarmsMap(context)
        map.put(id, obj)
        prefs(context).edit().putString(KEY_ALARMS, map.toString()).commit()
    }

    @Synchronized
    fun removeAlarm(context: Context, alarmId: String) {
        val map = getAlarmsMap(context)
        map.remove(alarmId)
        val triggers = getTriggerTimesMap(context)
        triggers.remove(alarmId)
        prefs(context).edit()
            .putString(KEY_ALARMS, map.toString())
            .putString(KEY_TRIGGER_TIMES, triggers.toString())
            .commit()
    }

    @Synchronized
    fun syncAllAlarms(context: Context, alarmsJsonList: List<String>) {
        val map = JSONObject()
        for (raw in alarmsJsonList) {
            val obj = JSONObject(raw)
            map.put(obj.getString("id"), obj)
        }
        prefs(context).edit().putString(KEY_ALARMS, map.toString()).commit()
    }

    @Synchronized
    fun getAllAlarms(context: Context): List<JSONObject> {
        val map = getAlarmsMap(context)
        val list = mutableListOf<JSONObject>()
        val keys = map.keys()
        while (keys.hasNext()) {
            val key = keys.next()
            map.optJSONObject(key)?.let { list.add(it) }
        }
        return list
    }

    @Synchronized
    fun getAlarmById(context: Context, alarmId: String): JSONObject? {
        return getAlarmsMap(context).optJSONObject(alarmId)
    }

    @Synchronized
    fun setTriggerTime(context: Context, alarmId: String, triggerTimeMillis: Long?) {
        val triggers = getTriggerTimesMap(context)
        if (triggerTimeMillis == null) {
            triggers.remove(alarmId)
        } else {
            triggers.put(alarmId, triggerTimeMillis)
        }
        prefs(context).edit().putString(KEY_TRIGGER_TIMES, triggers.toString()).commit()
    }

    @Synchronized
    fun getTriggerTime(context: Context, alarmId: String): Long? {
        val triggers = getTriggerTimesMap(context)
        return if (triggers.has(alarmId)) triggers.getLong(alarmId) else null
    }

    @Synchronized
    fun saveActiveSession(context: Context, sessionJson: String?) {
        val edit = prefs(context).edit()
        if (sessionJson == null) {
            edit.remove(KEY_ACTIVE_SESSION)
        } else {
            edit.putString(KEY_ACTIVE_SESSION, sessionJson)
        }
        edit.commit()
    }

    @Synchronized
    fun getActiveSession(context: Context): String? {
        return prefs(context).getString(KEY_ACTIVE_SESSION, null)
    }

    @Synchronized
    fun saveActiveAlarmJson(context: Context, alarmJson: String?) {
        val edit = prefs(context).edit()
        if (alarmJson == null) {
            edit.remove(KEY_ACTIVE_ALARM_JSON)
        } else {
            edit.putString(KEY_ACTIVE_ALARM_JSON, alarmJson)
        }
        edit.commit()
    }

    @Synchronized
    fun getActiveAlarmJson(context: Context): String? {
        return prefs(context).getString(KEY_ACTIVE_ALARM_JSON, null)
    }

    @Synchronized
    fun savePendingPostWakeAlarmJson(context: Context, alarmJson: String?) {
        val edit = prefs(context).edit()
        if (alarmJson == null) {
            edit.remove(KEY_PENDING_POST_WAKE_ALARM)
        } else {
            edit.putString(KEY_PENDING_POST_WAKE_ALARM, alarmJson)
        }
        edit.commit()
    }

    @Synchronized
    fun getPendingPostWakeAlarmJson(context: Context): String? {
        return prefs(context).getString(KEY_PENDING_POST_WAKE_ALARM, null)
    }

    @Synchronized
    fun saveNativeSettings(context: Context, settingsJson: String) {
        prefs(context).edit().putString(KEY_SETTINGS, settingsJson).commit()
    }

    @Synchronized
    fun getNativeSettings(context: Context): JSONObject {
        val raw = prefs(context).getString(KEY_SETTINGS, "{}") ?: "{}"
        return try {
            JSONObject(raw)
        } catch (_: Exception) {
            JSONObject()
        }
    }

    fun useBuiltInSpeaker(context: Context): Boolean =
        getNativeSettings(context).optBoolean("useBuiltInSpeaker", true)

    fun enforceVolumeFloor(context: Context): Boolean =
        getNativeSettings(context).optBoolean("enforceVolumeFloor", true)

    fun minVolumeFloorPercent(context: Context): Int =
        getNativeSettings(context).optInt("minVolumeFloorPercent", 60).coerceIn(10, 100)

    fun postWakeCheckEnabled(context: Context): Boolean =
        getNativeSettings(context).optBoolean("postWakeCheckEnabled", true)

    fun postWakeCheckDelayMinutes(context: Context): Int =
        getNativeSettings(context).optInt("postWakeCheckDelayMinutes", 4).coerceIn(1, 15)

    fun use24HourFormat(context: Context): Boolean =
        getNativeSettings(context).optBoolean("use24HourFormat", false)

    @Synchronized
    fun hasActiveUnsnoozedSession(context: Context): Boolean {
        val raw = getActiveSession(context) ?: return false
        return try {
            val obj = JSONObject(raw)
            val isSnoozed = obj.optBoolean("isSnoozed", false)
            val challenges = obj.optJSONArray("challenges")
            val total = challenges?.length() ?: 1
            val currentIdx = obj.optInt("currentChallengeIndex", 0)
            !isSnoozed && currentIdx < total
        } catch (_: Exception) {
            false
        }
    }

    @Synchronized
    fun isTestSessionActive(context: Context): Boolean {
        val raw = getActiveSession(context) ?: return false
        return try {
            val obj = JSONObject(raw)
            obj.optBoolean("isTestSession", false) && hasActiveUnsnoozedSession(context)
        } catch (_: Exception) {
            false
        }
    }

    @Synchronized
    fun enqueuePendingEvent(context: Context, event: JSONObject) {
        val raw = prefs(context).getString(KEY_PENDING_EVENTS, "[]") ?: "[]"
        val arr = try {
            JSONArray(raw)
        } catch (_: Exception) {
            JSONArray()
        }
        arr.put(event)
        prefs(context).edit().putString(KEY_PENDING_EVENTS, arr.toString()).commit()
    }

    @Synchronized
    fun consumePendingEvents(context: Context): List<Map<String, Any?>> {
        val raw = prefs(context).getString(KEY_PENDING_EVENTS, "[]") ?: "[]"
        prefs(context).edit().putString(KEY_PENDING_EVENTS, "[]").commit()
        val arr = try {
            JSONArray(raw)
        } catch (_: Exception) {
            return emptyList()
        }
        val out = mutableListOf<Map<String, Any?>>()
        for (i in 0 until arr.length()) {
            val obj = arr.optJSONObject(i) ?: continue
            val map = mutableMapOf<String, Any?>()
            val keys = obj.keys()
            while (keys.hasNext()) {
                val k = keys.next()
                val v = obj.get(k)
                if (v is JSONArray) {
                    val list = mutableListOf<Any?>()
                    for (j in 0 until v.length()) list.add(v.get(j))
                    map[k] = list
                } else {
                    map[k] = v
                }
            }
            out.add(map)
        }
        return out
    }

    private fun getAlarmsMap(context: Context): JSONObject {
        val raw = prefs(context).getString(KEY_ALARMS, "{}") ?: "{}"
        return try {
            JSONObject(raw)
        } catch (_: Exception) {
            JSONObject()
        }
    }

    private fun getTriggerTimesMap(context: Context): JSONObject {
        val raw = prefs(context).getString(KEY_TRIGGER_TIMES, "{}") ?: "{}"
        return try {
            JSONObject(raw)
        } catch (_: Exception) {
            JSONObject()
        }
    }
}
