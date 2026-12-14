package com.example.flutter_application_mi_ficha

import android.media.AudioAttributes
import android.media.RingtoneManager
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "mificha/device_info"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                if (call.method == "getAndroidId") {
                    val androidId = Settings.Secure.getString(
                        contentResolver,
                        Settings.Secure.ANDROID_ID
                    )
                    if (!androidId.isNullOrBlank()) {
                        result.success(androidId)
                    } else {
                        result.error("UNAVAILABLE", "No se pudo obtener el Android ID", null)
                    }
                } else {
                    result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "mificha/ticket_call")
            .setMethodCallHandler { call, result ->
                if (call.method != "play") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                try {
                    val uri = RingtoneManager.getActualDefaultRingtoneUri(
                        this, RingtoneManager.TYPE_NOTIFICATION
                    )
                    if (uri != null) {
                        RingtoneManager.getRingtone(this, uri)?.apply {
                            audioAttributes = AudioAttributes.Builder()
                                .setUsage(AudioAttributes.USAGE_NOTIFICATION_EVENT)
                                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                                .build()
                            play()
                        }
                    }
                    result.success(null)
                } catch (error: RuntimeException) {
                    result.error("CALL_SOUND_UNAVAILABLE", error.message, null)
                }
            }
    }
}
