package com.adyen.checkout.flutter.components.card

import androidx.fragment.app.FragmentActivity
import com.adyen.checkout.action.core.internal.ActionHandlingComponent
import com.adyen.checkout.card.CardComponent
import com.adyen.checkout.flutter.generated.ComponentFlutterInterface
import com.adyen.checkout.flutter.session.SessionHolder
import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Test
import org.mockito.Mockito.mock
import org.mockito.Mockito.never
import org.mockito.Mockito.verify
import org.mockito.Mockito.`when`

class CardComponentManagerTest {
    private val assignedComponents = mutableListOf<ActionHandlingComponent?>()
    private val cardComponentManager =
        CardComponentManager(
            activity = mock(FragmentActivity::class.java),
            componentFlutterInterface = mock(ComponentFlutterInterface::class.java),
            flutterPluginBinding = null,
            sessionHolder = SessionHolder(),
            onDispose = {},
            assignCurrentComponent = { assignedComponents.add(it) },
        )

    @Test
    fun `when submit is called, then only the card with the given viewId is submitted`() {
        val firstCard = registerCard(viewId = 1)
        val secondCard = registerCard(viewId = 2)

        cardComponentManager.submit(1L)

        verify(firstCard).submit()
        verify(secondCard, never()).submit()
    }

    @Test
    fun `when submit is called with an unknown viewId, then no card is submitted`() {
        val card = registerCard(viewId = 1)

        cardComponentManager.submit(99L)

        verify(card, never()).submit()
    }

    @Test
    fun `when a card is disposed, then it is no longer submitted or unlocked`() {
        val card = registerCard(viewId = 1)

        cardComponentManager.onCardComponentDisposed(viewId = 1L)
        cardComponentManager.submit(1L)
        cardComponentManager.resetSubmittingState(CARD_COMPONENT_ID)

        verify(card, never()).submit()
        verify(card, never()).setSubmitting(false)
    }

    @Test
    fun `when an older card is disposed, then the newer card can still be submitted and unlocked`() {
        registerCard(viewId = 1)
        val newerCard = registerCard(viewId = 2)

        cardComponentManager.onCardComponentDisposed(viewId = 1L)
        cardComponentManager.submit(2L)
        cardComponentManager.resetSubmittingState(CARD_COMPONENT_ID)

        verify(newerCard).submit()
        verify(newerCard).setSubmitting(false)
    }

    @Test
    fun `when a card is registered during the payment of another card, then the paying card stays current`() {
        val payingCard = registerCard(viewId = 1)
        `when`(payingCard.isSubmitting).thenReturn(true)
        val newerCard = registerCard(viewId = 2)

        cardComponentManager.resetSubmittingState(CARD_COMPONENT_ID)

        verify(payingCard).setSubmitting(false)
        verify(newerCard, never()).setSubmitting(false)
        assertEquals(listOf<ActionHandlingComponent?>(payingCard.cardComponent), assignedComponents)
    }

    @Test
    fun `when a card is registered after the payment of another card, then the newer card becomes current`() {
        val olderCard = registerCard(viewId = 1)
        val newerCard = registerCard(viewId = 2)

        cardComponentManager.resetSubmittingState(CARD_COMPONENT_ID)

        verify(newerCard).setSubmitting(false)
        verify(olderCard, never()).setSubmitting(false)
        assertEquals(
            listOf<ActionHandlingComponent?>(olderCard.cardComponent, newerCard.cardComponent),
            assignedComponents
        )
    }

    @Test
    fun `when the submitting state is reset for another component, then the card stays locked`() {
        val card = registerCard(viewId = 1)

        cardComponentManager.resetSubmittingState("BLIK_ADVANCED_COMPONENT")

        verify(card, never()).setSubmitting(false)
    }

    private fun registerCard(viewId: Int): BaseCardComponent {
        val card = mock(BaseCardComponent::class.java)
        `when`(card.viewId).thenReturn(viewId)
        `when`(card.componentId).thenReturn(CARD_COMPONENT_ID)
        val cardComponent = mock(CardComponent::class.java)
        `when`(card.cardComponent).thenReturn(cardComponent)
        cardComponentManager.registerCardComponent(card)
        return card
    }

    private companion object {
        const val CARD_COMPONENT_ID = "CARD_ADVANCED_COMPONENT"
    }
}
