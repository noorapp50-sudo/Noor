package com.noor.noor

import android.content.Context

/**
 * The widget-only build has no adhan player and no alarm of its own, so there is
 * nothing to re-arm after a reboot. The widgets still redraw themselves.
 */
object AdhanAlarms {
    fun reschedule(context: Context) {}
}
