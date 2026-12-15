package com.adyen.checkout.flutter.components

import android.content.Context
import androidx.fragment.app.FragmentActivity
import androidx.compose.runtime.mutableStateOf
import com.adyen.checkout.core.action.data.ActionData
import com.adyen.checkout.core.common.CheckoutContext
import com.adyen.checkout.core.components.paymentmethod.PaymentMethod
import com.adyen.checkout.flutter.generated.AdyenPigeonError
import com.adyen.checkout.flutter.generated.CheckoutCallbacksFlutterApi
import com.adyen.checkout.flutter.generated.CheckoutPaymentViewParamsDTO
import com.adyen.checkout.flutter.generated.ComponentHostApi
import com.adyen.checkout.flutter.session.CheckoutHolder
import com.adyen.checkout.flutter.utils.ErrorCodes
import io.flutter.plugin.platform.PlatformView
import io.flutter.plugin.platform.PlatformViewFactory
import org.json.JSONObject

internal class CheckoutPaymentViewFactory(
    private val activityProvider: () -> FragmentActivity?,
    private val checkoutHolder: CheckoutHolder,
    callbacksApi: CheckoutCallbacksFlutterApi,
    private val eventHandler: ComponentPlatformEventHandler,
    private val registry: CheckoutComponentRegistry,
) : PlatformViewFactory(ComponentHostApi.codec) {
    private val callbacksBridge = CheckoutCallbacksBridge(callbacksApi, eventHandler)

    override fun create(
        context: Context,
        viewId: Int,
        args: Any?,
    ): PlatformView {
        val params = args as? CheckoutPaymentViewParamsDTO
        try {
            if (params == null) throw IllegalArgumentException("Invalid platform view params.")
            val activity = activityProvider() ?: throw IllegalStateException("No FragmentActivity attached.")
            val checkoutContext =
                checkoutHolder.get(params.checkoutId)
                    ?: throw AdyenPigeonError(ErrorCodes.CHECKOUT_NOT_FOUND, "Checkout is no longer active.")
            val paymentMethod =
                resolvePaymentMethod(
                    checkoutContext = checkoutContext,
                    json = params.paymentMethodJson,
                    isStoredPaymentMethod = params.isStoredPaymentMethod,
                )
            val actionData = mutableStateOf<ActionData?>(null)
            val callbacks =
                callbacksBridge.createCallbacks(
                    checkoutId = params.checkoutId,
                    componentId = params.componentId,
                    checkoutContext = checkoutContext,
                    cardCallbacks = checkoutHolder.getCardCallbacks(params.checkoutId),
                ) {
                    actionData.value = it
                }

            return CheckoutPaymentView(
                activity = activity,
                context = context,
                checkoutId = params.checkoutId,
                componentId = params.componentId,
                paymentMethod = paymentMethod,
                checkoutContext = checkoutContext,
                callbacks = callbacks,
                actionData = actionData,
                eventHandler = eventHandler,
                registry = registry,
            )
        } catch (error: Throwable) {
            return FailedCheckoutPaymentView(context, params?.checkoutId, params?.componentId, eventHandler, error)
        }
    }

    private fun resolvePaymentMethod(
        checkoutContext: CheckoutContext,
        json: String,
        isStoredPaymentMethod: Boolean,
    ): PaymentMethod {
        val jsonObject = JSONObject(json)
        val id = jsonObject.optString("id").takeIf { it.isNotEmpty() }
        val type = jsonObject.optString("type").takeIf { it.isNotEmpty() }
        return if (isStoredPaymentMethod) {
            checkoutContext.paymentMethods.stored.firstOrNull { it.id == id }
                ?: throw AdyenPigeonError(
                    ErrorCodes.PAYMENT_METHOD_FAILURE,
                    "Stored payment method not found in active checkout.",
                )
        } else {
            val regular = checkoutContext.paymentMethods.regular
            val match =
                if (id != null) {
                    regular.firstOrNull { it.id == id }
                } else {
                    regular.firstOrNull { it.type == type }
                }
            match
                ?: throw AdyenPigeonError(
                    ErrorCodes.PAYMENT_METHOD_FAILURE,
                    "Payment method not found in active checkout.",
                )
        }
    }
}
