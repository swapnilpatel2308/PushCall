package com.example.fakecall.fake_call_app

import androidx.lifecycle.ProcessLifecycleOwner
import com.google.firebase.messaging.FirebaseMessagingService
import com.google.firebase.messaging.RemoteMessage
import org.json.JSONObject

class FakeCallFirebaseMessagingService : FirebaseMessagingService() {

    override fun onMessageReceived(message: RemoteMessage) {
        try {
            val data = message.data
            val notification = message.notification

            if (data.isEmpty() && notification == null) return

            if (ProcessLifecycleOwner.get().lifecycle.currentState.isAtLeast(
                    androidx.lifecycle.Lifecycle.State.STARTED
                )
            ) {
                return
            }

            val callerName = data["callerName"]
                ?: data["name"]
                ?: data["title"]
                ?: notification?.title
                ?: "Unknown"
            val text = data["message"]
                ?: data["text"]
                ?: data["body"]
                ?: notification?.body
                ?: ""

            val fcmData = JSONObject().apply {
                for ((key, value) in data) {
                    put(key, value)
                }
                if (!has("callerName") && !notification?.title.isNullOrBlank()) {
                    put("callerName", notification?.title)
                }
                if (!has("message") && !notification?.body.isNullOrBlank()) {
                    put("message", notification?.body)
                }
            }

            val payload = JSONObject().apply {
                put("type", "fake_call")
                put("source", "fcm")
                put("callerName", callerName)
                put("message", text)
                put("fcmData", fcmData)
            }.toString()

            FakeCallAlarmReceiver.showIncomingCallNotification(applicationContext, payload)
        } catch (_: Exception) {
            // Never crash the app process from an incoming FCM message.
        }
    }
}
