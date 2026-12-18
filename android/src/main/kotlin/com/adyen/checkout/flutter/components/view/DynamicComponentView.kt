package com.adyen.checkout.flutter.components.view

import android.content.Context
import android.util.AttributeSet
import android.view.ViewGroup
import android.view.ViewTreeObserver
import android.widget.FrameLayout
import androidx.activity.ComponentActivity
import androidx.appcompat.widget.SwitchCompat
import androidx.core.content.ContextCompat
import androidx.core.view.children
import com.adyen.checkout.components.core.internal.ButtonComponent
import com.adyen.checkout.components.core.internal.Component
import com.adyen.checkout.flutter.generated.ComponentCommunicationModel
import com.adyen.checkout.flutter.generated.ComponentCommunicationType
import com.adyen.checkout.flutter.generated.ComponentFlutterInterface
import com.adyen.checkout.ui.core.AdyenComponentView
import com.adyen.checkout.ui.core.internal.ui.ViewableComponent
import com.google.android.material.button.MaterialButton
import com.google.android.material.textfield.TextInputLayout
import kotlin.math.ceil

class DynamicComponentView
    @JvmOverloads
    constructor(
        context: Context,
        attrs: AttributeSet? = null,
        defStyle: Int = 0,
    ) : FrameLayout(context) {
        private val screenDensity = resources.displayMetrics.density
        private var activity: ComponentActivity? = null
        private var componentFlutterApi: ComponentFlutterInterface? = null
        private var componentId: String = ""
        private var interactionBlocked = false
        private var isSubmitting = false
        private var buttonComponent: ButtonComponent? = null
        private var lastReportedViewportHeight: Int? = null
        private var pendingViewportHeight: Int? = null
        private var pendingResizeRunnable: Runnable? = null
        private var pendingHintAnimationRunnable: Runnable? = null
        private var pendingInteractionResetRunnable: Runnable? = null

        constructor(
            componentActivity: ComponentActivity,
            componentFlutterApi: ComponentFlutterInterface,
            componentId: String
        ) : this(componentActivity) {
            this.activity = componentActivity
            this.componentFlutterApi = componentFlutterApi
            this.componentId = componentId
        }

        // Usage of complete component height also when having error hints
        override fun onMeasure(
            widthMeasureSpec: Int,
            heightMeasureSpec: Int
        ) {
            super.onMeasure(
                widthMeasureSpec,
                MeasureSpec.makeMeasureSpec(0, MeasureSpec.UNSPECIFIED)
            )
        }

        override fun onLayout(
            changed: Boolean,
            l: Int,
            t: Int,
            r: Int,
            b: Int
        ) {
            super.onLayout(changed, l, t, r, b)

            scheduleResizeFlutterViewport()
        }

        fun <T> addComponent(
            component: T,
            activity: ComponentActivity,
        ) where T : Component, T : ViewableComponent {
            if (component is ButtonComponent) {
                buttonComponent = component
            }

            val adyenComponentView =
                AdyenComponentView(context).apply {
                    onComponentViewGlobalLayout(this, component)
                    attach(component, activity)
                }

            addView(
                adyenComponentView,
                LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.WRAP_CONTENT)
            )
        }

        // Submits the component programmatically (e.g. from a Flutter-side pay button).
        // Shares the same logic as the native pay button click.
        fun submit() {
            val component = buttonComponent ?: return
            if (isSubmitting || interactionBlocked) {
                return
            }
            isHintAnimationEnabledOnTextInputFields(this, false)
            interactionBlocked = true
            component.submit()
            resetInteractionBlocked()
            pendingHintAnimationRunnable?.let { removeCallbacks(it) }
            val hintAnimationRunnable =
                Runnable {
                    pendingHintAnimationRunnable = null
                    isHintAnimationEnabledOnTextInputFields(this, true)
                }
            pendingHintAnimationRunnable = hintAnimationRunnable
            postDelayed(hintAnimationRunnable, HINT_ANIMATION_RESET_DELAY_MS)
        }

        // Tracks an in-flight payment submission, so repeated submits (multi-tap, Flutter pay button) are ignored.
        fun setSubmitting(submitting: Boolean) {
            isSubmitting = submitting
        }

        fun onDispose() {
            cancelPendingResize()
            pendingHintAnimationRunnable?.let { removeCallbacks(it) }
            pendingHintAnimationRunnable = null
            pendingInteractionResetRunnable?.let { removeCallbacks(it) }
            pendingInteractionResetRunnable = null
            removeAllViews()
            activity = null
            componentFlutterApi = null
            buttonComponent = null
            lastReportedViewportHeight = null
            interactionBlocked = false
            isSubmitting = false
        }

        private fun <T> onComponentViewGlobalLayout(
            adyenComponentView: AdyenComponentView,
            component: T
        ) where T : Component, T : ViewableComponent {
            adyenComponentView.getViewTreeObserver()?.addOnGlobalLayoutListener(
                object : ViewTreeObserver.OnGlobalLayoutListener {
                    override fun onGlobalLayout() {
                        if (component is ButtonComponent) {
                            overrideSubmit()
                        }

                        adyenComponentView.getViewTreeObserver()?.removeOnGlobalLayoutListener(this)
                    }
                }
            )
        }

        private fun overrideSubmit() {
            val payButton = findViewById<MaterialButton>(com.adyen.checkout.ui.core.R.id.payButton)
            if (android.os.Build.VERSION.SDK_INT <= android.os.Build.VERSION_CODES.O) {
                disableRippleAnimationOnPayButton()
                disableRippleAnimationOnStorePaymentMethodSwitch()
            }

            payButton?.setOnClickListener { submit() }
        }

        // This is necessary because the RippleAnimation leads to an crash on older Android devices: https://github.com/Adyen/adyen-flutter/issues/335
        private fun disableRippleAnimationOnPayButton() {
            findViewById<MaterialButton>(com.adyen.checkout.ui.core.R.id.payButton)?.let { payButton ->
                payButton.backgroundTintList = null
                payButton.background =
                    ContextCompat.getDrawable(
                        context,
                        com.adyen.checkout.flutter.R.drawable.adyen_legacy_pay_button_background
                    )
            }

            findViewById<FrameLayout>(
                com.adyen.checkout.ui.core.R.id.frameLayout_buttonContainer
            )?.let { buttonContainer ->
                val standardQuarterMargin =
                    resources.getDimension(com.adyen.checkout.ui.core.R.dimen.standard_quarter_margin).toInt()
                buttonContainer.setPadding(0, standardQuarterMargin, 0, standardQuarterMargin)
            }
        }

        // This is necessary because the RippleAnimation leads to an crash on older Android devices: https://github.com/Adyen/adyen-flutter/issues/335
        private fun disableRippleAnimationOnStorePaymentMethodSwitch() {
            findViewById<SwitchCompat>(com.adyen.checkout.card.R.id.switch_storePaymentMethod)?.let { switch ->
                switch.backgroundTintList = null
                switch.background =
                    ContextCompat.getDrawable(
                        context,
                        com.adyen.checkout.flutter.R.drawable.adyen_legacy_switch_background
                    )
            }
        }

        private fun scheduleResizeFlutterViewport() {
            val viewportHeight = calculateFlutterViewportHeight()
            if (viewportHeight <= 0) {
                return
            }
            if (viewportHeight == lastReportedViewportHeight) {
                cancelPendingResize()
                return
            }
            if (viewportHeight == pendingViewportHeight) {
                return
            }
            cancelPendingResize()
            pendingViewportHeight = viewportHeight
            val runnable =
                Runnable {
                    pendingResizeRunnable = null
                    pendingViewportHeight = null
                    val settledHeight = calculateFlutterViewportHeight()
                    if (settledHeight > 0 && settledHeight != lastReportedViewportHeight) {
                        lastReportedViewportHeight = settledHeight
                        resizeFlutterViewport(settledHeight)
                    }
                }
            pendingResizeRunnable = runnable
            post(runnable)
        }

        private fun cancelPendingResize() {
            pendingResizeRunnable?.let { removeCallbacks(it) }
            pendingResizeRunnable = null
            pendingViewportHeight = null
        }

        private fun calculateFlutterViewportHeight(): Int = ceil(measuredHeight / screenDensity).toInt()

        private fun resizeFlutterViewport(viewportHeight: Int) {
            componentFlutterApi?.onComponentCommunication(
                ComponentCommunicationModel(
                    type = ComponentCommunicationType.RESIZE,
                    componentId = componentId,
                    data = viewportHeight
                )
            ) {}
        }

        private fun isHintAnimationEnabledOnTextInputFields(
            viewGroup: ViewGroup,
            enabled: Boolean
        ) {
            viewGroup.children.forEach { child ->
                when (child) {
                    is TextInputLayout -> child.isHintAnimationEnabled = enabled
                    !is ViewGroup -> Unit
                    else -> isHintAnimationEnabledOnTextInputFields(child, enabled)
                }
            }
        }

        // TODO - We can use cardComponent.setInteractionBlocked() when the fix for releasing the blocked interaction is available in then native SDK
        private fun resetInteractionBlocked() {
            pendingInteractionResetRunnable?.let { removeCallbacks(it) }
            val interactionResetRunnable = Runnable { interactionBlocked = false }
            pendingInteractionResetRunnable = interactionResetRunnable
            postDelayed(interactionResetRunnable, 1000)
        }

        private companion object {
            const val HINT_ANIMATION_RESET_DELAY_MS = 500L
        }
    }
