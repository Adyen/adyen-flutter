package com.adyen.checkout.flutter.components

import androidx.fragment.app.FragmentActivity
import androidx.fragment.app.FragmentManager
import com.adyen.checkout.flutter.components.card.BaseCardComponent
import com.adyen.checkout.flutter.components.card.CardComponentManager
import com.adyen.checkout.flutter.generated.ComponentFlutterInterface
import com.adyen.checkout.flutter.generated.PaymentEventDTO
import com.adyen.checkout.flutter.generated.PaymentEventType
import com.adyen.checkout.flutter.session.SessionHolder
import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Assertions.assertFalse
import org.junit.jupiter.api.Assertions.assertTrue
import org.junit.jupiter.api.BeforeEach
import org.junit.jupiter.api.Nested
import org.junit.jupiter.api.Test
import org.mockito.Mockito.mock
import org.mockito.Mockito.never
import org.mockito.Mockito.verify
import org.mockito.Mockito.`when`

class ComponentPlatformApiSubmitTest {
    private lateinit var activity: FragmentActivity
    private lateinit var componentSubmitRegistry: ComponentSubmitRegistry
    private lateinit var componentPlatformApi: ComponentPlatformApi
    private var firstSubmitCount = 0
    private var secondSubmitCount = 0

    @BeforeEach
    fun setUp() {
        activity = mock(FragmentActivity::class.java)
        `when`(activity.supportFragmentManager).thenReturn(mock(FragmentManager::class.java))
        componentSubmitRegistry = ComponentSubmitRegistry()
        componentPlatformApi =
            ComponentPlatformApi(
                activity = activity,
                sessionHolder = SessionHolder(),
                componentFlutterInterface = mock(ComponentFlutterInterface::class.java),
                flutterPluginBinding = null,
                componentSubmitRegistry = componentSubmitRegistry,
            )
        firstSubmitCount = 0
        secondSubmitCount = 0
    }

    @Nested
    inner class ComponentSubmitRegistryTests {
        @Test
        fun `when submit is called for a registered viewId, then the submit action is invoked and true is returned`() {
            var submitCount = 0
            componentSubmitRegistry.register(1L) { submitCount++ }

            val submitted = componentSubmitRegistry.submit(1L)

            assertTrue(submitted)
            assertEquals(1, submitCount)
        }

        @Test
        fun `when submit is called for an unknown viewId, then false is returned`() {
            assertFalse(componentSubmitRegistry.submit(42L))
        }

        @Test
        fun `when viewId is unregistered, then submit is no longer invoked for it`() {
            var submitCount = 0
            componentSubmitRegistry.register(1L) { submitCount++ }

            componentSubmitRegistry.unregister(1L)

            assertFalse(componentSubmitRegistry.submit(1L))
            assertEquals(0, submitCount)
        }
    }

    @Nested
    inner class SubmitComponentTests {
        @Test
        fun `when multiple components are registered, then submitComponent routes to the component with the given viewId`() {
            componentSubmitRegistry.register(1L) { firstSubmitCount++ }
            componentSubmitRegistry.register(2L) { secondSubmitCount++ }

            componentPlatformApi.submitComponent(2L)

            assertEquals(0, firstSubmitCount)
            assertEquals(1, secondSubmitCount)

            componentPlatformApi.submitComponent(1L)

            assertEquals(1, firstSubmitCount)
            assertEquals(1, secondSubmitCount)
        }

        @Test
        fun `when submitComponent is called with an unknown viewId, then it is a safe no-op`() {
            componentSubmitRegistry.register(1L) { firstSubmitCount++ }

            componentPlatformApi.submitComponent(99L)

            assertEquals(0, firstSubmitCount)
            assertEquals(0, secondSubmitCount)
        }

        @Test
        fun `when component is unregistered on dispose, then submitComponent for its viewId no longer submits`() {
            componentSubmitRegistry.register(1L) { firstSubmitCount++ }
            componentSubmitRegistry.register(2L) { secondSubmitCount++ }

            componentSubmitRegistry.unregister(1L)
            componentPlatformApi.submitComponent(1L)
            componentPlatformApi.submitComponent(2L)

            assertEquals(0, firstSubmitCount)
            assertEquals(1, secondSubmitCount)
        }
    }

