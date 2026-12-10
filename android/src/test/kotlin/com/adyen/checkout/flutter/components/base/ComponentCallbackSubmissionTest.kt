package com.adyen.checkout.flutter.components.base

import com.adyen.checkout.components.core.ComponentError
import com.adyen.checkout.components.core.PaymentComponentData
import com.adyen.checkout.components.core.PaymentComponentState
import com.adyen.checkout.components.core.paymentmethod.PaymentMethodDetails
import com.adyen.checkout.core.exception.CheckoutException
import com.adyen.checkout.flutter.generated.ComponentFlutterInterface
import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.BeforeEach
import org.junit.jupiter.api.Nested
import org.junit.jupiter.api.Test
import org.mockito.Mockito.mock
import org.mockito.Mockito.`when`

class ComponentCallbackSubmissionTest {
    private lateinit var componentFlutterInterface: ComponentFlutterInterface
    private lateinit var state: PaymentComponentState<*>
    private var submissionStartedCount = 0
    private var submissionFinishedCount = 0

    @BeforeEach
    fun setUp() {
        componentFlutterInterface = mock(ComponentFlutterInterface::class.java)
        state = mock(PaymentComponentState::class.java) as PaymentComponentState<*>
        `when`(state.data).thenReturn(
            PaymentComponentData<PaymentMethodDetails>(paymentMethod = null, order = null, amount = null)
        )
        submissionStartedCount = 0
        submissionFinishedCount = 0
    }

    @Nested
    inner class ComponentAdvancedCallbackTests {
        private lateinit var callback: ComponentAdvancedCallback<PaymentComponentState<*>>

        @BeforeEach
        fun setUpCallback() {
            callback =
                ComponentAdvancedCallback(
                    componentFlutterApi = componentFlutterInterface,
                    componentId = COMPONENT_ID,
                    onSubmissionStarted = { submissionStartedCount++ },
                    onSubmissionFinished = { submissionFinishedCount++ },
                )
        }

        @Test
        fun `when onSubmit is called, then onSubmissionStarted is invoked and onSubmissionFinished is not`() {
            callback.onSubmit(state)

            assertEquals(1, submissionStartedCount)
            assertEquals(0, submissionFinishedCount)
        }

        @Test
        fun `when onError is called, then onSubmissionFinished is invoked and onSubmissionStarted is not`() {
            callback.onError(ComponentError(CheckoutException("error")))

            assertEquals(0, submissionStartedCount)
            assertEquals(1, submissionFinishedCount)
        }
    }

    companion object {
        private const val COMPONENT_ID = "componentId"
    }
}
