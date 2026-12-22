package com.adyen.checkout.flutter.components.base

import com.adyen.checkout.components.core.PaymentComponentData
import com.adyen.checkout.components.core.PaymentComponentState
import com.adyen.checkout.components.core.paymentmethod.PaymentMethodDetails
import com.adyen.checkout.flutter.generated.ComponentCommunicationModel
import com.adyen.checkout.flutter.generated.ComponentCommunicationType
import com.adyen.checkout.flutter.generated.ComponentFlutterInterface
import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Assertions.assertFalse
import org.junit.jupiter.api.BeforeEach
import org.junit.jupiter.api.Test
import org.mockito.Mockito.mock
import org.mockito.Mockito.`when`
import org.mockito.stubbing.Answer

class ComponentCallbackSubmissionTest {
    private lateinit var componentFlutterInterface: ComponentFlutterInterface
    private lateinit var state: PaymentComponentState<*>
    private val events = mutableListOf<String>()

    @BeforeEach
    fun setUp() {
        events.clear()
        componentFlutterInterface =
            mock(
                ComponentFlutterInterface::class.java,
                Answer { invocation ->
                    val model = invocation.arguments.firstOrNull() as? ComponentCommunicationModel
                    model?.let { events.add(it.type.name) }
                    null
                },
            )
        state = mock(PaymentComponentState::class.java) as PaymentComponentState<*>
        `when`(state.data).thenReturn(
            PaymentComponentData<PaymentMethodDetails>(paymentMethod = null, order = null, amount = null)
        )
    }

    @Test
    fun `when an advanced payment is submitted, then onSubmissionStarted runs before ON_SUBMIT is sent`() {
        val callback =
            ComponentAdvancedCallback<PaymentComponentState<*>>(
                componentFlutterApi = componentFlutterInterface,
                componentId = COMPONENT_ID,
                onSubmissionStarted = { events.add(SUBMISSION_STARTED) },
            )

        callback.onSubmit(state)

        assertEquals(listOf(SUBMISSION_STARTED, ComponentCommunicationType.ON_SUBMIT.name), events)
    }

    @Test
    fun `when a session payment is submitted, then onSubmissionStarted runs and the SDK keeps handling the payment`() {
        val callback =
            ComponentSessionCallback<PaymentComponentState<*>>(
                componentFlutterApi = componentFlutterInterface,
                componentId = COMPONENT_ID,
                onActionCallback = {},
                onSubmissionStarted = { events.add(SUBMISSION_STARTED) },
            )

        val handledByMerchant = callback.onSubmit(state)

        assertFalse(handledByMerchant)
        assertEquals(listOf(SUBMISSION_STARTED), events)
    }

    companion object {
        private const val COMPONENT_ID = "componentId"
        private const val SUBMISSION_STARTED = "onSubmissionStarted"
    }
}
