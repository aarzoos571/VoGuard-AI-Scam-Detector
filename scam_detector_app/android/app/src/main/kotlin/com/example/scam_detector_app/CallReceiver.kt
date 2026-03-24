package com.example.scam_detector_app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.telephony.TelephonyManager

class CallReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != TelephonyManager.ACTION_PHONE_STATE_CHANGED) {
            return
        }

        when (intent.getStringExtra(TelephonyManager.EXTRA_STATE)) {
            TelephonyManager.EXTRA_STATE_RINGING -> {
                val incomingNumber =
                    intent.getStringExtra(TelephonyManager.EXTRA_INCOMING_NUMBER) ?: "Unknown Number"
                val unknownCaller = ContactLookup.isUnknownNumber(context, incomingNumber)
                OverlayService.startForRinging(context, incomingNumber, unknownCaller)
            }

            TelephonyManager.EXTRA_STATE_OFFHOOK -> {
                OverlayService.startForOffhook(context)
            }

            TelephonyManager.EXTRA_STATE_IDLE -> {
                OverlayService.startForIdle(context)
            }
        }
    }
}
