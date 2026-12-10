package com.adyen.checkout.flutter.components.googlepay

import androidx.fragment.app.FragmentActivity
import com.adyen.checkout.action.core.internal.ActionHandlingComponent
import com.adyen.checkout.components.core.CheckoutConfiguration
import com.adyen.checkout.components.core.PaymentMethod
import com.adyen.checkout.flutter.generated.AmountDTO
import com.adyen.checkout.flutter.generated.AnalyticsOptionsDTO
import com.adyen.checkout.flutter.generated.ComponentCommunicationModel
import com.adyen.checkout.flutter.generated.ComponentCommunicationType
import com.adyen.checkout.flutter.generated.ComponentFlutterInterface
import com.adyen.checkout.flutter.generated.Environment
import com.adyen.checkout.flutter.generated.GooglePayConfigurationDTO
import com.adyen.checkout.flutter.generated.GooglePayEnvironment
import com.adyen.checkout.flutter.generated.InstantPaymentConfigurationDTO
import com.adyen.checkout.flutter.generated.InstantPaymentSetupResultDTO
import com.adyen.checkout.flutter.generated.InstantPaymentType
import com.adyen.checkout.flutter.generated.PaymentResultEnum
import com.adyen.checkout.flutter.session.SessionHolder
import com.adyen.checkout.flutter.utils.Constants
import com.adyen.checkout.googlepay.GooglePayButtonParameters
import com.adyen.checkout.googlepay.GooglePayComponent
import com.adyen.checkout.ui.core.AdyenComponentView
import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Assertions.assertFalse
import org.junit.jupiter.api.Assertions.assertSame
import org.junit.jupiter.api.Assertions.assertTrue
import org.junit.jupiter.api.BeforeEach
import org.junit.jupiter.api.Test
import org.mockito.Mockito.mock
import org.mockito.Mockito.mockingDetails
import org.mockito.Mockito.never
import org.mockito.Mockito.verify
import org.mockito.Mockito.`when`

class GooglePayComponentManagerTest {
    private val testClientKey = "test_qwertyuiopasdfghjklzxcvbnmqwerty"
    private val googlePayPaymentMethod = PaymentMethod(type = "googlepay")

    private lateinit var activity: FragmentActivity
    private lateinit var sessionHolder: SessionHolder
    private lateinit var componentFlutterInterface: ComponentFlutterInterface
    private lateinit var assignedComponents: MutableList<ActionHandlingComponent?>
    private lateinit var createdConfigurations: MutableList<CheckoutConfiguration>

    @BeforeEach
    fun setUp() {
        activity = mock(FragmentActivity::class.java)
        sessionHolder = mock(SessionHolder::class.java)
        componentFlutterInterface = mock(ComponentFlutterInterface::class.java)
        assignedComponents = mutableListOf()
        createdConfigurations = mutableListOf()
    }

    @Test
    fun `when advanced flow configuration changes on start, then recreate component and submit`() {
        val initialComponent = mockGooglePayComponent()
        val recreatedComponent = mockGooglePayComponent()
        val components = ArrayDeque(listOf(initialComponent, recreatedComponent))
        val manager = createManager(componentFactory = { _, config, _ ->
            createdConfigurations.add(config)
            components.removeFirst()
        })
        val initialConfig = createConfigurationDTO(amountValue = 1000L)
        val updatedConfig = createConfigurationDTO(amountValue = 2500L)

        initializeAndMakeAvailable(manager, Constants.GOOGLE_PAY_ADVANCED_COMPONENT_KEY, initialConfig)
        manager.start(updatedConfig, Constants.GOOGLE_PAY_ADVANCED_COMPONENT_KEY)

        assertEquals(2, createdConfigurations.size)
        assertEquals(1000L, createdConfigurations[0].amount?.value)
        assertEquals(2500L, createdConfigurations[1].amount?.value)
        assertSame(recreatedComponent, assignedComponents.single())
        verify(initialComponent, never()).submit()
        verify(recreatedComponent).submit()
    }

