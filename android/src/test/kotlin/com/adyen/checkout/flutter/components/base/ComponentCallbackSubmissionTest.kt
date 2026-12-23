package com.adyen.checkout.flutter.components.base

import com.adyen.checkout.components.core.ComponentError
import com.adyen.checkout.components.core.PaymentComponentData
import com.adyen.checkout.components.core.PaymentComponentState
import com.adyen.checkout.components.core.paymentmethod.PaymentMethodDetails
import com.adyen.checkout.core.exception.CheckoutException
import com.adyen.checkout.flutter.generated.ComponentCommunicationModel
import com.adyen.checkout.flutter.generated.ComponentCommunicationType
import com.adyen.checkout.flutter.generated.ComponentFlutterInterface
import com.adyen.checkout.sessions.core.SessionPaymentResult
import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Assertions.assertFalse
import org.junit.jupiter.api.BeforeEach
import org.junit.jupiter.api.Nested
import org.junit.jupiter.api.Test
import org.mockito.Mockito.mock
import org.mockito.Mockito.`when`
import org.mockito.stubbing.Answer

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
        fun `when onSubmit is called, then onSubmissionStarted runs before ON_SUBMIT is sent`() {
            val events = mutableListOf<String>()
            val recordingFlutterApi =
                mock(
                    ComponentFlutterInterface::class.java,
                    Answer { invocation ->
                        if (invocation.method.name == "onComponentCommunication") {
                            val model = invocation.arguments[0] as ComponentCommunicationModel
                            events.add(model.type.name)
                        }
                        null
                    },
                )
            val orderingCallback =
                ComponentAdvancedCallback<PaymentComponentState<*>>(
                    componentFlutterApi = recordingFlutterApi,
                    componentId = COMPONENT_ID,
                    onSubmissionStarted = { events.add("onSubmissionStarted") },
                )

            orderingCallback.onSubmit(state)

            assertEquals(listOf("onSubmissionStarted", ComponentCommunicationType.ON_SUBMIT.name), events)
        }

        @Test
        fun `when onError is called, then onSubmissionFinished is invoked and onSubmissionStarted is not`() {
            callback.onError(ComponentError(CheckoutException("error")))

            assertEquals(0, submissionStartedCount)
            assertEquals(1, submissionFinishedCount)
        }
    }

    @Nested
    inner class ComponentSessionCallbackTests {
        private lateinit var callback: ComponentSessionCallback<PaymentComponentState<*>>

        @BeforeEach
        fun setUpCallback() {
            callback =
                ComponentSessionCallback(
                    componentFlutterApi = componentFlutterInterface,
                    componentId = COMPONENT_ID,
                    onActionCallback = {},
                    onSubmissionStarted = { submissionStartedCount++ },
                    onSubmissionFinished = { submissionFinishedCount++ },
                )
        }

        @Test
        fun `when onSubmit is called, then onSubmissionStarted is invoked and the SDK keeps handling the payment`() {
            val handledByMerchant = callback.onSubmit(state)

            assertFalse(handledByMerchant)
            assertEquals(1, submissionStartedCount)
            assertEquals(0, submissionFinishedCount)
        }

        @Test
        fun `when onFinished is called, then onSubmissionFinished is invoked and onSubmissionStarted is not`() {
            val result =
                SessionPaymentResult(
                    sessionId = "session-id",
                    sessionResult = "session-result",
                    sessionData = "session-data",
                    resultCode = "Authorised",
                    order = null,
                )

            callback.onFinished(result)

            assertEquals(0, submissionStartedCount)
            assertEquals(1, submissionFinishedCount)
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
