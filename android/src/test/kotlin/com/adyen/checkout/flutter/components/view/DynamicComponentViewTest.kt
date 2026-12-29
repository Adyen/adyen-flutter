package com.adyen.checkout.flutter.components.view

import android.content.res.Resources
import android.view.View
import android.view.ViewTreeObserver
import androidx.activity.ComponentActivity
import com.adyen.checkout.card.CardComponent
import com.adyen.checkout.flutter.generated.ComponentFlutterInterface
import com.adyen.checkout.ui.core.AdyenComponentView
import com.google.android.material.button.MaterialButton
import org.junit.jupiter.api.BeforeEach
import org.junit.jupiter.api.Test
import org.mockito.ArgumentCaptor
import org.mockito.ArgumentMatchers.any
import org.mockito.ArgumentMatchers.anyLong
import org.mockito.Mockito.doAnswer
import org.mockito.Mockito.doReturn
import org.mockito.Mockito.mock
import org.mockito.Mockito.mockConstruction
import org.mockito.Mockito.spy
import org.mockito.Mockito.times
import org.mockito.Mockito.verify
import org.mockito.Mockito.`when`

class DynamicComponentViewTest {
    private val activity = mock(ComponentActivity::class.java)
    private val cardComponent = mock(CardComponent::class.java)
    private val delayedRunnables = mutableListOf<Runnable>()
    private lateinit var view: DynamicComponentView
    private lateinit var sdkPayButtonListener: View.OnClickListener

    @BeforeEach
    fun setUp() {
        val payButton = mock(MaterialButton::class.java)
        val viewTreeObserver = mock(ViewTreeObserver::class.java)
        view = spy(DynamicComponentView(activity, mock(ComponentFlutterInterface::class.java), "CARD_ADVANCED_COMPONENT"))
        `when`(activity.resources).thenReturn(mock(Resources::class.java))
        doReturn(activity).`when`(view).context
        doReturn(payButton).`when`(view).findViewById<View>(com.adyen.checkout.ui.core.R.id.payButton)
        doAnswer { delayedRunnables.add(it.getArgument(0)) }.`when`(view).postDelayed(any(), anyLong())

        mockConstruction(AdyenComponentView::class.java) { componentView, _ ->
            `when`(componentView.viewTreeObserver).thenReturn(viewTreeObserver)
        }.use { view.addComponent(cardComponent, activity) }

        val layoutListener = ArgumentCaptor.forClass(ViewTreeObserver.OnGlobalLayoutListener::class.java)
        verify(viewTreeObserver).addOnGlobalLayoutListener(layoutListener.capture())
        layoutListener.value.onGlobalLayout()
        val clickListener = ArgumentCaptor.forClass(View.OnClickListener::class.java)
        verify(payButton).setOnClickListener(clickListener.capture())
        sdkPayButtonListener = clickListener.value
    }

    @Test
    fun `when Flutter submits again while a payment is in flight, then the second submit is ignored`() {
        view.submit()
        view.setSubmitting(true)
        passBlockedInterval()

        view.submit()

        verify(cardComponent, times(1)).submit()
    }

    @Test
    fun `when Flutter submits after the payment has finished, then the card is submitted again`() {
        view.submit()
        view.setSubmitting(true)
        passBlockedInterval()
        view.setSubmitting(false)

        view.submit()

        verify(cardComponent, times(2)).submit()
    }

    @Test
    fun `when Flutter submits while a payment from the SDK pay button is in flight, then the submit is ignored`() {
        tapSdkPayButton()
        view.setSubmitting(true)
        passBlockedInterval()

        view.submit()

        verify(cardComponent, times(1)).submit()
    }

    @Test
    fun `when the SDK pay button is tapped twice within the blocked interval, then the second tap is ignored`() {
        tapSdkPayButton()
        tapSdkPayButton()

        verify(cardComponent, times(1)).submit()
    }

    @Test
    fun `when the SDK pay button is tapped after the blocked interval, then the card is submitted again`() {
        tapSdkPayButton()
        view.setSubmitting(true)
        passBlockedInterval()

        tapSdkPayButton()

        verify(cardComponent, times(2)).submit()
    }

    private fun tapSdkPayButton() = sdkPayButtonListener.onClick(mock(View::class.java))

    private fun passBlockedInterval() {
        delayedRunnables.toList().forEach { it.run() }
        delayedRunnables.clear()
    }
}
