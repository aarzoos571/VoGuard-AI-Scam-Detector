package com.example.scam_detector_app

import android.content.Intent
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

object CallEventBridge {
    const val CHANNEL = "call_detection"
    const val ACTION_CALL_EVENT = "com.example.scam_detector_app.CALL_EVENT"
    const val EXTRA_STATE = "state"
    const val EXTRA_PHONE_NUMBER = "phoneNumber"
    const val EXTRA_UNKNOWN = "isUnknownCaller"

    private var methodChannel: MethodChannel? = null
    private var pendingPayload: HashMap<String, Any?>? = null

    fun attachMessenger(flutterEngine: FlutterEngine) {
        methodChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL
        )
    }

    fun publishIntent(intent: Intent) {
        val payload = hashMapOf<String, Any?>(
            "state" to (intent.getStringExtra(EXTRA_STATE) ?: "ringing"),
            "phoneNumber" to (intent.getStringExtra(EXTRA_PHONE_NUMBER) ?: "Unknown Number"),
            "isUnknownCaller" to intent.getBooleanExtra(EXTRA_UNKNOWN, true)
        )

        pendingPayload = payload

        val methodName = when (payload["state"]) {
            "idle" -> "call_ended_event"
            else -> "incoming_call_event"
        }
        methodChannel?.invokeMethod(methodName, payload)
    }

    fun consumePendingPayload(): Map<String, Any?>? {
        val payload = pendingPayload
        pendingPayload = null
        return payload
    }
}
