package com.example.fakecall.fake_call_app

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.provider.Settings
import android.view.WindowManager
import android.app.NotificationManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Schedules alarms that start this activity with [EXTRA_FAKE_CALL_PAYLOAD] — no notification;
 * Flutter shows the incoming-call screen from the payload.
 */
class MainActivity : FlutterActivity() {

    private val channelName = "com.example.fakecall.fake_call_app/alarm"
    private val requestCode = 91002
    private var pendingPayload: String? = null
    private var methodChannel: MethodChannel? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableLockScreenVisibility()
        extractPayloadFromIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        enableLockScreenVisibility()
        val p = intent.getStringExtra(EXTRA_FAKE_CALL_PAYLOAD)
        if (p != null && p.isNotEmpty()) {
            pendingPayload = p
            dispatchPayloadToFlutter(p)
        }
    }

    private fun extractPayloadFromIntent(intent: Intent?) {
        val p = intent?.getStringExtra(EXTRA_FAKE_CALL_PAYLOAD)
        if (p != null && p.isNotEmpty()) {
            pendingPayload = p
        }
    }

    private fun enableLockScreenVisibility() {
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
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        methodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName).also { ch ->
            ch.setMethodCallHandler { call, result ->
                when (call.method) {
                    "scheduleAlarm" -> {
                        val args = call.arguments as? Map<*, *>
                        val delayMs = (args?.get("delayMs") as? Number)?.toLong() ?: 0L
                        val payload = args?.get("payload") as? String ?: ""
                        scheduleAlarm(delayMs, payload)
                        result.success(true)
                    }
                    "consumeInitialPayload" -> {
                        result.success(consumeInitialPayload())
                    }
                    "canScheduleExactAlarms" -> {
                        result.success(canScheduleExactAlarms())
                    }
                    "openExactAlarmSettings" -> {
                        openExactAlarmSettings()
                        result.success(true)
                    }
                    "canUseFullScreenIntent" -> {
                        result.success(canUseFullScreenIntent())
                    }
                    "openFullScreenIntentSettings" -> {
                        openFullScreenIntentSettings()
                        result.success(true)
                    }
                    "isIgnoringBatteryOptimizations" -> {
                        result.success(isIgnoringBatteryOptimizations())
                    }
                    "openBatteryOptimizationSettings" -> {
                        openBatteryOptimizationSettings()
                        result.success(true)
                    }
                    "cancelAlarm" -> {
                        cancelAlarm()
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
        }
        // Cold start: activity intent had extra before Dart was ready — deliver after first frame.
        pendingPayload?.let { payload ->
            Handler(Looper.getMainLooper()).post {
                dispatchPayloadToFlutter(payload)
            }
        }
    }

    private fun dispatchPayloadToFlutter(payload: String) {
        FakeCallAlarmReceiver.cancelNotification(this)
        methodChannel?.invokeMethod("onNewPayload", payload)
        pendingPayload = null
    }

    private fun consumeInitialPayload(): String? {
        val payload = pendingPayload ?: intent?.getStringExtra(EXTRA_FAKE_CALL_PAYLOAD)
        pendingPayload = null
        intent?.removeExtra(EXTRA_FAKE_CALL_PAYLOAD)
        FakeCallAlarmReceiver.cancelNotification(this)
        return payload
    }

    private fun scheduleAlarm(delayMs: Long, payload: String) {
        cancelAlarm()
        val intent = Intent(this, FakeCallAlarmReceiver::class.java).apply {
            putExtra(EXTRA_FAKE_CALL_PAYLOAD, payload)
        }
        val piFlags = PendingIntent.FLAG_UPDATE_CURRENT or
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                PendingIntent.FLAG_IMMUTABLE
            } else {
                0
            }
        val pi = PendingIntent.getBroadcast(this, requestCode, intent, piFlags)
        val am = getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val triggerAt = System.currentTimeMillis() + delayMs
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
            am.setAlarmClock(AlarmManager.AlarmClockInfo(triggerAt, pi), pi)
        } else {
            @Suppress("DEPRECATION")
            am.setExact(AlarmManager.RTC_WAKEUP, triggerAt, pi)
        }
    }

    private fun cancelAlarm() {
        val intent = Intent(this, FakeCallAlarmReceiver::class.java)
        val piFlags = PendingIntent.FLAG_UPDATE_CURRENT or
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                PendingIntent.FLAG_IMMUTABLE
            } else {
                0
            }
        val pi = PendingIntent.getBroadcast(this, requestCode, intent, piFlags)
        val am = getSystemService(Context.ALARM_SERVICE) as AlarmManager
        am.cancel(pi)
        pi.cancel()
        FakeCallAlarmReceiver.cancelNotification(this)
    }

    private fun canScheduleExactAlarms(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val am = getSystemService(Context.ALARM_SERVICE) as AlarmManager
            am.canScheduleExactAlarms()
        } else {
            true
        }
    }

    private fun openExactAlarmSettings() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return
        val intent = Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM).apply {
            data = Uri.parse("package:$packageName")
        }
        startActivity(intent)
    }

    private fun isIgnoringBatteryOptimizations(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return true
        val powerManager = getSystemService(Context.POWER_SERVICE) as PowerManager
        return powerManager.isIgnoringBatteryOptimizations(packageName)
    }

    private fun canUseFullScreenIntent(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            val notificationManager =
                getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            notificationManager.canUseFullScreenIntent()
        } else {
            true
        }
    }

    private fun openFullScreenIntentSettings() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.UPSIDE_DOWN_CAKE) return
        val intent = Intent(Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT).apply {
            data = Uri.parse("package:$packageName")
        }
        startActivity(intent)
    }

    private fun openBatteryOptimizationSettings() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return
        val intent = Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS)
        startActivity(intent)
    }

    companion object {
        const val EXTRA_FAKE_CALL_PAYLOAD = "fake_call_payload"
    }
}
