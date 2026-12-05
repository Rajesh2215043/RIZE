package com.rize.alarm.rize.alarm

import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.provider.Settings
import android.view.WindowManager
import android.widget.Toast
import android.window.OnBackInvokedCallback
import android.window.OnBackInvokedDispatcher
import com.rize.alarm.rize.RizeChannelHandler
import com.rize.alarm.rize.services.AlarmForegroundService
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class AlarmActivity : FlutterActivity() {

    companion object {
        @Volatile
        var isActivityRunning: Boolean = false

        @Volatile
        var isActivityInForeground: Boolean = false

        @Volatile
        var isLaunchPending: Boolean = false
    }

    private var channelHandler: RizeChannelHandler? = null
    private var backCallback: OnBackInvokedCallback? = null
    private val handler = Handler(Looper.getMainLooper())
    private var allowingExit = false

    override fun getInitialRoute(): String = "/alarm-ringing"

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        isLaunchPending = false
        isActivityRunning = true
        applyLockScreenFlags()
        registerBackLock()
        AlarmForegroundService.onAlarmStoppedCallback = {
            runOnUiThread {
                allowingExit = true
                unregisterBackLock()
            }
        }
    }

    override fun onStart() {
        super.onStart()
        isActivityRunning = true
    }

    override fun onResume() {
        super.onResume()
        isActivityInForeground = true
        handler.removeCallbacksAndMessages(null)
    }

    override fun onPause() {
        isActivityInForeground = false
        super.onPause()
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        allowingExit = false
        applyLockScreenFlags()
        if (backCallback == null) {
            registerBackLock()
        }
    }

    private fun registerBackLock() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            val cb = OnBackInvokedCallback {
                if (RizeAlarmStore.hasActiveUnsnoozedSession(this)) {
                    Toast.makeText(
                        this,
                        "Solve the challenge to dismiss the alarm.",
                        Toast.LENGTH_SHORT
                    ).show()
                } else {
                    allowingExit = true
                    finish()
                }
            }
            backCallback = cb
            onBackInvokedDispatcher.registerOnBackInvokedCallback(
                OnBackInvokedDispatcher.PRIORITY_OVERLAY,
                cb
            )
        }
    }

    private fun unregisterBackLock() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            backCallback?.let {
                try {
                    onBackInvokedDispatcher.unregisterOnBackInvokedCallback(it)
                } catch (_: Exception) {
                }
            }
            backCallback = null
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onBackPressed() {
        if (RizeAlarmStore.hasActiveUnsnoozedSession(this)) {
            Toast.makeText(
                this,
                "Solve the challenge to dismiss the alarm.",
                Toast.LENGTH_SHORT
            ).show()
            return
        }
        allowingExit = true
        super.onBackPressed()
    }

    override fun onUserLeaveHint() {
        super.onUserLeaveHint()
        val pm = getSystemService(Context.POWER_SERVICE) as? PowerManager
        val screenInteractive = pm?.isInteractive ?: true
        if (!allowingExit &&
            screenInteractive &&
            RizeAlarmStore.hasActiveUnsnoozedSession(this) &&
            Settings.canDrawOverlays(this)
        ) {
            handler.removeCallbacksAndMessages(null)
            handler.postDelayed({
                val stillInteractive =
                    (getSystemService(Context.POWER_SERVICE) as? PowerManager)?.isInteractive ?: true
                if (!isFinishing &&
                    !isDestroyed &&
                    !isActivityInForeground &&
                    !hasWindowFocus() &&
                    stillInteractive &&
                    RizeAlarmStore.hasActiveUnsnoozedSession(this)
                ) {
                    val intent = Intent(this, AlarmActivity::class.java).apply {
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

    private fun applyLockScreenFlags() {
        // Show directly on top of the lock screen without triggering Keyguard PIN/biometric prompt
        // so the user can solve the wake-up challenge immediately while locked.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(true)
            setTurnScreenOn(true)
        } else {
            @Suppress("DEPRECATION")
            window.addFlags(
                WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                    WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON
            )
        }
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        channelHandler = RizeChannelHandler(
            activity = this,
            onExitAlarmScreen = {
                runOnUiThread {
                    allowingExit = true
                    unregisterBackLock()
                    finish()
                }
            }
        ).also {
            it.attach(flutterEngine)
        }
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
        isActivityInForeground = false
        isActivityRunning = false
        isLaunchPending = false
        handler.removeCallbacksAndMessages(null)
        unregisterBackLock()
        if (AlarmForegroundService.onAlarmStoppedCallback != null) {
            AlarmForegroundService.onAlarmStoppedCallback = null
        }
        channelHandler?.detach()
        super.onDestroy()
    }
}
