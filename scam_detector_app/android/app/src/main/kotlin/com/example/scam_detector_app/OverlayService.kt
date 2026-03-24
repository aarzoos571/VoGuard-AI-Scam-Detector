package com.example.scam_detector_app

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.IBinder
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat

class OverlayService : Service() {
    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val state = intent?.getStringExtra(CallEventBridge.EXTRA_STATE) ?: "ringing"
        val phoneNumber =
            intent?.getStringExtra(CallEventBridge.EXTRA_PHONE_NUMBER) ?: "Unknown Number"
        val unknownCaller = intent?.getBooleanExtra(CallEventBridge.EXTRA_UNKNOWN, true) ?: true

        startForeground(NOTIFICATION_ID, buildNotification(phoneNumber, unknownCaller))

        val bridgeIntent = Intent(CallEventBridge.ACTION_CALL_EVENT).apply {
            setPackage(packageName)
            putExtra(CallEventBridge.EXTRA_STATE, state)
            putExtra(CallEventBridge.EXTRA_PHONE_NUMBER, phoneNumber)
            putExtra(CallEventBridge.EXTRA_UNKNOWN, unknownCaller)
        }
        sendBroadcast(bridgeIntent)

        if (state == "ringing") {
            lastPhoneNumber = phoneNumber
            lastUnknownCaller = unknownCaller
            val activityIntent = Intent(this, MainActivity::class.java).apply {
                action = CallEventBridge.ACTION_CALL_EVENT
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
                putExtras(bridgeIntent.extras ?: return@apply)
            }
            startActivity(activityIntent)
            return START_STICKY
        }

        if (state == "idle") {
            stopForeground(STOP_FOREGROUND_REMOVE)
            stopSelf()
            return START_NOT_STICKY
        }

        return START_STICKY
    }

    private fun buildNotification(phoneNumber: String, unknownCaller: Boolean): Notification {
        createNotificationChannel()
        val openIntent = PendingIntent.getActivity(
            this,
            100,
            Intent(this, MainActivity::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val contentText = if (unknownCaller) {
            "Unknown caller is ringing"
        } else {
            "Incoming call from $phoneNumber"
        }

        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle("VoGuard call protection")
            .setContentText(contentText)
            .setCategory(NotificationCompat.CATEGORY_CALL)
            .setOngoing(true)
            .setSilent(true)
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setContentIntent(openIntent)
            .setFullScreenIntent(openIntent, true)
            .build()
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            return
        }

        val manager = getSystemService(NotificationManager::class.java)
        val channel = NotificationChannel(
            CHANNEL_ID,
            "VoGuard overlays",
            NotificationManager.IMPORTANCE_HIGH
        )
        manager.createNotificationChannel(channel)
    }

    companion object {
        private const val CHANNEL_ID = "voguard_overlay_channel"
        private const val NOTIFICATION_ID = 4201
        private var lastPhoneNumber: String = "Unknown Number"
        private var lastUnknownCaller: Boolean = true

        fun startForRinging(context: Context, phoneNumber: String, unknownCaller: Boolean) {
            ContextCompat.startForegroundService(
                context,
                baseIntent(context, "ringing", phoneNumber, unknownCaller)
            )
        }

        fun startForOffhook(context: Context) {
            ContextCompat.startForegroundService(
                context,
                baseIntent(context, "offhook", lastPhoneNumber, lastUnknownCaller)
            )
        }

        fun startForIdle(context: Context) {
            ContextCompat.startForegroundService(
                context,
                baseIntent(context, "idle", lastPhoneNumber, lastUnknownCaller)
            )
        }

        private fun baseIntent(
            context: Context,
            state: String,
            phoneNumber: String,
            unknownCaller: Boolean
        ): Intent {
            return Intent(context, OverlayService::class.java).apply {
                putExtra(CallEventBridge.EXTRA_STATE, state)
                putExtra(CallEventBridge.EXTRA_PHONE_NUMBER, phoneNumber)
                putExtra(CallEventBridge.EXTRA_UNKNOWN, unknownCaller)
            }
        }
    }
}