    @Test
    fun `when advanced flow configuration is unchanged on start, then reuse existing component`() {
        val initialComponent = mockGooglePayComponent()
        var createCount = 0
        val manager = createManager(componentFactory = { _, _, _ ->
            createCount++
            initialComponent
        })
        val config = createConfigurationDTO(amountValue = 1000L)

        initializeAndMakeAvailable(manager, Constants.GOOGLE_PAY_ADVANCED_COMPONENT_KEY, config)
        manager.start(createConfigurationDTO(amountValue = 1000L), Constants.GOOGLE_PAY_ADVANCED_COMPONENT_KEY)

        assertEquals(1, createCount)
        assertSame(initialComponent, assignedComponents.single())
        verify(initialComponent).submit()
    }

    @Test
    fun `when session flow configuration changes on start, then reuse existing component`() {
        val initialComponent = mockGooglePayComponent()
        var createCount = 0
        val manager = createManager(componentFactory = { _, _, _ ->
            createCount++
            initialComponent
        })
        val initialConfig = createConfigurationDTO(amountValue = 1000L)
        val updatedConfig = createConfigurationDTO(amountValue = 2500L)

        initializeAndMakeAvailable(manager, Constants.GOOGLE_PAY_SESSION_COMPONENT_KEY, initialConfig)
        manager.start(updatedConfig, Constants.GOOGLE_PAY_SESSION_COMPONENT_KEY)

        assertEquals(1, createCount)
        assertSame(initialComponent, assignedComponents.single())
        verify(initialComponent).submit()
    }

    @Test
    fun `when recreation fails on start, then send error result and retry on next start`() {
        val initialComponent = mockGooglePayComponent()
        val recreatedComponent = mockGooglePayComponent()
        var createCalls = 0
        val manager = createManager(componentFactory = { _, _, _ ->
            createCalls++
            when (createCalls) {
                1 -> initialComponent
                2 -> throw IllegalStateException("Recreation failed")
                else -> recreatedComponent
            }
        })
        val initialConfig = createConfigurationDTO(amountValue = 1000L)
        val updatedConfig = createConfigurationDTO(amountValue = 2500L)

        initializeAndMakeAvailable(manager, Constants.GOOGLE_PAY_ADVANCED_COMPONENT_KEY, initialConfig)
        manager.start(updatedConfig, Constants.GOOGLE_PAY_ADVANCED_COMPONENT_KEY)

        val events = captureCommunicationModels()
        val errorEvent = events.last()
        assertEquals(ComponentCommunicationType.RESULT, errorEvent.type)
        assertEquals(Constants.GOOGLE_PAY_ADVANCED_COMPONENT_KEY, errorEvent.componentId)
        assertEquals(PaymentResultEnum.ERROR, errorEvent.paymentResult?.type)
        assertEquals("Recreation failed", errorEvent.paymentResult?.reason)
        assertTrue(assignedComponents.isEmpty())

        manager.start(updatedConfig, Constants.GOOGLE_PAY_ADVANCED_COMPONENT_KEY)

        assertEquals(3, createCalls)
        assertSame(recreatedComponent, assignedComponents.single())
        verify(recreatedComponent).submit()
    }

    @Test
    fun `when start throws exception without message, then send fallback error reason`() {
        val initialComponent = mockGooglePayComponent()
        var createCalls = 0
        val manager = createManager(componentFactory = { _, _, _ ->
            createCalls++
            if (createCalls == 1) initialComponent else throw IllegalStateException()
        })
        val initialConfig = createConfigurationDTO(amountValue = 1000L)
        val updatedConfig = createConfigurationDTO(amountValue = 2500L)

        initializeAndMakeAvailable(manager, Constants.GOOGLE_PAY_ADVANCED_COMPONENT_KEY, initialConfig)
        manager.start(updatedConfig, Constants.GOOGLE_PAY_ADVANCED_COMPONENT_KEY)

        val errorEvent = captureCommunicationModels().last()
        assertEquals(ComponentCommunicationType.RESULT, errorEvent.type)
        assertEquals(Constants.GOOGLE_PAY_ADVANCED_COMPONENT_KEY, errorEvent.componentId)
        assertEquals(PaymentResultEnum.ERROR, errorEvent.paymentResult?.type)
        assertEquals("Google Pay start failed", errorEvent.paymentResult?.reason)
    }