    @Nested
    inner class SubmissionResetFlowTests {
        // No card component is tracked here, so the reset is a no-op and the flow must still complete without errors.
        @Test
        fun `when a FINISHED payment event is received without a tracked card component, then it is handled without error`() {
            componentPlatformApi.onPaymentsResult(
                COMPONENT_ID,
                PaymentEventDTO(paymentEventType = PaymentEventType.FINISHED, result = "Authorised"),
            )
        }

        @Test
        fun `when an ERROR payment event is received without a tracked card component, then it is handled without error`() {
            componentPlatformApi.onPaymentsDetailsResult(
                COMPONENT_ID,
                PaymentEventDTO(paymentEventType = PaymentEventType.ERROR, error = null),
            )
        }

        @Test
        fun `when the component is disposed without a tracked card component, then dispose is handled without error`() {
            componentPlatformApi.onDispose(COMPONENT_ID, null)
        }
    }

    @Nested
    inner class CardComponentManagerScopingTests {
        private lateinit var cardComponentManager: CardComponentManager

        @BeforeEach
        fun setUpManager() {
            cardComponentManager =
                CardComponentManager(
                    activity = activity,
                    componentFlutterInterface = mock(ComponentFlutterInterface::class.java),
                    flutterPluginBinding = null,
                    sessionHolder = SessionHolder(),
                    onDispose = {},
                    assignCurrentComponent = {},
                    componentSubmitRegistry = componentSubmitRegistry,
                )
        }

        @Test
        fun `when resetSubmittingState is called with matching componentId, then tracked card unlocks`() {
            val card = mockCardComponent(viewId = 1, componentId = "CARD_ADVANCED_COMPONENT")
            cardComponentManager.setCurrentCardComponent(card)

            cardComponentManager.resetSubmittingState("CARD_ADVANCED_COMPONENT")

            verify(card).setSubmitting(false)
        }

        @Test
        fun `when resetSubmittingState is called for another component such as BLIK, then tracked card stays locked`() {
            val card = mockCardComponent(viewId = 1, componentId = "CARD_ADVANCED_COMPONENT")
            cardComponentManager.setCurrentCardComponent(card)

            cardComponentManager.resetSubmittingState("BLIK_ADVANCED_COMPONENT")

            verify(card, never()).setSubmitting(false)
        }

        @Test
        fun `when an older card view with a different viewId disposes, then newer card remains tracked`() {
            val newerCard = mockCardComponent(viewId = 2, componentId = "CARD_ADVANCED_COMPONENT")
            cardComponentManager.setCurrentCardComponent(newerCard)

            cardComponentManager.onCardComponentDisposed(viewId = 1L)
            cardComponentManager.resetSubmittingState("CARD_ADVANCED_COMPONENT")

            verify(newerCard).setSubmitting(false)
        }

        @Test
        fun `when the tracked card view disposes, then its submit entry and tracked reference are cleared`() {
            val card = mockCardComponent(viewId = 7, componentId = "CARD_ADVANCED_COMPONENT")
            componentSubmitRegistry.register(7L) { firstSubmitCount++ }
            cardComponentManager.setCurrentCardComponent(card)

            cardComponentManager.onCardComponentDisposed(viewId = 7L)
            cardComponentManager.resetSubmittingState("CARD_ADVANCED_COMPONENT")

            verify(card, never()).setSubmitting(false)
            assertFalse(componentSubmitRegistry.submit(7L))
        }

        private fun mockCardComponent(
            viewId: Int,
            componentId: String,
        ): BaseCardComponent {
            val card = mock(BaseCardComponent::class.java)
            `when`(card.viewId).thenReturn(viewId)
            `when`(card.componentId).thenReturn(componentId)
            return card
        }
    }

    companion object {
        private const val COMPONENT_ID = "componentId"
    }
}
