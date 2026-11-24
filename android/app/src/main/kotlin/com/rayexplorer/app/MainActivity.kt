package com.rayexplorer.app

import android.hardware.GeomagneticField
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "ray_explorer/geomagnetic")
            .setMethodCallHandler { call, result ->
                if (call.method != "declination") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val latitude = call.argument<Number>("latitude")?.toFloat()
                val longitude = call.argument<Number>("longitude")?.toFloat()
                val altitude = call.argument<Number>("altitude")?.toFloat()
                if (latitude == null || longitude == null || altitude == null ||
                    !latitude.isFinite() || !longitude.isFinite() || !altitude.isFinite() ||
                    latitude !in -90f..90f || longitude !in -180f..180f
                ) {
                    result.error("invalid_position", "A valid location is required", null)
                    return@setMethodCallHandler
                }
                try {
                    val field = GeomagneticField(latitude, longitude, altitude, System.currentTimeMillis())
                    val degrees = field.declination.toDouble()
                    if (degrees.isFinite()) {
                        result.success(degrees)
                    } else {
                        result.error("invalid_declination", "Declination is unavailable", null)
                    }
                } catch (error: Exception) {
                    result.error("declination_failed", error.message, null)
                }
            }
    }
}