    @Test
    fun `when start is called without initialized component, then send error result`() {
        val manager = createManager()
        val config = createConfigurationDTO(amountValue = 1000L)
        manager.initialize(googlePayPaymentMethod, Constants.GOOGLE_PAY_ADVANCED_COMPONENT_KEY, config)

        manager.start(config, Constants.GOOGLE_PAY_ADVANCED_COMPONENT_KEY)

        val event = captureCommunicationModels().single()
        assertEquals(ComponentCommunicationType.RESULT, event.type)
        assertEquals(Constants.GOOGLE_PAY_ADVANCED_COMPONENT_KEY, event.componentId)
        assertEquals(PaymentResultEnum.ERROR, event.paymentResult?.type)
        assertEquals("Google Pay component is not initialized or available.", event.paymentResult?.reason)
    }

    @Test
    fun `when start is called after dispose, then send error result`() {
        val initialComponent = mockGooglePayComponent()
        val manager = createManager(componentFactory = { _, _, _ -> initialComponent })
        val config = createConfigurationDTO(amountValue = 1000L)

        initializeAndMakeAvailable(manager, Constants.GOOGLE_PAY_ADVANCED_COMPONENT_KEY, config)
        manager.onDispose(Constants.GOOGLE_PAY_ADVANCED_COMPONENT_KEY)
        manager.start(config, Constants.GOOGLE_PAY_ADVANCED_COMPONENT_KEY)

        val events = captureCommunicationModels()
        assertEquals(2, events.size)
        val errorEvent = events.last()
        assertEquals(ComponentCommunicationType.RESULT, errorEvent.type)
        assertEquals(Constants.GOOGLE_PAY_ADVANCED_COMPONENT_KEY, errorEvent.componentId)
        assertEquals(PaymentResultEnum.ERROR, errorEvent.paymentResult?.type)
        assertEquals("Google Pay component is not initialized or available.", errorEvent.paymentResult?.reason)
        assertTrue(assignedComponents.isEmpty())
    }

    @Test
    fun `when session flow start is called without initialized component, then send error result`() {
        val manager = createManager()
        val config = createConfigurationDTO(amountValue = 1000L)
        manager.initialize(googlePayPaymentMethod, Constants.GOOGLE_PAY_SESSION_COMPONENT_KEY, config)

        manager.start(config, Constants.GOOGLE_PAY_SESSION_COMPONENT_KEY)

        val event = captureCommunicationModels().single()
        assertEquals(ComponentCommunicationType.RESULT, event.type)
        assertEquals(Constants.GOOGLE_PAY_SESSION_COMPONENT_KEY, event.componentId)
        assertEquals(PaymentResultEnum.ERROR, event.paymentResult?.type)
        assertEquals("Google Pay component is not initialized or available.", event.paymentResult?.reason)
    }

    @Test
    fun `when session flow is disposed, then send error result on start`() {
        val initialComponent = mockGooglePayComponent()
        val manager = createManager(componentFactory = { _, _, _ -> initialComponent })
        val config = createConfigurationDTO(amountValue = 1000L)

        initializeAndMakeAvailable(manager, Constants.GOOGLE_PAY_SESSION_COMPONENT_KEY, config)
        manager.onDispose(Constants.GOOGLE_PAY_SESSION_COMPONENT_KEY)
        manager.start(config, Constants.GOOGLE_PAY_SESSION_COMPONENT_KEY)

        val events = captureCommunicationModels()
        assertEquals(2, events.size)
        val errorEvent = events.last()
        assertEquals(ComponentCommunicationType.RESULT, errorEvent.type)
        assertEquals(Constants.GOOGLE_PAY_SESSION_COMPONENT_KEY, errorEvent.componentId)
        assertEquals(PaymentResultEnum.ERROR, errorEvent.paymentResult?.type)
        assertEquals("Google Pay component is not initialized or available.", errorEvent.paymentResult?.reason)
        assertTrue(assignedComponents.isEmpty())
    }

    @Test
    fun `when onAvailabilityResult succeeds, then send available result with button parameters`() {
        val component = mockGooglePayComponent(allowedPaymentMethods = "[{\"type\":\"CARD\"}]")
        val manager = createManager(componentFactory = { _, _, _ -> component })
        val config = createConfigurationDTO(amountValue = 1000L)

        initializeAndMakeAvailable(manager, Constants.GOOGLE_PAY_ADVANCED_COMPONENT_KEY, config)

        val event = captureCommunicationModels().single()
        assertEquals(ComponentCommunicationType.AVAILABILITY, event.type)
        val result = event.data as InstantPaymentSetupResultDTO
        assertEquals(InstantPaymentType.GOOGLE_PAY, result.instantPaymentType)
        assertTrue(result.isSupported)
        assertEquals("[{\"type\":\"CARD\"}]", result.resultData)
    }

