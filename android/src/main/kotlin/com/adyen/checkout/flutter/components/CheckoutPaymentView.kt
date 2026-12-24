package com.adyen.checkout.flutter.components

import android.content.Context
import android.view.View
import androidx.compose.runtime.MutableState
import androidx.fragment.app.FragmentActivity
import com.adyen.checkout.core.action.data.ActionData
import com.adyen.checkout.core.common.CheckoutContext
import com.adyen.checkout.core.components.CheckoutCallbacks
import com.adyen.checkout.core.components.paymentmethod.PaymentMethod
import com.adyen.checkout.flutter.components.view.DynamicComponentView
import com.adyen.checkout.flutter.generated.CheckoutThemeDTO
import io.flutter.plugin.platform.PlatformView

internal class CheckoutPaymentView(
    activity: FragmentActivity,
    context: Context,
    checkoutId: String,
    componentId: String,
    paymentMethod: PaymentMethod,
    checkoutContext: CheckoutContext,
    callbacks: CheckoutCallbacks,
    actionData: MutableState<ActionData?>,
    theme: CheckoutThemeDTO?,
    eventHandler: ComponentPlatformEventHandler,
    registry: CheckoutComponentRegistry,
) : PlatformView {
    private val dynamicComponentView =
        DynamicComponentView(
            context = context,
            checkoutId = checkoutId,
            componentId = componentId,
            eventHandler = eventHandler,
            registry = registry,
        )

    init {
        dynamicComponentView.addV6Component(
            activity = activity,
            paymentMethod = paymentMethod,
            checkoutContext = checkoutContext,
            callbacks = callbacks,
            actionData = actionData,
            theme = theme,
        )
    }

    override fun getView(): View = dynamicComponentView

    override fun dispose() {
        dynamicComponentView.onDispose()
    }
}
