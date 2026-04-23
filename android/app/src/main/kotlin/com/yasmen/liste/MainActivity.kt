package com.yasmen.liste

import android.content.Context
import android.media.AudioManager
import android.os.Build
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodCall
import com.ryanheise.audioservice.AudioServiceFragmentActivity

class MainActivity : AudioServiceFragmentActivity() {
    private val CHANNEL = "com.yasmen.liste/volume"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL
        ).setMethodCallHandler { call: MethodCall, result: MethodChannel.Result ->
            if (call.method == "getVolume") {
                try {
                    val audioManager = getSystemService(Context.AUDIO_SERVICE) as AudioManager
                    val currentVolume = audioManager.getStreamVolume(AudioManager.STREAM_MUSIC)
                    val maxVolume = audioManager.getStreamMaxVolume(AudioManager.STREAM_MUSIC)

                    val isMuted = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                        audioManager.isStreamMute(AudioManager.STREAM_MUSIC)
                    } else {
                        currentVolume == 0
                    }

                    if (isMuted && currentVolume == 0) {
                        result.success(0.0)
                    } else {
                        val volumePercentage = if (maxVolume > 0) {
                            currentVolume.toDouble() / maxVolume.toDouble()
                        } else {
                            0.0
                        }
                        result.success(volumePercentage)
                    }
                } catch (e: Exception) {
                    result.success(1.0)
                }
            } else {
                result.notImplemented()
            }
        }
    }
}
