package com.rize.alarm.rize.permissions

import android.Manifest
import android.app.AlarmManager
import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.os.Vibrator
import android.os.VibratorManager
import android.provider.Settings
import androidx.core.content.ContextCompat
import java.util.Locale

object RizePermissionHelper {

    fun checkAllPermissions(context: Context): Map<String, Any> {
        val overlay = if (Settings.canDrawOverlays(context)) "enabled" else "notEnabled"

        val notifManager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val fullScreenIntent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            if (notifManager.canUseFullScreenIntent()) "enabled" else "notEnabled"
        } else {
            "notRequired"
        }

        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val exactAlarm = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            if (alarmManager.canScheduleExactAlarms()) "enabled" else "notEnabled"
        } else {
            "notRequired"
        }

        val notifications = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            val granted = ContextCompat.checkSelfPermission(
                context,
                Manifest.permission.POST_NOTIFICATIONS
            ) == PackageManager.PERMISSION_GRANTED
            if (granted && notifManager.areNotificationsEnabled()) "enabled" else "notEnabled"
        } else {
            if (notifManager.areNotificationsEnabled()) "enabled" else "notEnabled"
        }

        val powerManager = context.getSystemService(Context.POWER_SERVICE) as PowerManager
        val batteryOpt = if (powerManager.isIgnoringBatteryOptimizations(context.packageName)) {
            "enabled"
        } else {
            "notEnabled"
        }

        val vibrator = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            (context.getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as? VibratorManager)?.defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            context.getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
        }
        val vibration = if (vibrator != null && vibrator.hasVibrator()) "enabled" else "restricted"

        val camera = if (ContextCompat.checkSelfPermission(
                context,
                Manifest.permission.CAMERA
            ) == PackageManager.PERMISSION_GRANTED
        ) {
            "enabled"
        } else {
            "notEnabled"
        }

        val coreReady = (notifications == "enabled" || notifications == "notRequired") &&
            (exactAlarm == "enabled" || exactAlarm == "notRequired")
        val backgroundOp = when {
            !coreReady -> "notEnabled"
            batteryOpt != "enabled" -> "restricted"
            else -> "enabled"
        }

        val manufacturer = Build.MANUFACTURER ?: "Android"
        return mapOf(
            "overlay" to overlay,
            "fullScreenIntent" to fullScreenIntent,
            "exactAlarm" to exactAlarm,
            "notifications" to notifications,
            "batteryOptimization" to batteryOpt,
            "vibration" to vibration,
            "camera" to camera,
            "backgroundOperation" to backgroundOp,
            "manufacturer" to manufacturer,
            "model" to (Build.MODEL ?: ""),
            "sdkInt" to Build.VERSION.SDK_INT,
            "manufacturerGuidance" to manufacturerGuidanceFor(manufacturer)
        )
    }

    fun openSettingsForType(context: Context, type: String) {
        val pkgUri = Uri.parse("package:${context.packageName}")
        val intent = when (type) {
            "overlay" -> Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION, pkgUri)
            "fullScreenIntent" -> if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                Intent(Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT, pkgUri)
            } else {
                Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).apply {
                    putExtra(Settings.EXTRA_APP_PACKAGE, context.packageName)
                }
            }
            "exactAlarm" -> if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM, pkgUri)
            } else {
                Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, pkgUri)
            }
            "notifications" -> Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).apply {
                putExtra(Settings.EXTRA_APP_PACKAGE, context.packageName)
            }
            "batteryOptimization" -> Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS)
            else -> Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, pkgUri)
        }.apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }

        try {
            context.startActivity(intent)
        } catch (_: Exception) {
            val fallback = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, pkgUri).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            context.startActivity(fallback)
        }
    }

    private fun manufacturerGuidanceFor(manufacturer: String): String {
        val m = manufacturer.lowercase(Locale.ROOT)
        return when {
            m.contains("xiaomi") || m.contains("redmi") || m.contains("poco") ->
                "On Xiaomi/MIUI devices, also check Autostart and set Battery Saver to 'No restrictions'."
            m.contains("samsung") ->
                "On Samsung One UI, ensure RIZE is not placed in 'Sleeping' or 'Deep sleeping' apps."
            m.contains("oneplus") || m.contains("oppo") || m.contains("realme") ->
                "On OnePlus/OPPO/Realme, allow background activity in App Battery Usage."
            m.contains("vivo") || m.contains("iqoo") ->
                "On Vivo/FuntouchOS, allow high background power usage for alarm reliability."
            else ->
                "Setting Battery usage to 'Unrestricted' helps prevent background delays."
        }
    }
}
