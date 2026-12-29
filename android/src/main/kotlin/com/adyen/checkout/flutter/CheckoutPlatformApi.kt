package com.adyen.checkout.flutter

import android.content.res.Configuration
import android.view.ViewGroup
import android.widget.FrameLayout
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.ui.platform.ComposeView
import androidx.compose.ui.platform.ViewCompositionStrategy
import androidx.fragment.app.FragmentActivity
import androidx.lifecycle.lifecycleScope
import com.adyen.checkout.core.action.data.Action
import com.adyen.checkout.core.action.data.ActionComponentData
import com.adyen.checkout.core.common.CheckoutContext
import com.adyen.checkout.core.common.CheckoutResultCode
import com.adyen.checkout.core.components.ActionOnlyCheckoutCallbacks
import com.adyen.checkout.core.components.AdditionalDetailsResult
import com.adyen.checkout.core.components.AdvancedCheckoutResult
import com.adyen.checkout.core.components.Checkout
import com.adyen.checkout.core.components.CheckoutAction
import com.adyen.checkout.core.components.CheckoutController
import com.adyen.checkout.core.components.CheckoutLogLevel
import com.adyen.checkout.core.components.paymentmethod.CardPaymentMethod
import com.adyen.checkout.core.components.paymentmethod.RegularPaymentMethod
import com.adyen.checkout.core.components.paymentmethod.StoredCardPaymentMethod
import com.adyen.checkout.core.components.paymentmethod.StoredPaymentMethod
import com.adyen.checkout.core.error.CheckoutError
import com.adyen.checkout.cse.CheckoutEncryptor
import com.adyen.checkout.dropin.DropIn
import com.adyen.checkout.dropin.DropInLauncher
import com.adyen.checkout.dropin.DropInResult
import com.adyen.checkout.flutter.apiOnly.AdyenCSE
import com.adyen.checkout.flutter.apiOnly.CardValidation
import com.adyen.checkout.flutter.components.CheckoutComponentRegistry
import com.adyen.checkout.flutter.components.ComponentPlatformEventHandler
import com.adyen.checkout.flutter.generated.ActionComponentDataDTO
import com.adyen.checkout.flutter.generated.ActionOnlyFlutterApi
import com.adyen.checkout.flutter.generated.AdyenPigeonError
import com.adyen.checkout.flutter.generated.AdvancedCheckoutResultDTO
import com.adyen.checkout.flutter.generated.CardPaymentMethodDetailsDTO
import com.adyen.checkout.flutter.generated.CheckoutCallbacksDTO
import com.adyen.checkout.flutter.generated.CheckoutCardDTO
import com.adyen.checkout.flutter.generated.CheckoutConfigurationDTO
import com.adyen.checkout.flutter.generated.CheckoutEncryptedCardDTO
import com.adyen.checkout.flutter.generated.CheckoutEncryptorFieldDTO
import com.adyen.checkout.flutter.generated.CheckoutEventDTO
import com.adyen.checkout.flutter.generated.CheckoutEventTypeDTO
import com.adyen.checkout.flutter.generated.CheckoutHostApi
import com.adyen.checkout.flutter.generated.CheckoutLogLevelDTO
import com.adyen.checkout.flutter.generated.CheckoutSetupResultDTO
import com.adyen.checkout.flutter.generated.CheckoutThemeDTO
import com.adyen.checkout.flutter.generated.RegularPaymentMethodDTO
import com.adyen.checkout.flutter.generated.SessionResponseDTO
import com.adyen.checkout.flutter.generated.StoredCardPaymentMethodDetailsDTO
import com.adyen.checkout.flutter.generated.StoredPaymentMethodDTO
import com.adyen.checkout.flutter.session.CheckoutHolder
import com.adyen.checkout.flutter.utils.ConfigurationMapper.toCheckoutConfiguration
import com.adyen.checkout.flutter.utils.ErrorCodes
import com.adyen.checkout.flutter.utils.RedirectRouter
import com.adyen.checkout.flutter.utils.findPaymentMethod
import com.adyen.checkout.flutter.utils.toNativeTheme
import com.adyen.checkout.ui.theme.CheckoutTheme
import com.adyen.threeds2.ThreeDS2Service
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.launch
import kotlinx.coroutines.suspendCancellableCoroutine
import org.json.JSONObject
import java.util.UUID
import kotlin.coroutines.resume

