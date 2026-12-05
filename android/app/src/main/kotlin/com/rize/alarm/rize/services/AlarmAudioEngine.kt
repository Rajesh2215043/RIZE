package com.rize.alarm.rize.services

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioDeviceInfo
import android.media.AudioManager
import android.media.MediaPlayer
import android.media.ToneGenerator
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.VibrationAttributes
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import com.rize.alarm.rize.R
import java.io.File
import kotlin.math.ceil

object AlarmAudioEngine {
    private var mediaPlayer: MediaPlayer? = null
    private var previewPlayer: MediaPlayer? = null
    private var rampHandler: Handler? = null
    private var rampRunnable: Runnable? = null

    private var savedStreamVolume: Int? = null
    private var activeTargetVolume: Float = 0.85f
    private var activeVibrate: Boolean = true
    private var activeVibrationPattern: String = "pulse"
    private var isChallengeSuppressed: Boolean = false

    fun startAlarmPlayback(
        context: Context,
        soundId: String,
        customUri: String?,
        targetVolume: Float,
        gradualVolume: Boolean,
        vibrate: Boolean,
        vibrationPattern: String = "pulse",
        useBuiltInSpeaker: Boolean = true,
        enforceVolumeFloor: Boolean = true,
        minVolumeFloorPercent: Int = 60
    ) {
        stopPreview()
        stopAlarmPlayback(context)

        activeTargetVolume = targetVolume.coerceIn(0f, 1.0f)
        activeVibrate = vibrate
        activeVibrationPattern = vibrationPattern
        isChallengeSuppressed = false

        if (activeTargetVolume > 0.01f) {
            if (enforceVolumeFloor) {
                applyAlarmVolumeFloor(context, minVolumeFloorPercent)
            }

            val clampedVol = activeTargetVolume.coerceIn(0.15f, 1.0f)
            val initialVol = if (gradualVolume) (clampedVol * 0.15f) else clampedVol

            val attrs = AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_ALARM)
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                .build()

            val player = createPlayer(
                context = context,
                soundId = soundId,
                customUri = customUri,
                attrs = attrs,
                looping = true,
                useBuiltInSpeaker = useBuiltInSpeaker
            )
            player?.let {
                it.setVolume(initialVol, initialVol)
                it.start()
                mediaPlayer = it
                if (gradualVolume) {
                    startVolumeRamp(it, initialVol, clampedVol)
                }
            }
        }

