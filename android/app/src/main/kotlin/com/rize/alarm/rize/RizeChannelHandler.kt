package com.rize.alarm.rize

import android.Manifest
import android.app.Activity
import android.app.KeyguardManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import com.rize.alarm.rize.alarm.AlarmActivity
import com.rize.alarm.rize.alarm.AlarmCalculatorNative
import com.rize.alarm.rize.alarm.AlarmScheduler
import com.rize.alarm.rize.alarm.RizeAlarmStore
import com.rize.alarm.rize.permissions.RizePermissionHelper
import com.rize.alarm.rize.services.AlarmAudioEngine
import com.rize.alarm.rize.services.AlarmForegroundService
import com.rize.alarm.rize.widget.RizeAlarmWidgetProvider
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject

class RizeChannelHandler(
    private val activity: Activity,
    private val onExitAlarmScreen: (() -> Unit)? = null,
    private val onRingLockChanged: ((Boolean) -> Unit)? = null
) : MethodChannel.MethodCallHandler {

    companion object {
        private const val METHOD_CHANNEL = "com.rize.alarm.rize/alarm_engine"
        private const val EVENT_CHANNEL = "com.rize.alarm.rize/alarm_events"
        private const val REQ_NOTIFICATIONS = 7001
        private const val REQ_CAMERA = 7002
    }

    private var methodChannel: MethodChannel? = null
    private var eventChannel: EventChannel? = null
    private var pendingNotifResult: MethodChannel.Result? = null
    private var pendingCameraResult: MethodChannel.Result? = null
    private val mainHandler = Handler(Looper.getMainLooper())

    fun attach(engine: FlutterEngine) {
        methodChannel = MethodChannel(engine.dartExecutor.binaryMessenger, METHOD_CHANNEL).apply {
            setMethodCallHandler(this@RizeChannelHandler)
        }
        eventChannel = EventChannel(engine.dartExecutor.binaryMessenger, EVENT_CHANNEL).apply {
            setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    AlarmForegroundService.addEventListener(this@RizeChannelHandler) { evt ->
                        mainHandler.post { events?.success(evt) }
                    }
                }

                override fun onCancel(arguments: Any?) {
                    AlarmForegroundService.removeEventListener(this@RizeChannelHandler)
                }
            })
        }
    }

    fun detach() {
        methodChannel?.setMethodCallHandler(null)
        eventChannel?.setStreamHandler(null)
        AlarmForegroundService.removeEventListener(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "scheduleAlarm" -> {
                val alarmJson = call.argument<String>("alarmJson")
                val triggerTime = call.argument<Number>("triggerTimeMillis")?.toLong()
                if (alarmJson == null || triggerTime == null) {
                    result.error("INVALID_ARGS", "Missing alarmJson or triggerTimeMillis", null)
                    return
                }
                val outcome = AlarmScheduler.scheduleAlarm(activity, alarmJson, triggerTime)
                result.success(
                    mapOf(
                        "success" to outcome.success,
                        "scheduledExact" to outcome.scheduledExact,
                        "error" to outcome.error
                    )
                )
            }

            "cancelAlarm" -> {
                val alarmId = call.argument<String>("alarmId") ?: ""
                val nativeId = call.argument<Number>("nativeId")?.toInt() ?: 0
                AlarmScheduler.cancelAlarm(activity, alarmId, nativeId)
                RizeAlarmStore.removeAlarm(activity, alarmId)
                RizeAlarmWidgetProvider.refreshAllWidgets(activity)
                result.success(true)
            }

            "syncAllAlarms" -> {
                val alarmsJson = call.argument<List<String>>("alarmsJson") ?: emptyList()
                RizeAlarmStore.syncAllAlarms(activity, alarmsJson)
                AlarmScheduler.rescheduleAllFromStore(activity)
                RizeAlarmWidgetProvider.refreshAllWidgets(activity)
                result.success(true)
            }

            "syncNativeSettings" -> {
                val settingsJson = call.argument<String>("settingsJson") ?: "{}"
                RizeAlarmStore.saveNativeSettings(activity, settingsJson)
                RizeAlarmWidgetProvider.refreshAllWidgets(activity)
                result.success(true)
            }

            "getStoredAlarms" -> {
                val list = RizeAlarmStore.getAllAlarms(activity).map { it.toString() }
                result.success(list)
            }

            "triggerTestAlarm" -> {
                val alarmJson = call.argument<String>("alarmJson")
                if (alarmJson == null) {
                    result.error("INVALID_ARGS", "Missing alarmJson", null)
                    return
                }
                val serviceIntent = Intent(activity, AlarmForegroundService::class.java).apply {
                    action = AlarmForegroundService.ACTION_START
                    putExtra(AlarmForegroundService.EXTRA_ALARM_JSON, alarmJson)
                    putExtra(AlarmForegroundService.EXTRA_IS_TEST, true)
                }
                ContextCompat.startForegroundService(activity, serviceIntent)
                mainHandler.postDelayed({ onRingLockChanged?.invoke(true) }, 150L)
                result.success(true)
            }

            "getActiveSession" -> {
                result.success(RizeAlarmStore.getActiveSession(activity))
            }

            "saveActiveSession" -> {
                val sessionJson = call.argument<String>("sessionJson")
                RizeAlarmStore.saveActiveSession(activity, sessionJson)
                result.success(true)
            }

            "completeActiveAlarm" -> {
                val alarmId = call.argument<String>("alarmId")
                val wasTestSession = RizeAlarmStore.isTestSessionActive(activity)
                val activeAlarmJson = RizeAlarmStore.getActiveAlarmJson(activity)
                    ?: alarmId?.let { RizeAlarmStore.getAlarmById(activity, it)?.toString() }

                stopActiveForegroundAlarm()
                RizeAlarmStore.saveActiveSession(activity, null)
                RizeAlarmStore.saveActiveAlarmJson(activity, null)
                onRingLockChanged?.invoke(false)

                if (!alarmId.isNullOrEmpty()) {
                    ensureRecurringRescheduled(alarmId)
                }

                if (!wasTestSession &&
                    activeAlarmJson != null &&
                    RizeAlarmStore.postWakeCheckEnabled(activity)
                ) {
                    val delayMin = RizeAlarmStore.postWakeCheckDelayMinutes(activity)
                    AlarmScheduler.schedulePostWakeCheck(activity, activeAlarmJson, delayMin)
                } else {
                    AlarmScheduler.cancelPostWakeChecks(activity)
                }

                RizeAlarmWidgetProvider.refreshAllWidgets(activity)
                result.success(true)
            }

            "emergencyStopActiveAlarm" -> {
                val alarmId = call.argument<String>("alarmId")
                stopActiveForegroundAlarm()
                AlarmScheduler.cancelPostWakeChecks(activity)
                RizeAlarmStore.saveActiveSession(activity, null)
                RizeAlarmStore.saveActiveAlarmJson(activity, null)
                onRingLockChanged?.invoke(false)
                if (!alarmId.isNullOrEmpty()) {
                    ensureRecurringRescheduled(alarmId)
                }
                RizeAlarmWidgetProvider.refreshAllWidgets(activity)
                result.success(true)
            }

            "snoozeActiveAlarm" -> {
                val alarmId = call.argument<String>("alarmId") ?: ""
                val durationMinutes = call.argument<Number>("durationMinutes")?.toInt() ?: 5
                val snoozeUntil = System.currentTimeMillis() + durationMinutes * 60_000L

                val sessionRaw = RizeAlarmStore.getActiveSession(activity)
                if (sessionRaw != null) {
                    val sessionObj = JSONObject(sessionRaw)
                    sessionObj.put("snoozeCount", sessionObj.optInt("snoozeCount", 0) + 1)
                    sessionObj.put("isSnoozed", true)
                    sessionObj.put("snoozedUntilMillis", snoozeUntil)
                    RizeAlarmStore.saveActiveSession(activity, sessionObj.toString())
                }

                onRingLockChanged?.invoke(false)
                stopActiveForegroundAlarm()
                val alarm = RizeAlarmStore.getAlarmById(activity, alarmId)
                val nativeId = alarm?.optInt("nativeId", alarmId.hashCode() and 0x7fffffff)
                    ?: (alarmId.hashCode() and 0x7fffffff)
                AlarmScheduler.scheduleSnooze(activity, alarmId, nativeId, snoozeUntil)
                result.success(true)
            }

            "setChallengeAudioPaused" -> {
                val paused = call.argument<Boolean>("paused") ?: false
                AlarmAudioEngine.setChallengeAudioSuppressed(activity, paused)
                result.success(true)
            }

            "playChallengeSoundEffect" -> {
                val correct = call.argument<Boolean>("correct") ?: true
                AlarmAudioEngine.playChallengeFeedback(correct)
                result.success(true)
            }

            "isAlarmActivityActive" -> {
                result.success(AlarmActivity.isActivityRunning || AlarmActivity.isLaunchPending)
            }

            "setRingBackLock" -> {
                val locked = call.argument<Boolean>("locked") ?: false
                onRingLockChanged?.invoke(locked)
                result.success(true)
            }

            "exitAlarmScreen" -> {
                if (onExitAlarmScreen != null) {
                    onExitAlarmScreen.invoke()
                    result.success(true)
                } else {
                    result.success(false)
                }
            }

            "isDeviceLocked" -> {
                val km = activity.getSystemService(Context.KEYGUARD_SERVICE) as? KeyguardManager
                val locked = km?.isKeyguardLocked == true || km?.isDeviceLocked == true
                result.success(locked)
            }

            "requestUnlockPhone" -> {
                val km = activity.getSystemService(Context.KEYGUARD_SERVICE) as? KeyguardManager
                if (km == null || !km.isKeyguardLocked) {
                    result.success(true)
                    return
                }
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    km.requestDismissKeyguard(
                        activity,
                        object : KeyguardManager.KeyguardDismissCallback() {
                            override fun onDismissSucceeded() {
                                mainHandler.post { result.success(true) }
                            }

                            override fun onDismissCancelled() {
                                mainHandler.post { result.success(false) }
                            }

                            override fun onDismissError() {
                                mainHandler.post { result.success(false) }
                            }
                        }
                    )
                } else {
                    result.success(false)
                }
            }

            "consumePendingNativeEvents" -> {
                result.success(RizeAlarmStore.consumePendingEvents(activity))
            }

            "previewSound" -> {
                val soundId = call.argument<String>("soundId") ?: "digital_thunder"
                val customUri = call.argument<String>("customUri")
                val volume = call.argument<Number>("volume")?.toFloat() ?: 0.75f
                try {
                    AlarmAudioEngine.startPreview(activity, soundId, customUri, volume)
                    result.success(true)
                } catch (e: Exception) {
                    result.error("AUDIO_ERROR", e.message, null)
                }
            }

            "stopSoundPreview" -> {
                AlarmAudioEngine.stopPreview()
                result.success(true)
            }

            "previewVibration" -> {
                val pattern = call.argument<String>("pattern") ?: "pulse"
                AlarmAudioEngine.previewVibration(activity, pattern)
                result.success(true)
            }

            "scheduleBedtimeReminder" -> {
                val enabled = call.argument<Boolean>("enabled") ?: false
                val hour = call.argument<Number>("hour")?.toInt() ?: 22
                val minute = call.argument<Number>("minute")?.toInt() ?: 0
                AlarmScheduler.scheduleReminder(activity, isBedtime = true, enabled, hour, minute)
                result.success(true)
            }

            "scheduleMorningRoutineReminder" -> {
                val enabled = call.argument<Boolean>("enabled") ?: false
                val hour = call.argument<Number>("hour")?.toInt() ?: 6
                val minute = call.argument<Number>("minute")?.toInt() ?: 0
                AlarmScheduler.scheduleReminder(activity, isBedtime = false, enabled, hour, minute)
                result.success(true)
            }

            "checkAllPermissions" -> {
                result.success(RizePermissionHelper.checkAllPermissions(activity))
            }

            "requestNotificationPermission" -> {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                    val granted = ContextCompat.checkSelfPermission(
                        activity,
                        Manifest.permission.POST_NOTIFICATIONS
                    ) == PackageManager.PERMISSION_GRANTED
                    if (granted) {
                        result.success(true)
                    } else {
                        pendingNotifResult = result
                        ActivityCompat.requestPermissions(
                            activity,
                            arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                            REQ_NOTIFICATIONS
                        )
                    }
                } else {
                    result.success(true)
                }
            }

            "requestCameraPermission" -> {
                val granted = ContextCompat.checkSelfPermission(
                    activity,
                    Manifest.permission.CAMERA
                ) == PackageManager.PERMISSION_GRANTED
                if (granted) {
                    result.success(true)
                } else {
                    pendingCameraResult = result
                    ActivityCompat.requestPermissions(
                        activity,
                        arrayOf(Manifest.permission.CAMERA),
                        REQ_CAMERA
                    )
                }
            }

            "openPermissionSettings" -> {
                val type = call.argument<String>("type") ?: "appDetails"
                RizePermissionHelper.openSettingsForType(activity, type)
                result.success(true)
            }

            else -> result.notImplemented()
        }
    }

    private fun stopActiveForegroundAlarm() {
        val stopIntent = Intent(activity, AlarmForegroundService::class.java).apply {
            action = AlarmForegroundService.ACTION_STOP
        }
        activity.startService(stopIntent)
        AlarmAudioEngine.stopAlarmPlayback(activity)
    }

    private fun ensureRecurringRescheduled(alarmId: String) {
        val alarm = RizeAlarmStore.getAlarmById(activity, alarmId) ?: return
        if (!alarm.optBoolean("isEnabled", false)) return
        val next = AlarmCalculatorNative.nextTriggerTimeMillis(
            alarm,
            System.currentTimeMillis() + 5_000L
        )
        if (next != null) {
            AlarmScheduler.scheduleAlarm(activity, alarm.toString(), next)
        }
    }

    fun onRequestPermissionsResult(requestCode: Int, grantResults: IntArray) {
        val granted = grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED
        when (requestCode) {
            REQ_NOTIFICATIONS -> {
                pendingNotifResult?.success(granted)
                pendingNotifResult = null
            }
            REQ_CAMERA -> {
                pendingCameraResult?.success(granted)
                pendingCameraResult = null
            }
        }
    }
}
