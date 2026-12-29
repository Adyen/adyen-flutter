package com.adyen.checkout.flutter.utils

import android.app.Activity
import com.adyen.checkout.dropin.DropInRedirectHandlingActivity

/** Knows which activity must receive the return from a redirect. */
internal object RedirectRouter {
    /** The activity that hosts the payment components, or null while the plugin is not attached to one. */
    var hostActivity: Class<out Activity>? = null

    var isDropInActive = false

    val target: Class<out Activity>?
        get() = if (isDropInActive) DropInRedirectHandlingActivity::class.java else hostActivity
}
