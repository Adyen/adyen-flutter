package com.adyen.checkout.flutter.components.card

import android.util.Log
import androidx.fragment.app.FragmentActivity
import com.adyen.checkout.action.core.internal.ActionHandlingComponent
import com.adyen.checkout.flutter.generated.ComponentFlutterInterface
import com.adyen.checkout.flutter.session.SessionHolder
import com.adyen.checkout.flutter.utils.Constants
import io.flutter.embedding.engine.plugins.FlutterPlugin

internal class CardComponentManager(
    private val activity: FragmentActivity,
    private val componentFlutterInterface: ComponentFlutterInterface,
    private val flutterPluginBinding: FlutterPlugin.FlutterPluginBinding?,
    private val sessionHolder: SessionHolder?,
    private val onDispose: (String) -> Unit,
    private val assignCurrentComponent: (ActionHandlingComponent?) -> Unit,
) {
    private val cardComponentsByViewId = mutableMapOf<Long, BaseCardComponent>()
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
                ::registerCardComponent,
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
                ::registerCardComponent,
                ::onCardComponentDisposed,
                sessionHolder,
            )
        )
    }

    fun submit(viewId: Long) {
        cardComponentsByViewId[viewId]?.submit()
            ?: Log.w(Constants.ADYEN_LOG_TAG, "No card component found for viewId $viewId")
    }

    // Unlocks the card component after a Flutter-side submission has finished or failed, so the shopper can retry.
    fun resetSubmittingState(componentId: String) {
        if (currentCardComponent?.componentId == componentId) {
            currentCardComponent?.setSubmitting(false)
        }
    }

    // Clears the tracked card component only when the disposed view matches by viewId.
    internal fun onCardComponentDisposed(viewId: Long) {
        cardComponentsByViewId.remove(viewId)
        if (currentCardComponent?.viewId?.toLong() == viewId) {
            currentCardComponent = null
        }
    }

    internal fun registerCardComponent(cardComponent: BaseCardComponent) {
        cardComponentsByViewId[cardComponent.viewId.toLong()] = cardComponent
        // A card with a payment in flight stays current, so that it still receives the result and any action.
        if (currentCardComponent?.isSubmitting != true) {
            setCurrentCardComponent(cardComponent)
        }
    }

    private fun setCurrentCardComponent(currentCardComponent: BaseCardComponent) {
        this.currentCardComponent = currentCardComponent
        assignCurrentComponent(currentCardComponent.cardComponent)
    }
}
