package com.adyen.checkout.flutter.components

import androidx.fragment.app.FragmentActivity
import androidx.fragment.app.FragmentManager
import com.adyen.checkout.flutter.components.card.CardComponentManager
import com.adyen.checkout.flutter.generated.ComponentCommunicationModel
import com.adyen.checkout.flutter.generated.ComponentCommunicationType
import com.adyen.checkout.flutter.generated.ComponentFlutterInterface
import com.adyen.checkout.flutter.generated.PaymentEventDTO
import com.adyen.checkout.flutter.generated.PaymentEventType
import com.adyen.checkout.flutter.generated.PaymentResultEnum
import com.adyen.checkout.flutter.session.SessionHolder
import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Test
import org.mockito.Mockito.mock
import org.mockito.Mockito.mockConstruction
import org.mockito.Mockito.mockingDetails
import org.mockito.Mockito.verify
import org.mockito.Mockito.`when`

class ComponentPlatformApiTest {
    private val componentFlutterInterface = mock(ComponentFlutterInterface::class.java)
    private val activity =
        mock(FragmentActivity::class.java).also {
            `when`(it.supportFragmentManager).thenReturn(mock(FragmentManager::class.java))
        }
    private val invalidAction =
        PaymentEventDTO(paymentEventType = PaymentEventType.ACTION, data = mapOf("type" to "unsupported"))

    @Test
    fun `when onPaymentsResult receives an invalid action, then the card is unlocked and an error is sent`() {
        assertInvalidActionIsReported { onPaymentsResult(CARD_COMPONENT_ID, invalidAction) }
    }

    @Test
    fun `when onPaymentsDetailsResult receives an invalid action, then the card is unlocked and an error is sent`() {
        assertInvalidActionIsReported { onPaymentsDetailsResult(CARD_COMPONENT_ID, invalidAction) }
    }

    @Test
    fun `when onPaymentsResult receives an update, then the card is unlocked`() {
        mockConstruction(CardComponentManager::class.java).use { cardComponentManagers ->
            val componentPlatformApi =
                ComponentPlatformApi(activity, SessionHolder(), componentFlutterInterface, flutterPluginBinding = null)

            componentPlatformApi.onPaymentsResult(
                CARD_COMPONENT_ID,
                PaymentEventDTO(paymentEventType = PaymentEventType.UPDATE)
            )

            verify(cardComponentManagers.constructed().single()).resetSubmittingState(CARD_COMPONENT_ID)
        }
    }

    private fun assertInvalidActionIsReported(sendAction: ComponentPlatformApi.() -> Unit) {
        mockConstruction(CardComponentManager::class.java).use { cardComponentManagers ->
            val componentPlatformApi =
                ComponentPlatformApi(activity, SessionHolder(), componentFlutterInterface, flutterPluginBinding = null)

            componentPlatformApi.sendAction()

            verify(cardComponentManagers.constructed().single()).resetSubmittingState(CARD_COMPONENT_ID)
            val result =
                mockingDetails(componentFlutterInterface)
                    .invocations
                    .mapNotNull { it.arguments.firstOrNull() as? ComponentCommunicationModel }
                    .single()
            assertEquals(ComponentCommunicationType.RESULT, result.type)
            assertEquals(CARD_COMPONENT_ID, result.componentId)
            assertEquals(PaymentResultEnum.ERROR, result.paymentResult?.type)
        }
    }

    private companion object {
        const val CARD_COMPONENT_ID = "CARD_ADVANCED_COMPONENT"
    }
}
