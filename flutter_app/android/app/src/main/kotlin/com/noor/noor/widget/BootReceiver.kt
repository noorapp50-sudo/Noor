package com.noor.noor.widget

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/** Redraws the widgets and re-arms the next-prayer alarm after a reboot. */
class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action ?: return
        // reboot, app update, and a clock or timezone change all move the
        // prayer times out from under the armed alarm
        if (action == Intent.ACTION_BOOT_COMPLETED ||
            action == "android.intent.action.QUICKBOOT_POWERON" ||
            action == Intent.ACTION_MY_PACKAGE_REPLACED ||
            action == Intent.ACTION_TIME_CHANGED ||
            action == Intent.ACTION_TIMEZONE_CHANGED
        ) {
            WidgetCore.refreshAll(context)
            com.noor.noor.AdhanAlarms.reschedule(context)
        }
    }
}