internal class CheckoutPlatformApi(
    private val activity: FragmentActivity,
    private val checkoutHolder: CheckoutHolder,
    private val actionOnlyApi: ActionOnlyFlutterApi,
    private val eventHandler: ComponentPlatformEventHandler,
    private val dropInLauncher: DropInLauncher?,
    private val componentRegistry: CheckoutComponentRegistry,
) : CheckoutHostApi {
    private var actionController: CheckoutController? = null
    private var actionView: ComposeView? = null
    private var dropInCheckoutId: String? = null
        set(value) {
            field = value
            RedirectRouter.isDropInActive = value != null
        }

    override fun setupSession(
        sessionResponse: SessionResponseDTO,
        configuration: CheckoutConfigurationDTO,
        callbacks: CheckoutCallbacksDTO,
        callback: (Result<CheckoutSetupResultDTO>) -> Unit,
    ) {
        activity.lifecycleScope.launch {
            try {
                if (checkoutHolder.isActive()) {
                    throw AdyenPigeonError(
                        ErrorCodes.CHECKOUT_ALREADY_ACTIVE,
                        "Another checkout flow is already active.",
                    )
                }
                val nativeConfiguration = configuration.toCheckoutConfiguration()
                val result =
                    Checkout.setup(
                        sessionResponse = sessionResponse.toNativeSessionResponse(),
                        configuration = nativeConfiguration,
                    )
                when (result) {
                    is Checkout.Result.Error -> throw result.error.toPigeonError()
                    is Checkout.Result.Success -> {
                        val checkoutId = UUID.randomUUID().toString()
                        val reply = result.checkoutContext.toSessionSetupResult(checkoutId)
                        checkoutHolder.put(
                            checkoutId = checkoutId,
                            context = result.checkoutContext,
                            cardCallbacks = callbacks.card,
                            theme = configuration.theme,
                        )
                        callback(Result.success(reply))
                    }
                }
            } catch (error: Throwable) {
                callback(Result.failure(error.toPigeonError()))
            }
        }
    }

    override fun disposeCheckout(checkoutId: String) {
        checkoutHolder.remove(checkoutId)
        componentRegistry.clearCheckout(checkoutId)
    }

    override fun clearActiveCheckout() {
        hideAction()
        actionController = null
        dropInCheckoutId = null
        checkoutHolder.clear()
        componentRegistry.clear()
    }

    override fun isPaymentMethodAvailable(
        checkoutId: String,
        paymentMethodId: String,
        callback: (Result<Boolean>) -> Unit,
    ) {
        activity.lifecycleScope.launch {
            val reply =
                try {
                    val context =
                        checkoutHolder.get(checkoutId)
                            ?: throw AdyenPigeonError(ErrorCodes.CHECKOUT_NOT_FOUND, "Checkout is no longer active.")
                    val paymentMethod = context.findPaymentMethod(paymentMethodId)
                    Result.success(Checkout.isPaymentMethodAvailable(paymentMethod, context))
                } catch (error: CancellationException) {
                    callback(Result.failure(error.toPigeonError()))
                    throw error
                } catch (error: Throwable) {
                    Result.failure(error.toPigeonError())
                }
            callback(reply)
        }
    }

    override fun startDropIn(
        checkoutId: String,
        callback: (Result<Unit>) -> Unit
    ) {
        val context = checkoutHolder.get(checkoutId) as? CheckoutContext.Sessions
        val launcher = dropInLauncher
        when {
            context == null ->
                callback(
                    Result.failure(
                        AdyenPigeonError(ErrorCodes.GENERIC, "Drop-in requires an active session checkout."),
                    ),
                )

            dropInCheckoutId != null ->
                callback(
                    Result.failure(
                        AdyenPigeonError(ErrorCodes.CHECKOUT_ALREADY_ACTIVE, "Drop-in is already active."),
                    ),
                )

            launcher == null ->
                callback(
                    Result.failure(
                        AdyenPigeonError(ErrorCodes.GENERIC, "Drop-in is not available."),
                    ),
                )

            else -> {
                try {
                    dropInCheckoutId = checkoutId
                    val theme = checkoutHolder.getTheme(checkoutId)?.toNativeTheme(isNightMode()) ?: CheckoutTheme()
                    DropIn.start(launcher, context, theme)
                    callback(Result.success(Unit))
                } catch (error: Throwable) {
                    dropInCheckoutId = null
                    callback(Result.failure(error.toPigeonError()))
                }
            }
        }
    }

    fun onDropInResult(result: DropInResult) {
        val checkoutId = dropInCheckoutId ?: return
        dropInCheckoutId = null
        val event =
            when (result) {
                is DropInResult.Completed -> {
                    val sessionId =
                        (checkoutHolder.get(checkoutId) as? CheckoutContext.Sessions)
                            ?.checkoutSession
                            ?.sessionSetupResponse
                            ?.id
                            .orEmpty()
                    CheckoutEventDTO(
                        type = CheckoutEventTypeDTO.COMPLETE,
                        checkoutId = checkoutId,
                        resultCode = result.resultCode.value,
                        sessionId = sessionId,
                        // TODO - Recheck on a newer native release: sessionResult is not propagated by
                        //  Android Drop-in yet (DropInResult.Completed only carries the result code).
                        sessionResult = null,
                    )
                }

                is DropInResult.Failed ->
                    CheckoutEventDTO(
                        type = CheckoutEventTypeDTO.FAILURE,
                        checkoutId = checkoutId,
                        errorCode = ErrorCodes.GENERIC,
                        errorMessage = result.error,
                    )

                is DropInResult.Cancelled ->
                    CheckoutEventDTO(
                        type = CheckoutEventTypeDTO.FAILURE,
                        checkoutId = checkoutId,
                        errorCode = ErrorCodes.CANCELLED,
                        errorMessage = "Drop-in was cancelled by the shopper.",
                    )

                else ->
                    CheckoutEventDTO(
                        type = CheckoutEventTypeDTO.FAILURE,
                        checkoutId = checkoutId,
                        errorCode = ErrorCodes.GENERIC,
                        errorMessage = "Drop-in returned an unsupported result.",
                    )
            }
        eventHandler.send(event)
    }

    override fun handleAction(
        actionId: String,
        actionJson: String,
        configuration: CheckoutConfigurationDTO,
        callback: (Result<AdvancedCheckoutResultDTO>) -> Unit,
    ) {
        if (!checkoutHolder.beginAction(actionId)) {
            callback(
                Result.failure(
                    AdyenPigeonError(
                        ErrorCodes.CHECKOUT_ALREADY_ACTIVE,
                        "Another checkout flow is already active.",
                    ),
                ),
            )
            return
        }

        activity.lifecycleScope.launch {
            try {
                val action = Action.SERIALIZER.deserialize(JSONObject(actionJson))
                val setupResult =
                    Checkout.setup(
                        action = action,
                        configuration = configuration.toCheckoutConfiguration(),
                    )
                val context =
                    when (setupResult) {
                        is Checkout.Result.Error -> throw setupResult.error.toPigeonError()
                        is Checkout.Result.Success -> setupResult.checkoutContext
                    }
                val result = CompletableDeferred<AdvancedCheckoutResult>()
                val callbacks =
                    ActionOnlyCheckoutCallbacks(
                        onAdditionalDetails = { data ->
                            try {
                                requestActionAdditionalDetails(actionId, data)
                            } catch (error: Throwable) {
                                result.completeExceptionally(error.toPigeonError())
                                AdditionalDetailsResult.Completion(CheckoutResultCode.ERROR.value)
                            }
                        },
                        onFailure = { error ->
                            result.completeExceptionally(error.toPigeonError())
                        },
                        onComplete = { checkoutResult ->
                            result.complete(checkoutResult)
                        },
                    )
                val controller =
                    CheckoutController(
                        context = context,
                        callbacks = callbacks,
                        coroutineScope = activity.lifecycleScope,
                    )
                actionController = controller
                showAction(controller, configuration.theme)
                val checkoutResult = result.await()
                callback(Result.success(AdvancedCheckoutResultDTO(checkoutResult.resultCode.value)))
            } catch (error: Throwable) {
                callback(Result.failure(error.toPigeonError()))
            } finally {
                hideAction()
                actionController = null
                checkoutHolder.endAction(actionId)
            }
        }
    }

    override fun setLogLevel(level: CheckoutLogLevelDTO) {
        Checkout.setLogLevel(
            when (level) {
                CheckoutLogLevelDTO.VERBOSE -> CheckoutLogLevel.VERBOSE
                CheckoutLogLevelDTO.OFF -> CheckoutLogLevel.OFF
            },
        )
    }

    override fun encryptCard(
        card: CheckoutCardDTO,
        publicKey: String,
        callback: (Result<CheckoutEncryptedCardDTO>) -> Unit,
    ) {
        try {
            callback(Result.success(AdyenCSE.encryptCard(card, publicKey)))
        } catch (error: Throwable) {
            callback(Result.failure(error.toPigeonError()))
        }
    }

    override fun encryptField(
        field: CheckoutEncryptorFieldDTO,
        value: String,
        publicKey: String,
        callback: (Result<String>) -> Unit,
    ) {
        try {
            callback(Result.success(AdyenCSE.encryptField(field, value, publicKey)))
        } catch (error: Throwable) {
            callback(Result.failure(error.toPigeonError()))
        }
    }

    override fun validateCardNumber(
        cardNumber: String,
        enableLuhnCheck: Boolean
    ): Boolean = CardValidation.validateCardNumber(cardNumber, enableLuhnCheck)

    override fun validateCardExpiryDate(
        expiryMonth: String,
        expiryYear: String
    ): Boolean = CardValidation.validateCardExpiryDate(expiryMonth, expiryYear)

    override fun validateCardSecurityCode(
        securityCode: String,
        cardBrand: String?
    ): Boolean = CardValidation.validateCardSecurityCode(securityCode, cardBrand)

    override fun getThreeDS2SdkVersion(): String = ThreeDS2Service.INSTANCE.sdkVersion

    fun handleReturn(intent: android.content.Intent) {
        actionController?.handleReturn(intent)
    }

    fun teardown() {
        hideAction()
        actionController = null
        dropInCheckoutId = null
        checkoutHolder.clear()
    }

    private suspend fun requestActionAdditionalDetails(
        actionId: String,
        data: ActionComponentData,
    ): AdditionalDetailsResult =
        suspendCancellableCoroutine { continuation ->
            val dataJson = ActionComponentData.SERIALIZER.serialize(data).toString()
            actionOnlyApi.onAdditionalDetails(
                actionId,
                ActionComponentDataDTO(dataJson = dataJson),
            ) { response ->
                if (!continuation.isActive) return@onAdditionalDetails
                response.fold(
                    onSuccess = { result ->
                        continuation.resume(AdditionalDetailsResult.Completion(result.resultCode))
                    },
                    onFailure = { error -> continuation.resumeWith(Result.failure(error)) },
                )
            }
            continuation.invokeOnCancellation { }
        }

    private fun showAction(
        controller: CheckoutController,
        theme: CheckoutThemeDTO?,
    ) {
        val view =
            ComposeView(activity).apply {
                setViewCompositionStrategy(ViewCompositionStrategy.DisposeOnDetachedFromWindowOrReleasedFromPool)
                setContent {
                    CheckoutAction(controller = controller, theme = theme?.toNativeTheme(isSystemInDarkTheme()))
                }
            }
        actionView = view
        activity.addContentView(
            view,
            FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.MATCH_PARENT,
            ),
        )
    }

    private fun hideAction() {
        actionView?.let { view ->
            (view.parent as? ViewGroup)?.removeView(view)
        }
        actionView = null
    }

    private fun isNightMode(): Boolean =
        (activity.resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK) ==
            Configuration.UI_MODE_NIGHT_YES

    private fun SessionResponseDTO.toNativeSessionResponse(): com.adyen.checkout.core.sessions.SessionResponse =
        com.adyen.checkout.core.sessions
            .SessionResponse(id, sessionData)

    private fun CheckoutContext.Sessions.toSessionSetupResult(checkoutId: String): CheckoutSetupResultDTO =
        CheckoutSetupResultDTO(
            checkoutId = checkoutId,
            regularPaymentMethods = paymentMethods.regular.map { it.toDTO() },
            storedPaymentMethods = paymentMethods.stored.map { it.toDTO() },
        )

    private fun RegularPaymentMethod.toDTO(): RegularPaymentMethodDTO =
        RegularPaymentMethodDTO(
            id = id,
            type = type,
            name = name,
            card =
                (this as? CardPaymentMethod)?.let {
                    CardPaymentMethodDetailsDTO(
                        brands = it.brands.map { brand -> brand.txVariant },
                        fundingSource = it.fundingSource?.value,
                    )
                },
        )

    private fun StoredPaymentMethod.toDTO(): StoredPaymentMethodDTO =
        StoredPaymentMethodDTO(
            id = id,
            type = type,
            name = name,
            card =
                (this as? StoredCardPaymentMethod)?.let {
                    StoredCardPaymentMethodDetailsDTO(
                        brand = it.brand.txVariant,
                        lastFour = it.lastFour,
                        expiryMonth = it.expiryMonth,
                        expiryYear = it.expiryYear,
                    )
                },
        )

    private fun CheckoutError.toPigeonError(): AdyenPigeonError = AdyenPigeonError(code = code, message = message)

    private fun Throwable.toPigeonError(): AdyenPigeonError =
        when (this) {
            is AdyenPigeonError -> this
            is CheckoutEncryptor.Error -> AdyenPigeonError(code = code, message = message)
            else ->
                AdyenPigeonError(
                    code = ErrorCodes.GENERIC,
                    message = message ?: "Checkout failed.",
                )
        }
}
