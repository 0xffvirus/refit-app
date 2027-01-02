package com.habitgame.habit_game

import android.media.AudioAttributes
import android.media.AudioManager
import android.media.SoundPool
import io.flutter.FlutterInjector
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// The app lock's system prompt needs a FragmentActivity.
class MainActivity : FlutterFragmentActivity() {
    private var pool: SoundPool? = null
    private val sounds = mutableMapOf<String, Int>()

    /// The other side is lib/services/sounds.dart.
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "dibs/sounds")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "load" -> {
                        load(call.arguments())
                        result.success(null)
                    }
                    "play" -> {
                        play(call.arguments())
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun load(files: Map<String, String>?) {
        if (pool != null || files == null) return
        val made = SoundPool.Builder()
            .setMaxStreams(4)
            .setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ASSISTANCE_SONIFICATION)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build()
            )
            .build()
        pool = made
        val loader = FlutterInjector.instance().flutterLoader()
        for ((name, file) in files) {
            assets.openFd(loader.getLookupKeyForAsset(file)).use { sounds[name] = made.load(it, 1) }
        }
    }

    private fun play(name: String?) {
        val ringer = getSystemService(AudioManager::class.java).ringerMode
        if (ringer != AudioManager.RINGER_MODE_NORMAL) return
        sounds[name]?.let { pool?.play(it, 1f, 1f, 1, 0, 1f) }
    }

    override fun onDestroy() {
        pool?.release()
        pool = null
        super.onDestroy()
    }
}
