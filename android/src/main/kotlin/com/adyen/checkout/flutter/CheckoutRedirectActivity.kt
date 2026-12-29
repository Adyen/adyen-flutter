package com.adyen.checkout.flutter

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.os.Bundle
import com.adyen.checkout.flutter.utils.RedirectRouter

/**
 * Receives the return from a redirect and passes it on to Drop-in while Drop-in is open, and otherwise to the activity
 * that hosts the payment components. Components and Drop-in can therefore share one return URL.
 *
 * Declare this activity in your manifest with `android:exported="true"` and an intent filter that matches the
 * `returnUrl` of your sessions.
 */
class CheckoutRedirectActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val returnUrl = intent.data
        if (intent.action == Intent.ACTION_VIEW && returnUrl != null) forward(returnUrl)
        finish()
    }

    private fun forward(returnUrl: Uri) {
        val target = RedirectRouter.target
        val forwardIntent =
            if (target != null) {
                // Brings back the existing activity and closes the browser tab above it.
                Intent(this, target)
                    .setAction(Intent.ACTION_VIEW)
                    .setData(returnUrl)
                    .addFlags(
                        Intent.FLAG_ACTIVITY_NEW_TASK or
                            Intent.FLAG_ACTIVITY_CLEAR_TOP or
                            Intent.FLAG_ACTIVITY_SINGLE_TOP,
                    )
            } else {
                // The checkout is gone, for example because the system stopped the app. Only reopen the app.
                packageManager.getLaunchIntentForPackage(packageName)
            }
        forwardIntent?.let(::startActivity)
    }
}
