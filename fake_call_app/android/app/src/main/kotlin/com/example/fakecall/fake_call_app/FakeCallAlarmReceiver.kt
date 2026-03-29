package com.example.fakecall.fake_call_app

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.PowerManager
import androidx.core.app.NotificationCompat

class FakeCallAlarmReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent) {
        val payload = intent.getStringExtra(MainActivity.EXTRA_FAKE_CALL_PAYLOAD) ?: return
        showIncomingCallNotification(context, payload)
    }

    companion object {
        const val CHANNEL_ID = "fake_call_channel"
        const val NOTIFICATION_ID = 91002

        fun showIncomingCallNotification(context: Context, payload: String) {
            wakeDevice(context)
            val launchIntent = Intent(context, MainActivity::class.java).apply {
                putExtra(MainActivity.EXTRA_FAKE_CALL_PAYLOAD, payload)
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            IncomingCallRingtoneService.start(context, payload)
            context.startActivity(launchIntent)
        }

        fun cancelNotification(context: Context) {
            IncomingCallRingtoneService.stop(context)
        }

        private fun wakeDevice(context: Context) {
            val powerManager =
                context.getSystemService(Context.POWER_SERVICE) as? PowerManager ?: return
            @Suppress("DEPRECATION")
            val wakeLock = powerManager.newWakeLock(
                PowerManager.FULL_WAKE_LOCK or PowerManager.ACQUIRE_CAUSES_WAKEUP or PowerManager.ON_AFTER_RELEASE,
                "fake_call_app:incoming_call"
            )
            wakeLock.acquire(10_000L)
        }

        fun ensureChannel(context: Context) {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return

            val manager =
                context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (manager.getNotificationChannel(CHANNEL_ID) != null) return

            val channel = NotificationChannel(
                CHANNEL_ID,
                "Fake incoming calls",
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = "Shows fake incoming call alerts"
                lockscreenVisibility = Notification.VISIBILITY_PUBLIC
            }
            manager.createNotificationChannel(channel)
        }
    }
}
