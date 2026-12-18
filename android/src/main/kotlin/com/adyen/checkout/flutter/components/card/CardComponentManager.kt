package com.adyen.checkout.flutter.components.card

import androidx.fragment.app.FragmentActivity
import com.adyen.checkout.action.core.internal.ActionHandlingComponent
import com.adyen.checkout.flutter.components.ComponentSubmitRegistry
import com.adyen.checkout.flutter.generated.ComponentFlutterInterface
import com.adyen.checkout.flutter.session.SessionHolder
import io.flutter.embedding.engine.plugins.FlutterPlugin

internal class CardComponentManager(
    private val activity: FragmentActivity,
    private val componentFlutterInterface: ComponentFlutterInterface,
    private val flutterPluginBinding: FlutterPlugin.FlutterPluginBinding?,
    private val sessionHolder: SessionHolder?,
    private val onDispose: (String) -> Unit,
    private val assignCurrentComponent: (ActionHandlingComponent?) -> Unit,
    private val componentSubmitRegistry: ComponentSubmitRegistry,
) {
    private var currentCardComponent: BaseCardComponent? = null

    fun registerComponentViewFactories() {
        flutterPluginBinding?.platformViewRegistry?.registerViewFactory(
            CardComponentFactory.CARD_COMPONENT_ADVANCED,
            CardComponentFactory(
                activity,
                componentFlutterInterface,
                CardComponentFactory.CARD_COMPONENT_ADVANCED,
                onDispose,
                ::setCurrentCardComponent,
                componentSubmitRegistry,
                ::onCardComponentDisposed,
                null,
            )
        )

        flutterPluginBinding?.platformViewRegistry?.registerViewFactory(
            CardComponentFactory.CARD_COMPONENT_SESSION,
            CardComponentFactory(
                activity,
                componentFlutterInterface,
                CardComponentFactory.CARD_COMPONENT_SESSION,
                onDispose,
                ::setCurrentCardComponent,
                componentSubmitRegistry,
                ::onCardComponentDisposed,
                sessionHolder,
            )
        )
    }

    // Unlocks the card component after a Flutter-side submission has finished or failed, so the shopper can retry.
    fun resetSubmittingState(componentId: String) {
        if (currentCardComponent?.componentId == componentId) {
            currentCardComponent?.setSubmitting(false)
        }
    }

    // Clears the tracked card component only when the disposed view matches by viewId.
    internal fun onCardComponentDisposed(viewId: Long) {
        componentSubmitRegistry.unregister(viewId)
        if (currentCardComponent?.viewId?.toLong() == viewId) {
            currentCardComponent = null
        }
    }

    internal fun setCurrentCardComponent(currentCardComponent: BaseCardComponent) {
        this.currentCardComponent = currentCardComponent
        assignCurrentComponent(currentCardComponent.cardComponent)
    }
}
