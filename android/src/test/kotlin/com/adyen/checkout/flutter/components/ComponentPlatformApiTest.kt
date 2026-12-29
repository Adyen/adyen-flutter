package com.adyen.checkout.flutter.components

import androidx.fragment.app.FragmentActivity
import com.adyen.checkout.flutter.components.card.CardComponentManager
import com.adyen.checkout.flutter.generated.ComponentFlutterInterface
import com.adyen.checkout.flutter.generated.PaymentEventDTO
import com.adyen.checkout.flutter.generated.PaymentEventType
import com.adyen.checkout.flutter.session.SessionHolder
import org.junit.jupiter.api.Test
import org.mockito.Mockito.mock
import org.mockito.Mockito.mockConstruction
import org.mockito.Mockito.verify

class ComponentPlatformApiTest {
    @Test
    fun `when onPaymentsResult receives an update, then the card is unlocked`() {
        mockConstruction(CardComponentManager::class.java).use { cardComponentManagers ->
            val componentPlatformApi =
                ComponentPlatformApi(
                    activity = mock(FragmentActivity::class.java),
                    sessionHolder = SessionHolder(),
                    componentFlutterInterface = mock(ComponentFlutterInterface::class.java),
                    flutterPluginBinding = null,
                )

            componentPlatformApi.onPaymentsResult(
                CARD_COMPONENT_ID,
                PaymentEventDTO(paymentEventType = PaymentEventType.UPDATE)
            )

            verify(cardComponentManagers.constructed().single()).resetSubmittingState(CARD_COMPONENT_ID)
        }
    }

    private companion object {
        const val CARD_COMPONENT_ID = "CARD_ADVANCED_COMPONENT"
    }
}