        if (vibrate) {
            startVibration(context, vibrationPattern)
        }
    }

    fun setChallengeAudioSuppressed(context: Context, suppressed: Boolean) {
        if (isChallengeSuppressed == suppressed) return
        isChallengeSuppressed = suppressed
        val player = mediaPlayer
        if (suppressed) {
            rampRunnable?.let { rampHandler?.removeCallbacks(it) }
            try {
                player?.setVolume(0.0f, 0.0f)
            } catch (_: Exception) {
            }
            stopVibration(context)
        } else {
            val fullVol = activeTargetVolume.coerceIn(0.25f, 1.0f)
            try {
                player?.setVolume(fullVol, fullVol)
                if (player != null && !player.isPlaying) {
                    player.start()
                }
            } catch (_: Exception) {
            }
            if (activeVibrate) {
                startVibration(context, activeVibrationPattern)
            }
        }
    }

    fun playChallengeFeedback(correct: Boolean) {
        try {
            val toneType = if (correct) {
                ToneGenerator.TONE_PROP_ACK
            } else {
                ToneGenerator.TONE_PROP_NACK
            }
            val tg = ToneGenerator(AudioManager.STREAM_MUSIC, 65)
            tg.startTone(toneType, 120)
            Handler(Looper.getMainLooper()).postDelayed({
                try {
                    tg.release()
                } catch (_: Exception) {
                }
            }, 220L)
        } catch (_: Exception) {
        }
    }

    private fun applyAlarmVolumeFloor(context: Context, minPercent: Int) {
        try {
            val am = context.getSystemService(Context.AUDIO_SERVICE) as? AudioManager ?: return
            val maxVol = am.getStreamMaxVolume(AudioManager.STREAM_ALARM)
            if (maxVol <= 0) return
            val curVol = am.getStreamVolume(AudioManager.STREAM_ALARM)
            val floorVol = ceil(maxVol * (minPercent.coerceIn(10, 100) / 100.0)).toInt()
                .coerceIn(1, maxVol)
            if (curVol < floorVol) {
                if (savedStreamVolume == null) {
                    savedStreamVolume = curVol
                }
                am.setStreamVolume(AudioManager.STREAM_ALARM, floorVol, 0)
            }
        } catch (_: Exception) {
            // Policy/DND restrictions on some OEM devices
        }
    }

    private fun restoreAlarmStreamVolume(context: Context) {
        val prev = savedStreamVolume ?: return
        savedStreamVolume = null
        try {
            val am = context.getSystemService(Context.AUDIO_SERVICE) as? AudioManager ?: return
            am.setStreamVolume(AudioManager.STREAM_ALARM, prev, 0)
        } catch (_: Exception) {
        }
    }

    fun stopAlarmPlayback(context: Context) {
        rampRunnable?.let { rampHandler?.removeCallbacks(it) }
        rampRunnable = null
        rampHandler = null
        isChallengeSuppressed = false

        try {
            mediaPlayer?.stop()
        } catch (_: Exception) {
        }
        try {
            mediaPlayer?.release()
        } catch (_: Exception) {
        }
        mediaPlayer = null

        stopVibration(context)
        restoreAlarmStreamVolume(context)
    }

    fun startPreview(context: Context, soundId: String, customUri: String?, volume: Float) {
        stopPreview()
        val attrs = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_MEDIA)
            .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
            .build()

        val player = createPlayer(
            context = context,
            soundId = soundId,
            customUri = customUri,
            attrs = attrs,
            looping = true,
            useBuiltInSpeaker = false
        ) ?: throw IllegalStateException("Audio file could not be loaded.")
        val v = volume.coerceIn(0.1f, 1.0f)
        player.setVolume(v, v)
        player.start()
        previewPlayer = player
    }

    fun stopPreview() {
        try {
            previewPlayer?.stop()
        } catch (_: Exception) {
        }
        try {
            previewPlayer?.release()
        } catch (_: Exception) {
        }
        previewPlayer = null
    }

    fun previewVibration(context: Context, patternId: String) {
        val vibrator = getVibrator(context) ?: return
        if (!vibrator.hasVibrator()) return
        vibrator.cancel()
        val pattern = waveformFor(patternId)
        val effect = VibrationEffect.createWaveform(pattern, -1)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            val attrs = VibrationAttributes.Builder()
                .setUsage(VibrationAttributes.USAGE_ALARM)
                .build()
            vibrator.vibrate(effect, attrs)
        } else {
            @Suppress("DEPRECATION")
            vibrator.vibrate(effect)
        }
    }

    private fun applySpeakerRoutingIfEnabled(
        context: Context,
        player: MediaPlayer,
        useBuiltInSpeaker: Boolean
    ) {
        if (!useBuiltInSpeaker || Build.VERSION.SDK_INT < Build.VERSION_CODES.P) return
        try {
            val am = context.getSystemService(Context.AUDIO_SERVICE) as? AudioManager ?: return
            val speaker = am.getDevices(AudioManager.GET_DEVICES_OUTPUTS)
                .firstOrNull { it.type == AudioDeviceInfo.TYPE_BUILTIN_SPEAKER }
            if (speaker != null) {
                player.setPreferredDevice(speaker)
            }
        } catch (_: Exception) {
        }
    }

    private fun createPlayer(
        context: Context,
        soundId: String,
        customUri: String?,
        attrs: AudioAttributes,
        looping: Boolean,
        useBuiltInSpeaker: Boolean
    ): MediaPlayer? {
        if (soundId == "custom" && !customUri.isNullOrBlank()) {
            try {
                val p = MediaPlayer().apply {
                    setAudioAttributes(attrs)
                    when {
                        customUri.startsWith("/") -> {
                            val file = File(customUri)
                            if (!file.exists()) throw IllegalStateException("Missing file")
                            setDataSource(customUri)
                        }
                        customUri.startsWith("file://") -> {
                            val path = Uri.parse(customUri).path
                                ?: throw IllegalStateException("Invalid file URI")
                            setDataSource(path)
                        }
                        else -> {
                            setDataSource(context, Uri.parse(customUri))
                        }
                    }
                    isLooping = looping
                    applySpeakerRoutingIfEnabled(context, this, useBuiltInSpeaker)
                    prepare()
                }
                return p
            } catch (_: Exception) {
                // Fallback to built-in raw resource so alarm never fails silently
            }
        }

        val rawResId = resolveRawResource(soundId)
        return try {
            val afd = context.resources.openRawResourceFd(rawResId) ?: return null
            MediaPlayer().apply {
                setAudioAttributes(attrs)
                setDataSource(afd.fileDescriptor, afd.startOffset, afd.length)
                afd.close()
                isLooping = looping
                applySpeakerRoutingIfEnabled(context, this, useBuiltInSpeaker)
                prepare()
            }
        } catch (_: Exception) {
            null
        }
    }

    private fun resolveRawResource(soundId: String): Int {
        return when (soundId) {
            "gentle_dawn_chime" -> R.raw.gentle_dawn_chime
            "gentle_warm_horizon" -> R.raw.gentle_warm_horizon
            "nature_morning_birds" -> R.raw.nature_morning_birds
            "nature_brook_breeze" -> R.raw.nature_brook_breeze
            "digital_thunder" -> R.raw.digital_thunder
            "digital_cyber_pulse" -> R.raw.digital_cyber_pulse
            "loud_brass_beacon" -> R.raw.loud_brass_beacon
            "loud_klaxon_rise" -> R.raw.loud_klaxon_rise
            "intense_hyper_siren" -> R.raw.intense_hyper_siren
            "intense_reactor_alert" -> R.raw.intense_reactor_alert
            "gradual_solar_ascent" -> R.raw.gradual_solar_ascent
            "gradual_stellar_wake" -> R.raw.gradual_stellar_wake
            else -> R.raw.digital_thunder
        }
    }

    private fun startVolumeRamp(player: MediaPlayer, startVol: Float, targetVol: Float) {
        val handler = Handler(Looper.getMainLooper())
        rampHandler = handler
        val steps = 20
        var step = 0
        val runnable = object : Runnable {
            override fun run() {
                if (isChallengeSuppressed) return
                step++
                val frac = (step.toFloat() / steps).coerceIn(0f, 1f)
                val vol = startVol + (targetVol - startVol) * frac
                try {
                    player.setVolume(vol, vol)
                } catch (_: Exception) {
                    return
                }
                if (step < steps) {
                    handler.postDelayed(this, 1000L)
                }
            }
        }
        rampRunnable = runnable
        handler.postDelayed(runnable, 1000L)
    }

    private fun waveformFor(patternId: String): LongArray {
        return when (patternId) {
            "short" -> longArrayOf(0, 180, 650)
            "medium" -> longArrayOf(0, 350, 500)
            "heartbeat" -> longArrayOf(0, 140, 110, 210, 680)
            "ticktock" -> longArrayOf(0, 90, 280, 90, 280)
            "waltz" -> longArrayOf(0, 260, 140, 120, 140, 120, 400)
            "zigzigzig" -> longArrayOf(0, 130, 90, 130, 90, 130, 360)
            "offbeat" -> longArrayOf(0, 120, 200, 320, 160, 120, 480)
            "spinning" -> longArrayOf(0, 80, 70, 110, 70, 160, 70, 220, 340)
            "siren" -> longArrayOf(0, 450, 150, 450, 150)
            "telephone" -> longArrayOf(0, 90, 60, 90, 60, 90, 60, 90, 550)
            "rapid" -> longArrayOf(0, 220, 140, 220, 140, 220, 320)
            "gentle" -> longArrayOf(0, 350, 700, 350, 700)
            else -> longArrayOf(0, 500, 350, 700, 350) // pulse / Basic
        }
    }

    private fun startVibration(context: Context, patternId: String) {
        val vibrator = getVibrator(context) ?: return
        if (!vibrator.hasVibrator()) return
        val pattern = waveformFor(patternId)
        val effect = VibrationEffect.createWaveform(pattern, 0)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            val attrs = VibrationAttributes.Builder()
                .setUsage(VibrationAttributes.USAGE_ALARM)
                .build()
            vibrator.vibrate(effect, attrs)
        } else {
            @Suppress("DEPRECATION")
            vibrator.vibrate(effect)
        }
    }

    private fun stopVibration(context: Context) {
        getVibrator(context)?.cancel()
    }

    private fun getVibrator(context: Context): Vibrator? {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val mgr = context.getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as? VibratorManager
            mgr?.defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            context.getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
        }
    }
}
