package com.nathanatos.Cuppa

import android.content.ActivityNotFoundException
import android.content.Intent
import android.media.AudioManager
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity: FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // Alarm volume access, since timer notifications play on the alarm stream
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "cuppa_audio")
            .setMethodCallHandler { call, result ->
                val audioManager = getSystemService(AUDIO_SERVICE) as AudioManager
                when (call.method) {
                    "getAlarmVolume" -> result.success(
                        mapOf(
                            "current" to audioManager.getStreamVolume(AudioManager.STREAM_ALARM),
                            "min" to if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                                audioManager.getStreamMinVolume(AudioManager.STREAM_ALARM)
                            } else {
                                0
                            },
                        )
                    )
                    "showAlarmVolume" -> {
                        audioManager.adjustStreamVolume(
                            AudioManager.STREAM_ALARM,
                            AudioManager.ADJUST_SAME,
                            AudioManager.FLAG_SHOW_UI,
                        )
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }

        // System settings for a single notification channel (Android 8+)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "cuppa_notifications")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "hasChannelSettings" ->
                        result.success(Build.VERSION.SDK_INT >= Build.VERSION_CODES.O)
                    "openChannelSettings" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            try {
                                startActivity(
                                    Intent(Settings.ACTION_CHANNEL_NOTIFICATION_SETTINGS)
                                        .putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                                        .putExtra(
                                            Settings.EXTRA_CHANNEL_ID,
                                            call.argument<String>("channelId"),
                                        )
                                )
                            } catch (e: ActivityNotFoundException) {
                                startActivity(
                                    Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                                        .putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                                )
                            }
                        }
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
