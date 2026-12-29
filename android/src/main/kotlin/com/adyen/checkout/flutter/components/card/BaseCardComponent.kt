package com.adyen.checkout.flutter.components.card

import android.view.View
import androidx.activity.ComponentActivity
import com.adyen.checkout.card.CardComponent
import com.adyen.checkout.flutter.components.view.DynamicComponentView
import com.adyen.checkout.flutter.generated.BinLookupDataDTO
import com.adyen.checkout.flutter.generated.CardComponentConfigurationDTO
import com.adyen.checkout.flutter.generated.ComponentCommunicationModel
import com.adyen.checkout.flutter.generated.ComponentCommunicationType
import com.adyen.checkout.flutter.generated.ComponentFlutterInterface
import com.adyen.checkout.flutter.utils.ConfigurationMapper.toCheckoutConfiguration
import com.adyen.checkout.flutter.utils.Constants
import io.flutter.plugin.platform.PlatformView

abstract class BaseCardComponent(
    private val creationParams: Map<*, *>,
    private val activity: ComponentActivity,
    private val componentFlutterApi: ComponentFlutterInterface,
    internal val viewId: Int,
    private val onUnregisterView: (Long) -> Unit,
    private val onDispose: (String) -> Unit,
    private val setCurrentCardComponent: (BaseCardComponent) -> Unit,
) : PlatformView {
    internal var cardComponent: CardComponent? = null
    internal val isStoredPaymentMethod = creationParams[IS_STORED_PAYMENT_METHOD_KEY] as Boolean? ?: false
    internal val checkoutConfiguration =
        (creationParams[Constants.CARD_COMPONENT_CONFIGURATION_KEY] as CardComponentConfigurationDTO)
            .toCheckoutConfiguration(
                isSubmitButtonVisibleOverride = if (isStoredPaymentMethod) true else null,
            )
    internal val paymentMethodString =
        creationParams[Constants.PAYMENT_METHOD_KEY] as String
    internal val componentId =
        creationParams[Constants.COMPONENT_ID_KEY] as String
    internal val isSubmitting get() = dynamicComponentView.isSubmitting
    private val dynamicComponentView = DynamicComponentView(activity, componentFlutterApi, componentId)

    override fun getView(): View = dynamicComponentView

    override fun dispose() {
        onUnregisterView(viewId.toLong())
        dynamicComponentView.onDispose()
        cardComponent = null
        onDispose(componentId)
    }

    fun addComponent(cardComponent: CardComponent) {
        setOnBinLookupListener(cardComponent)
        setOnBinValueListener(cardComponent)
        dynamicComponentView.addComponent(cardComponent, activity)
    }

    fun submit() = dynamicComponentView.submit()

    fun setSubmitting(submitting: Boolean) = dynamicComponentView.setSubmitting(submitting)

    internal fun onSubmissionStarted() {
        setSubmitting(true)
        componentFlutterApi.onComponentCommunication(
            ComponentCommunicationModel(ComponentCommunicationType.PAYMENT_STARTED, componentId)
        ) {}
    }

    fun setCurrentCardComponent() = setCurrentCardComponent(this)

    private fun setOnBinLookupListener(cardComponent: CardComponent) {
        cardComponent.setOnBinLookupListener { binLookupData ->
            val binLookupDataDtoList = binLookupData.map { BinLookupDataDTO(it.brand) }
            val componentCommunicationModel =
                ComponentCommunicationModel(
                    ComponentCommunicationType.BIN_LOOKUP,
                    componentId,
                    binLookupDataDtoList
                )
            componentFlutterApi.onComponentCommunication(componentCommunicationModel) {}
        }
    }

    private fun setOnBinValueListener(cardComponent: CardComponent) {
        cardComponent.setOnBinValueListener { binValue ->
            val componentCommunicationModel =
                ComponentCommunicationModel(
                    ComponentCommunicationType.BIN_VALUE,
                    componentId,
                    binValue
                )
            componentFlutterApi.onComponentCommunication(componentCommunicationModel) {}
        }
    }

    companion object {
        const val IS_STORED_PAYMENT_METHOD_KEY = "isStoredPaymentMethod"
        const val CARD_PAYMENT_METHOD_KEY = "scheme"
    }
}
