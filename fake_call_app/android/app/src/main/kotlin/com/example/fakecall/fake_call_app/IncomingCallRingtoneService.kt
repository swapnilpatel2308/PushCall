package com.example.fakecall.fake_call_app

import android.app.Notification
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.media.Ringtone
import android.media.RingtoneManager
import android.os.Build
import android.os.IBinder
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat
import org.json.JSONObject

class IncomingCallRingtoneService : Service() {

    private var ringtone: Ringtone? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val payload = intent?.getStringExtra(MainActivity.EXTRA_FAKE_CALL_PAYLOAD)
        if (payload.isNullOrEmpty()) {
            stopSelf()
            return START_NOT_STICKY
        }

        FakeCallAlarmReceiver.ensureChannel(this)
        startForeground(
            FakeCallAlarmReceiver.NOTIFICATION_ID,
            buildIncomingNotification(this, payload)
        )
        playRingtone()
        return START_STICKY
    }

    override fun onDestroy() {
        stopRingtone()
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    private fun playRingtone() {
        if (ringtone != null) return
        val uri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_RINGTONE)
            ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
        val activeRingtone = RingtoneManager.getRingtone(this, uri)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            activeRingtone?.isLooping = true
        }
        activeRingtone?.play()
        ringtone = activeRingtone
    }

    private fun stopRingtone() {
        ringtone?.stop()
        ringtone = null
    }

    companion object {
        fun start(context: Context, payload: String) {
            val intent = Intent(context, IncomingCallRingtoneService::class.java).apply {
                putExtra(MainActivity.EXTRA_FAKE_CALL_PAYLOAD, payload)
            }
            ContextCompat.startForegroundService(context, intent)
        }

        fun stop(context: Context) {
            context.stopService(Intent(context, IncomingCallRingtoneService::class.java))
            val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            manager.cancel(FakeCallAlarmReceiver.NOTIFICATION_ID)
        }

        private fun buildIncomingNotification(context: Context, payload: String): Notification {
            val callerName = runCatching {
                JSONObject(payload).optString("callerName", "Incoming call")
            }.getOrDefault("Incoming call")
            val message = runCatching {
                JSONObject(payload).optString("message", "Tap to answer")
            }.getOrDefault("Tap to answer")

            val launchIntent = Intent(context, MainActivity::class.java).apply {
                putExtra(MainActivity.EXTRA_FAKE_CALL_PAYLOAD, payload)
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val launchPendingIntent = PendingIntent.getActivity(
                context,
                FakeCallAlarmReceiver.NOTIFICATION_ID,
                launchIntent,
                pendingIntentFlags(PendingIntent.FLAG_UPDATE_CURRENT)
            )

            return NotificationCompat.Builder(context, FakeCallAlarmReceiver.CHANNEL_ID)
                .setSmallIcon(android.R.drawable.sym_call_incoming)
                .setContentTitle(callerName)
                .setContentText(if (message.isBlank()) "Tap to answer" else message)
                .setCategory(NotificationCompat.CATEGORY_CALL)
                .setPriority(NotificationCompat.PRIORITY_MAX)
                .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
                .setColor(0xFF0B6E79.toInt())
                .setColorized(true)
                .setAutoCancel(true)
                .setOngoing(true)
                .setFullScreenIntent(launchPendingIntent, true)
                .setContentIntent(launchPendingIntent)
                .build()
        }

        private fun pendingIntentFlags(baseFlags: Int): Int {
            return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                baseFlags or PendingIntent.FLAG_IMMUTABLE
            } else {
                baseFlags
            }
        }
    }
}
