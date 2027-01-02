package com.warmhandongne.msg

import android.content.pm.ActivityInfo
import android.content.pm.PackageManager
import android.content.Context
import android.content.ComponentName
import android.content.Intent
import android.content.res.Configuration
import android.net.Uri
import android.provider.Settings
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.Bundle
import android.util.DisplayMetrics
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.android.FlutterActivity
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val appIconChannel = "mosigame/app_icon"
    private var motionChannel: EventChannel? = null
    private var motionListener: SensorEventListener? = null

    // TV는 1080p여도 540dp로 알려져 휴대폰 화면이 됩니다. 태블릿과 같은 크기로 보이게
    // 배율을 맞추면 로비와 게임판을 그대로 쓸 수 있습니다.
    override fun attachBaseContext(newBase: Context) {
        super.attachBaseContext(newBase)
        if (!isTv(newBase)) return
        val metrics = newBase.resources.displayMetrics
        val shortSide = minOf(metrics.widthPixels, metrics.heightPixels)
        val longSide = maxOf(metrics.widthPixels, metrics.heightPixels)
        applyOverrideConfiguration(
            Configuration().apply {
                densityDpi = shortSide * DisplayMetrics.DENSITY_DEFAULT / TV_SHORT_SIDE_DP
                smallestScreenWidthDp = TV_SHORT_SIDE_DP
                screenHeightDp = TV_SHORT_SIDE_DP
                screenWidthDp = longSide * TV_SHORT_SIDE_DP / shortSide
            },
        )
    }

    // Dart의 main이 첫 화면을 그리기 전에 TV인지 알 수 있게 넘깁니다.
    override fun getDartEntrypointArgs(): List<String>? =
        if (isTv(this)) listOf(TV_ARGUMENT) else super.getDartEntrypointArgs()

    private fun isTv(context: Context) =
        context.packageManager.hasSystemFeature(PackageManager.FEATURE_LEANBACK)

    override fun onCreate(savedInstanceState: Bundle?) {
        // Flutter가 첫 프레임을 그린 뒤 방향을 바꾸면 시작 화면이 잠깐 세로로
        // 보입니다. 태블릿 qualifier는 Flutter와 같은 600dp 기준입니다.
        if (resources.getBoolean(R.bool.is_tablet_device)) {
            requestedOrientation = ActivityInfo.SCREEN_ORIENTATION_SENSOR_LANDSCAPE
        }
        super.onCreate(savedInstanceState)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "mosigame/camera_settings")
            .setMethodCallHandler { call, result ->
                if (call.method != "open") {
                    result.notImplemented()
                } else {
                    try {
                        startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:$packageName")))
                        result.success(null)
                    } catch (error: Exception) {
                        result.error("settings_unavailable", error.message, null)
                    }
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, appIconChannel)
            .setMethodCallHandler { call, result ->
                if (call.method != "setIcon") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val icon = call.arguments as? String ?: "default"
                val aliases = mapOf(
                    "default" to "${packageName}.MainActivityDefault",
                    "christmas" to "${packageName}.MainActivityChristmas",
                    "new-year" to "${packageName}.MainActivityNewYear",
                )
                val selected = aliases[icon] ?: aliases.getValue("default")
                try {
                    aliases.values.forEach { className ->
                        packageManager.setComponentEnabledSetting(
                            ComponentName(this, className),
                            if (className == selected) {
                                PackageManager.COMPONENT_ENABLED_STATE_ENABLED
                            } else {
                                PackageManager.COMPONENT_ENABLED_STATE_DISABLED
                            },
                            PackageManager.DONT_KILL_APP,
                        )
                    }
                    result.success(null)
                } catch (error: Exception) {
                    result.error("icon_change_failed", error.message, null)
                }
            }
        val sensorManager = getSystemService(Context.SENSOR_SERVICE) as SensorManager
        val accelerometer = sensorManager.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
        motionChannel = EventChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "mosigame/yut_motion/events",
        ).also { channel ->
            channel.setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    if (accelerometer == null || events == null) {
                        events?.error("motion_unavailable", "Accelerometer unavailable", null)
                        return
                    }
                    val listener = object : SensorEventListener {
                        override fun onSensorChanged(event: SensorEvent) {
                            events.success(listOf(event.values[0].toDouble(), event.values[1].toDouble(), event.values[2].toDouble()))
                        }

                        override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) = Unit
                    }
                    motionListener?.let(sensorManager::unregisterListener)
                    motionListener = listener
                    sensorManager.registerListener(listener, accelerometer, SensorManager.SENSOR_DELAY_GAME)
                }

                override fun onCancel(arguments: Any?) {
                    motionListener?.let(sensorManager::unregisterListener)
                    motionListener = null
                }
            })
        }
    }

    override fun onDestroy() {
        motionListener?.let { listener ->
            (getSystemService(Context.SENSOR_SERVICE) as SensorManager).unregisterListener(listener)
        }
        motionListener = null
        motionChannel?.setStreamHandler(null)
        motionChannel = null
        super.onDestroy()
    }

    private companion object {
        const val TV_SHORT_SIDE_DP = 720
        const val TV_ARGUMENT = "--tv"
    }
}
