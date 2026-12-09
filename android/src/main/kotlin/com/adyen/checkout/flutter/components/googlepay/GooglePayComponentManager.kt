package com.adyen.checkout.flutter.components.googlepay

import android.util.Log
import androidx.fragment.app.FragmentActivity
import com.adyen.checkout.action.core.internal.ActionHandlingComponent
import com.adyen.checkout.components.core.CheckoutConfiguration
import com.adyen.checkout.components.core.ComponentAvailableCallback
import com.adyen.checkout.components.core.Order
import com.adyen.checkout.components.core.PaymentMethod
import com.adyen.checkout.components.core.action.Action
import com.adyen.checkout.flutter.components.view.ComponentLoadingBottomSheet
import com.adyen.checkout.flutter.generated.ComponentCommunicationModel
import com.adyen.checkout.flutter.generated.ComponentCommunicationType
import com.adyen.checkout.flutter.generated.ComponentFlutterInterface
import com.adyen.checkout.flutter.generated.InstantPaymentConfigurationDTO
import com.adyen.checkout.flutter.generated.InstantPaymentSetupResultDTO
import com.adyen.checkout.flutter.generated.InstantPaymentType
import com.adyen.checkout.flutter.generated.PaymentResultDTO
import com.adyen.checkout.flutter.generated.PaymentResultEnum
import com.adyen.checkout.flutter.session.SessionHolder
import com.adyen.checkout.flutter.utils.ConfigurationMapper.toCheckoutConfiguration
import com.adyen.checkout.flutter.utils.Constants
import com.adyen.checkout.googlepay.GooglePayComponent
import com.adyen.checkout.sessions.core.CheckoutSession
import com.adyen.checkout.sessions.core.SessionSetupResponse
import com.adyen.checkout.ui.core.AdyenComponentView
import java.util.UUID

