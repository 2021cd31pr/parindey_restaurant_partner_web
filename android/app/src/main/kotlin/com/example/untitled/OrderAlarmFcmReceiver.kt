package com.example.untitled

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log

class OrderAlarmFcmReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent?) {
        val extras = intent?.extras ?: return
        try {
            val recipientType = extras.getString("recipientType")?.trim()?.uppercase() ?: ""
            if (recipientType.isNotEmpty() && recipientType != "RESTAURANT") {
                return
            }

            // Respect logged-out state so logged-out devices never ring spuriously
            val prefs = context.applicationContext.getSharedPreferences(
                "FlutterSharedPreferences",
                Context.MODE_PRIVATE
            )
            val isLoggedIn = prefs.getBoolean("flutter.key_is_logged_in", false) ||
                !prefs.getString("flutter.key_restaurant_id", null).isNullOrBlank()
            if (!isLoggedIn) {
                return
            }

            val status = (extras.getString("status") ?: extras.getString("type"))
                ?.trim()
                ?.uppercase() ?: ""
            val orderId = extras.getString("orderId")?.trim()

            if (status == "PLACED" || status == "NEW") {
                val title = extras.getString("title")?.takeIf { it.isNotBlank() }
                    ?: extras.getString("gcm.notification.title")?.takeIf { it.isNotBlank() }
                    ?: "New Order Received!"
                val body = extras.getString("body")?.takeIf { it.isNotBlank() }
                    ?: extras.getString("message")?.takeIf { it.isNotBlank() }
                    ?: extras.getString("gcm.notification.body")?.takeIf { it.isNotBlank() }
                    ?: "Tap to open Parindey Partner and Accept or Reject."

                OrderAlarmService.startAlarm(context.applicationContext, orderId, title, body)
            } else if (status == "ACCEPTED" || status == "CONFIRMED" || status == "CANCELLED" || status == "REJECTED") {
                OrderAlarmService.resolveOrder(context.applicationContext, orderId)
            }
        } catch (e: Exception) {
            Log.w(TAG, "Error handling FCM broadcast in OrderAlarmFcmReceiver: ${e.message}")
        }
    }

    companion object {
        private const val TAG = "OrderAlarmFcmReceiver"
    }
}