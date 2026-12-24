package com.adyen.checkout.flutter.components.view

import android.content.Context
import android.util.AttributeSet
import android.widget.FrameLayout
import androidx.activity.ComponentActivity
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.MutableState
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.ui.platform.ComposeView
import androidx.compose.ui.platform.ViewCompositionStrategy
import com.adyen.checkout.core.action.data.ActionData
import com.adyen.checkout.core.common.CheckoutContext
import com.adyen.checkout.core.components.CheckoutAction
import com.adyen.checkout.core.components.CheckoutCallbacks
import com.adyen.checkout.core.components.CheckoutController
import com.adyen.checkout.core.components.CheckoutPaymentMethod
import com.adyen.checkout.core.components.SessionCheckoutCallbacks
import com.adyen.checkout.core.components.paymentmethod.PaymentMethod
import com.adyen.checkout.flutter.components.CheckoutComponentRegistry
import com.adyen.checkout.flutter.components.ComponentPlatformEventHandler
import com.adyen.checkout.flutter.generated.CheckoutEventDTO
import com.adyen.checkout.flutter.generated.CheckoutEventTypeDTO
import com.adyen.checkout.flutter.generated.CheckoutThemeDTO
import com.adyen.checkout.flutter.utils.toNativeTheme

internal class DynamicComponentView
    @JvmOverloads
    constructor(
        context: Context,
        attrs: AttributeSet? = null,
        defStyle: Int = 0,
    ) : FrameLayout(context, attrs, defStyle) {
        private val viewportHeightReporter = ViewportHeightReporter(::sendResize)
        private var checkoutId = ""
        private var componentId = ""
        private var eventHandler: ComponentPlatformEventHandler? = null
        private var composeView: ComposeView? = null
        private var registry: CheckoutComponentRegistry? = null

        constructor(
            context: Context,
            checkoutId: String,
            componentId: String,
            eventHandler: ComponentPlatformEventHandler,
            registry: CheckoutComponentRegistry,
        ) : this(context) {
            this.checkoutId = checkoutId
            this.componentId = componentId
            this.eventHandler = eventHandler
            this.registry = registry
        }

        override fun onMeasure(
            widthMeasureSpec: Int,
            heightMeasureSpec: Int
        ) {
            super.onMeasure(widthMeasureSpec, MeasureSpec.makeMeasureSpec(0, MeasureSpec.UNSPECIFIED))
        }

        override fun onLayout(
            changed: Boolean,
            l: Int,
            t: Int,
            r: Int,
            b: Int
        ) {
            super.onLayout(changed, l, t, r, b)

            viewportHeightReporter.report(measuredHeight, resources.displayMetrics.density)
        }

        fun addV6Component(
            activity: ComponentActivity,
            paymentMethod: PaymentMethod,
            checkoutContext: CheckoutContext,
            callbacks: CheckoutCallbacks,
            actionData: MutableState<ActionData?>,
            theme: CheckoutThemeDTO?,
        ) {
            val view =
                ComposeView(activity).apply {
                    setViewCompositionStrategy(ViewCompositionStrategy.DisposeOnViewTreeLifecycleDestroyed)
                    setContent {
                        val coroutineScope = rememberCoroutineScope()
                        val nativeTheme = theme?.toNativeTheme(isSystemInDarkTheme())
                        val controller =
                            remember(paymentMethod, checkoutContext, callbacks) {
                                when {
                                    checkoutContext is CheckoutContext.Sessions &&
                                        callbacks is SessionCheckoutCallbacks ->
                                        CheckoutController(
                                            paymentMethod = paymentMethod,
                                            context = checkoutContext,
                                            callbacks = callbacks,
                                            coroutineScope = coroutineScope,
                                        )

                                    else -> throw IllegalArgumentException(
                                        "Invalid checkout context and callback combination.",
                                    )
                                }
                            }

                        DisposableEffect(controller) {
                            registry?.register(checkoutId, componentId, controller)
                            eventHandler?.send(
                                CheckoutEventDTO(
                                    type = CheckoutEventTypeDTO.COMPONENT_READY,
                                    checkoutId = checkoutId,
                                    componentId = componentId,
                                    requiresUserInteraction = controller.requiresUserInteraction(),
                                ),
                            )
                            onDispose {
                                registry?.unregister(checkoutId, componentId)
                            }
                        }

                        if (actionData.value != null) {
                            CheckoutAction(controller = controller, theme = nativeTheme)
                        } else {
                            CheckoutPaymentMethod(controller = controller, theme = nativeTheme)
                        }
                    }
                }
            composeView = view
            addView(view)
        }

        fun onDispose() {
            viewportHeightReporter.reset()
            composeView?.disposeComposition()
            composeView = null
            removeAllViews()
            eventHandler = null
        }

        private fun sendResize(height: Int) {
            eventHandler?.send(
                CheckoutEventDTO(
                    type = CheckoutEventTypeDTO.RESIZE,
                    checkoutId = checkoutId,
                    componentId = componentId,
                    height = height.toLong(),
                ),
            )
        }
    }