    @Test
    fun `when onAvailabilityResult reports unavailable, then send unavailable result`() {
        val manager = createManager()
        val config = createConfigurationDTO(amountValue = 1000L)
        manager.initialize(googlePayPaymentMethod, Constants.GOOGLE_PAY_ADVANCED_COMPONENT_KEY, config)

        manager.onAvailabilityResult(isAvailable = false, paymentMethod = googlePayPaymentMethod)

        val event = captureCommunicationModels().single()
        val result = event.data as InstantPaymentSetupResultDTO
        assertFalse(result.isSupported)
        assertEquals("Google Pay is not available", result.resultData)
    }

    @Test
    fun `when setup throws during onAvailabilityResult, then send setup failed result`() {
        val manager = createManager(componentFactory = { _, _, _ ->
            throw IllegalStateException("Setup boom")
        })
        val config = createConfigurationDTO(amountValue = 1000L)

        initializeAndMakeAvailable(manager, Constants.GOOGLE_PAY_ADVANCED_COMPONENT_KEY, config)

        val event = captureCommunicationModels().single()
        val result = event.data as InstantPaymentSetupResultDTO
        assertFalse(result.isSupported)
        assertEquals("Google Pay setup failed", result.resultData)
    }

    @Test
    fun `when componentId is unknown, then onAvailabilityResult sends setup failed`() {
        val manager = createManager()
        val config = createConfigurationDTO(amountValue = 1000L)

        initializeAndMakeAvailable(manager, "UNKNOWN_COMPONENT_ID", config)

        val event = captureCommunicationModels().single()
        val result = event.data as InstantPaymentSetupResultDTO
        assertFalse(result.isSupported)
        assertEquals("Google Pay setup failed", result.resultData)
    }

    private fun createManager(
        componentFactory: (String, CheckoutConfiguration, PaymentMethod) -> GooglePayComponent = { _, _, _ ->
            mockGooglePayComponent()
        },
    ): GooglePayComponentManager =
        GooglePayComponentManager(
            activity = activity,
            sessionHolder = sessionHolder,
            componentFlutterInterface = componentFlutterInterface,
            assignCurrentComponent = { assignedComponents.add(it) },
            checkAvailability = { _, _, _ -> },
            componentFactory = componentFactory,
            componentViewFactory = { mock(AdyenComponentView::class.java) },
        )

    private fun initializeAndMakeAvailable(
        manager: GooglePayComponentManager,
        componentId: String,
        configurationDTO: InstantPaymentConfigurationDTO,
    ) {
        manager.initialize(googlePayPaymentMethod, componentId, configurationDTO)
        manager.onAvailabilityResult(isAvailable = true, paymentMethod = googlePayPaymentMethod)
    }

    private fun mockGooglePayComponent(allowedPaymentMethods: String = "[]"): GooglePayComponent =
        mock(GooglePayComponent::class.java).also {
            `when`(it.getGooglePayButtonParameters()).thenReturn(GooglePayButtonParameters(allowedPaymentMethods))
        }

    private fun captureCommunicationModels(): List<ComponentCommunicationModel> =
        mockingDetails(componentFlutterInterface)
            .invocations
            .filter { it.method.name == "onComponentCommunication" }
            .map { it.arguments[0] as ComponentCommunicationModel }

    private fun createConfigurationDTO(amountValue: Long): InstantPaymentConfigurationDTO =
        InstantPaymentConfigurationDTO(
            instantPaymentType = InstantPaymentType.GOOGLE_PAY,
            environment = Environment.TEST,
            clientKey = testClientKey,
            countryCode = "NL",
            amount = AmountDTO("EUR", amountValue),
            analyticsOptionsDTO = AnalyticsOptionsDTO(false, "1.16.0"),
            googlePayConfigurationDTO = GooglePayConfigurationDTO(
                googlePayEnvironment = GooglePayEnvironment.TEST,
            ),
        )
}
