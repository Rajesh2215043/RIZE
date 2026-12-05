package com.rize.alarm.rize

import android.content.Intent
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.widget.Toast
import android.window.OnBackInvokedCallback
import android.window.OnBackInvokedDispatcher
import com.rize.alarm.rize.alarm.AlarmActivity
import com.rize.alarm.rize.alarm.RizeAlarmStore
import com.rize.alarm.rize.services.AlarmAudioEngine
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {

    private var channelHandler: RizeChannelHandler? = null
    private var ringBackLocked = false
    private var backCallback: OnBackInvokedCallback? = null
    private var isInForeground = false
    private val handler = Handler(Looper.getMainLooper())

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        channelHandler = RizeChannelHandler(
            activity = this,
            onRingLockChanged = { locked ->
                updateRingBackLock(locked)
            }
        ).also {
            it.attach(flutterEngine)
        }
    }

    override fun onResume() {
        super.onResume()
        isInForeground = true
        handler.removeCallbacksAndMessages(null)
        if (AlarmActivity.isActivityRunning || AlarmActivity.isLaunchPending) {
            updateRingBackLock(false)
        } else {
            updateRingBackLock(RizeAlarmStore.hasActiveUnsnoozedSession(this))
        }
    }

    override fun onPause() {
        isInForeground = false
        super.onPause()
    }

    fun updateRingBackLock(locked: Boolean) {
        val shouldLock = locked &&
            !AlarmActivity.isActivityRunning &&
            !AlarmActivity.isLaunchPending &&
            RizeAlarmStore.hasActiveUnsnoozedSession(this)
        if (shouldLock == ringBackLocked) return
        ringBackLocked = shouldLock

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            if (shouldLock) {
                val cb = OnBackInvokedCallback {
                    if (!AlarmActivity.isActivityRunning &&
                        RizeAlarmStore.hasActiveUnsnoozedSession(this)
                    ) {
                        Toast.makeText(
                            this,
                            "Solve the challenge to dismiss the alarm.",
                            Toast.LENGTH_SHORT
                        ).show()
                    } else {
                        updateRingBackLock(false)
                    }
                }
                backCallback = cb
                onBackInvokedDispatcher.registerOnBackInvokedCallback(
                    OnBackInvokedDispatcher.PRIORITY_OVERLAY,
                    cb
                )
            } else {
                backCallback?.let {
                    try {
                        onBackInvokedDispatcher.unregisterOnBackInvokedCallback(it)
                    } catch (_: Exception) {
                    }
                }
                backCallback = null
            }
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onBackPressed() {
        if (!AlarmActivity.isActivityRunning &&
            RizeAlarmStore.hasActiveUnsnoozedSession(this)
        ) {
            Toast.makeText(
                this,
                "Solve the challenge to dismiss the alarm.",
                Toast.LENGTH_SHORT
            ).show()
            return
        }
        super.onBackPressed()
    }

    override fun onUserLeaveHint() {
        super.onUserLeaveHint()
        // Never fight AlarmActivity when a real alarm launches over MainActivity!
        if (AlarmActivity.isActivityRunning || AlarmActivity.isLaunchPending || !ringBackLocked) {
            return
        }
        if (RizeAlarmStore.hasActiveUnsnoozedSession(this) &&
            Settings.canDrawOverlays(this)
        ) {
            handler.removeCallbacksAndMessages(null)
            handler.postDelayed({
                if (!isFinishing &&
                    !isDestroyed &&
                    !isInForeground &&
                    !hasWindowFocus() &&
                    !AlarmActivity.isActivityRunning &&
                    !AlarmActivity.isLaunchPending &&
                    ringBackLocked &&
                    RizeAlarmStore.hasActiveUnsnoozedSession(this)
                ) {
                    val intent = Intent(this, MainActivity::class.java).apply {
                        addFlags(
                            Intent.FLAG_ACTIVITY_NEW_TASK or
                                Intent.FLAG_ACTIVITY_REORDER_TO_FRONT or
                                Intent.FLAG_ACTIVITY_SINGLE_TOP
                        )
                    }
                    startActivity(intent)
                }
            }, 260L)
        }
    }

    override fun onStop() {
        AlarmAudioEngine.stopPreview()
        super.onStop()
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        channelHandler?.onRequestPermissionsResult(requestCode, grantResults)
    }

    override fun onDestroy() {
        isInForeground = false
        handler.removeCallbacksAndMessages(null)
        updateRingBackLock(false)
        AlarmAudioEngine.stopPreview()
        channelHandler?.detach()
        super.onDestroy()
    }
}
