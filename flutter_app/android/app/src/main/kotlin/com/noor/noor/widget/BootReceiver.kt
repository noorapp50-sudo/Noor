package com.noor.noor.widget

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/** Redraws the widgets and re-arms the next-prayer alarm after a reboot. */
class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action ?: return
        if (action == Intent.ACTION_BOOT_COMPLETED ||
            action == "android.intent.action.QUICKBOOT_POWERON" ||
            action == Intent.ACTION_MY_PACKAGE_REPLACED
        ) {
            WidgetCore.refreshAll(context)
            com.noor.noor.AdhanAlarms.reschedule(context)
        }
    }
}
