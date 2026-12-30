package com.adyen.checkout.flutter.utils

import android.app.Activity
import android.content.Intent
import android.net.Uri
import com.adyen.checkout.dropin.DropInRedirectHandlingActivity

/** Knows which activity must receive the return from a redirect. */
internal object RedirectRouter {
    const val EXTRA_RETURN_URL = "com.adyen.checkout.flutter.RETURN_URL"

    /** The activity that hosts the payment components, or null while the plugin is not attached to one. */
    var hostActivity: Class<out Activity>? = null

    var isDropInActive = false

    val target: Class<out Activity>?
        get() = if (isDropInActive) DropInRedirectHandlingActivity::class.java else hostActivity

    /** Adds [returnUrl] to an [intent] for the current [target]. */
    fun addReturnUrl(
        intent: Intent,
        returnUrl: Uri
    ) {
        if (isDropInActive) {
            intent.setAction(Intent.ACTION_VIEW).setData(returnUrl)
        } else {
            // Not set as data, because Flutter opens the data of an intent as a deep link.
            intent.putExtra(EXTRA_RETURN_URL, returnUrl.toString())
        }
    }

    /** Returns the redirect return that [intent] carries as an extra, or [intent] itself when it has none. */
    fun resolveReturnIntent(intent: Intent): Intent {
        val returnUrl = intent.getStringExtra(EXTRA_RETURN_URL) ?: return intent
        return Intent(Intent.ACTION_VIEW, Uri.parse(returnUrl))
    }
}
