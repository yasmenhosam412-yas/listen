package com.yasmen.liste

import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.media.AudioManager
import android.net.Uri
import android.os.Build
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodCall
import com.ryanheise.audioservice.AudioServiceFragmentActivity

class MainActivity : AudioServiceFragmentActivity() {
    private val CHANNEL = "com.yasmen.liste/volume"
    private val PLAY_STORE_CHANNEL = "com.yasmen.liste/play_store"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            PLAY_STORE_CHANNEL
        ).setMethodCallHandler { call: MethodCall, result: MethodChannel.Result ->
            if (call.method == "openAppListing") {
                val packageId = call.argument<String>("packageId")
                if (packageId.isNullOrBlank()) {
                    result.error("INVALID", "packageId is required", null)
                    return@setMethodCallHandler
                }
                result.success(openPlayStoreListing(packageId))
            } else {
                result.notImplemented()
            }
        }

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

    /** Opens the app install page in the Google Play Store app when available. */
    private fun openPlayStoreListing(packageId: String): Boolean {
        val marketUri = Uri.parse("market://details?id=$packageId")
        if (launchPlayStoreIntent(Intent(Intent.ACTION_VIEW, marketUri))) {
            return true
        }

        val playWebInStore = Uri.parse(
            "https://play.google.com/store/apps/details?id=$packageId"
        )
        if (launchPlayStoreIntent(Intent(Intent.ACTION_VIEW, playWebInStore))) {
            return true
        }

        return try {
            val browserIntent = Intent(Intent.ACTION_VIEW, playWebInStore).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(browserIntent)
            true
        } catch (_: ActivityNotFoundException) {
            false
        }
    }

    private fun launchPlayStoreIntent(intent: Intent): Boolean {
        return try {
            intent.setPackage("com.android.vending")
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            startActivity(intent)
            true
        } catch (_: ActivityNotFoundException) {
            false
        }
    }
}
