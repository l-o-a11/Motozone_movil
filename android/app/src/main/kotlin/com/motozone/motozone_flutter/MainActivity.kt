package com.motozone.motozone_flutter

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val preferences = getSharedPreferences("time_ranking", MODE_PRIVATE)
        val key = "one_kilometer_ms"
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "motozone/time_ranking")
            .setMethodCallHandler { call, result ->
                val times = preferences.getString(key, "").orEmpty()
                    .split(',').mapNotNull { it.toLongOrNull() }.filter { it > 0 }
                when (call.method) {
                    "load" -> result.success(times.sorted().take(10))
                    "record" -> {
                        val time = (call.arguments as? Number)?.toLong()
                        if (time == null || time <= 0) {
                            result.error("INVALID_TIME", "Tiempo de carrera inválido", null)
                        } else {
                            val ranking = (times + time).sorted().take(10)
                            if (preferences.edit().putString(key, ranking.joinToString(",")).commit()) {
                                result.success(ranking)
                            } else {
                                result.error("SAVE_FAILED", "No se pudo guardar el tiempo", null)
                            }
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