class GooglePayComponentManager(
    private val activity: FragmentActivity,
    private val sessionHolder: SessionHolder,
    private val componentFlutterInterface: ComponentFlutterInterface,
    private val assignCurrentComponent: (ActionHandlingComponent?) -> Unit,
) : ComponentAvailableCallback {
    private var componentId: String? = null
    private var instantPaymentConfigurationDTO: InstantPaymentConfigurationDTO? = null
    private var paymentMethod: PaymentMethod? = null
    private var googlePayComponent: GooglePayComponent? = null
    private var adyenComponentView: AdyenComponentView? = null

    override fun onAvailabilityResult(
        isAvailable: Boolean,
        paymentMethod: PaymentMethod
    ) {
        if (!isAvailable) {
            sendAvailabilityResult(false, "Google Pay is not available")
            return
        }

        val dto = instantPaymentConfigurationDTO
        if (dto == null) {
            sendAvailabilityResult(false, "Google Pay setup failed")
            return
        }

        try {
            val component = setupComponent(paymentMethod, dto)
            sendAvailabilityResult(true, component.getGooglePayButtonParameters().allowedPaymentMethods)
        } catch (exception: Exception) {
            Log.e(Constants.ADYEN_LOG_TAG, "Google Pay setup failed", exception)
            sendAvailabilityResult(false, "Google Pay setup failed")
        }
    }

    fun initialize(
        paymentMethod: PaymentMethod,
        componentId: String,
        instantPaymentComponentConfigurationDTO: InstantPaymentConfigurationDTO,
    ) {
        if (!GooglePayComponent.PROVIDER.isPaymentMethodSupported(paymentMethod)) {
            sendAvailabilityResult(false)
            return
        }

        val checkoutConfiguration = instantPaymentComponentConfigurationDTO.toCheckoutConfiguration()
        this.componentId = componentId
        this.instantPaymentConfigurationDTO = instantPaymentComponentConfigurationDTO
        this.paymentMethod = paymentMethod
        GooglePayComponent.PROVIDER.isAvailable(
            activity.application,
            paymentMethod,
            checkoutConfiguration,
            this,
        )
    }

    fun start(instantPaymentConfigurationDTO: InstantPaymentConfigurationDTO) {
        try {
            val component =
                if (componentId == Constants.GOOGLE_PAY_ADVANCED_COMPONENT_KEY &&
                    instantPaymentConfigurationDTO != this.instantPaymentConfigurationDTO
                ) {
                    val paymentMethod =
                        paymentMethod ?: throw IllegalStateException("Google Pay payment method is not available.")
                    setupComponent(paymentMethod, instantPaymentConfigurationDTO)
                } else {
                    googlePayComponent
                        ?: throw IllegalStateException("Google Pay component is not initialized or available.")
                }
            assignCurrentComponent(component)
            component.submit()
        } catch (exception: Exception) {
            sendErrorResult(exception)
        }
    }

    private fun setupComponent(
        paymentMethod: PaymentMethod,
        instantPaymentConfigurationDTO: InstantPaymentConfigurationDTO,
    ): GooglePayComponent {
        val checkoutConfiguration = instantPaymentConfigurationDTO.toCheckoutConfiguration()
        val component = createGooglePayComponent(paymentMethod, checkoutConfiguration)
        val componentView = createComponentView(component)
        googlePayComponent = component
        adyenComponentView = componentView
        this.instantPaymentConfigurationDTO = instantPaymentConfigurationDTO
        return component
    }

    fun onDispose(componentId: String) {
        if (componentId == Constants.GOOGLE_PAY_ADVANCED_COMPONENT_KEY ||
            componentId == Constants.GOOGLE_PAY_SESSION_COMPONENT_KEY
        ) {
            this.componentId = null
            instantPaymentConfigurationDTO = null
            paymentMethod = null
            googlePayComponent = null
            adyenComponentView = null
        }
    }

    private fun createComponentView(component: GooglePayComponent) =
        AdyenComponentView(activity).apply {
            attach(component, activity)
        }

    private fun createGooglePayComponent(
        paymentMethod: PaymentMethod,
        checkoutConfiguration: CheckoutConfiguration,
    ): GooglePayComponent {
        val componentId = componentId ?: throw IllegalStateException("Google Pay component id is not set.")
        return when (componentId) {
            Constants.GOOGLE_PAY_SESSION_COMPONENT_KEY ->
                createGooglePaySessionComponent(
                    checkoutConfiguration,
                    componentId,
                    paymentMethod
                )

            Constants.GOOGLE_PAY_ADVANCED_COMPONENT_KEY ->
                createGooglePayAdvancedComponent(
                    checkoutConfiguration,
                    componentId,
                    paymentMethod
                )

            else -> throw IllegalStateException("Unknown Google Pay component id: $componentId")
        }
    }

    private fun createGooglePaySessionComponent(
        checkoutConfiguration: CheckoutConfiguration,
        componentId: String,
        paymentMethod: PaymentMethod,
    ): GooglePayComponent {
        val sessionSetupResponse = SessionSetupResponse.SERIALIZER.deserialize(sessionHolder.sessionSetupResponse)
        val order = sessionHolder.orderResponse?.let { Order.SERIALIZER.deserialize(it) }
        val checkoutSession =
            CheckoutSession(
                sessionSetupResponse,
                order,
                checkoutConfiguration.environment,
                checkoutConfiguration.clientKey
            )
        return GooglePayComponent.PROVIDER.get(
            activity = activity,
            checkoutSession = checkoutSession,
            paymentMethod = paymentMethod,
            checkoutConfiguration = checkoutConfiguration,
            componentCallback =
                GooglePaySessionCallback(
                    componentFlutterInterface,
                    componentId,
                    ::handleAction,
                    ::hideLoadingBottomSheet
                ),
            key = UUID.randomUUID().toString()
        )
    }

    private fun createGooglePayAdvancedComponent(
        checkoutConfiguration: CheckoutConfiguration,
        componentId: String,
        paymentMethod: PaymentMethod,
    ): GooglePayComponent =
        GooglePayComponent.PROVIDER.get(
            activity = activity,
            paymentMethod = paymentMethod,
            checkoutConfiguration = checkoutConfiguration,
            callback =
                GooglePayAdvancedCallback(
                    componentFlutterInterface,
                    componentId,
                    ::hideLoadingBottomSheet
                ),
            key = UUID.randomUUID().toString()
        )

    fun handleAction(action: Action) {
        googlePayComponent?.let {
            it.handleAction(action, activity)
            ComponentLoadingBottomSheet.show(activity.supportFragmentManager, it)
        }
    }

    private fun hideLoadingBottomSheet() = ComponentLoadingBottomSheet.hide(activity.supportFragmentManager)

    private fun sendAvailabilityResult(
        isAvailable: Boolean,
        resultData: String? = null
    ) {
        val componentId = componentId ?: return
        componentFlutterInterface.onComponentCommunication(
            ComponentCommunicationModel(
                type = ComponentCommunicationType.AVAILABILITY,
                componentId = componentId,
                data =
                    InstantPaymentSetupResultDTO(
                        InstantPaymentType.GOOGLE_PAY,
                        isAvailable,
                        resultData
                    )
            )
        ) {}
    }

    private fun sendErrorResult(exception: Exception) {
        val componentId = componentId
        if (componentId == null) {
            Log.e(Constants.ADYEN_LOG_TAG, "Google Pay start failed: ${exception.message}", exception)
            return
        }

        val model =
            ComponentCommunicationModel(
                type = ComponentCommunicationType.RESULT,
                componentId = componentId,
                paymentResult =
                    PaymentResultDTO(
                        type = PaymentResultEnum.ERROR,
                        reason = exception.message
                    )
            )
        componentFlutterInterface.onComponentCommunication(model) {}
    }
}
