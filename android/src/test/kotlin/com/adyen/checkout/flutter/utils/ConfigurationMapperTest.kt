package com.adyen.checkout.flutter.utils

import com.adyen.checkout.card.BillingAddressMode
import com.adyen.checkout.card.CardConfiguration
import com.adyen.checkout.core.common.CardBrand
import com.adyen.checkout.core.common.CheckoutFieldVisibility
import com.adyen.checkout.core.common.Environment
import com.adyen.checkout.core.components.AnalyticsLevel
import com.adyen.checkout.core.components.CheckoutConfiguration
import com.adyen.checkout.dropin.DropInConfiguration
import com.adyen.checkout.flutter.generated.AnalyticsConfigurationDTO
import com.adyen.checkout.flutter.generated.AuthenticationConfigurationDTO
import com.adyen.checkout.flutter.generated.BillingAddressModeDTO
import com.adyen.checkout.flutter.generated.BillingAddressModeTypeDTO
import com.adyen.checkout.flutter.generated.BillingAddressParametersDTO
import com.adyen.checkout.flutter.generated.CardConfigurationDTO
import com.adyen.checkout.flutter.generated.CheckoutConfigurationDTO
import com.adyen.checkout.flutter.generated.CheckoutFieldVisibilityDTO
import com.adyen.checkout.flutter.generated.DropInConfigurationDTO
import com.adyen.checkout.flutter.generated.EnvironmentDTO
import com.adyen.checkout.flutter.generated.GooglePayAllowedCardDTO
import com.adyen.checkout.flutter.generated.GooglePayAllowedPaymentMethodsDTO
import com.adyen.checkout.flutter.generated.GooglePayButtonAppearanceDTO
import com.adyen.checkout.flutter.generated.GooglePayButtonThemeDTO
import com.adyen.checkout.flutter.generated.GooglePayButtonTypeDTO
import com.adyen.checkout.flutter.generated.GooglePayConfigurationDTO
import com.adyen.checkout.flutter.generated.GooglePayEnvironmentDTO
import com.adyen.checkout.flutter.generated.IssuerCountryCodesDTO
import com.adyen.checkout.flutter.generated.IssuerCountryCodesTypeDTO
import com.adyen.checkout.flutter.generated.MerchantInfoDTO
import com.adyen.checkout.flutter.generated.ShippingAddressParametersDTO
import com.adyen.checkout.flutter.generated.SoftwareInfoDTO
import com.adyen.checkout.flutter.generated.TotalPriceStatusDTO
import com.adyen.checkout.flutter.utils.ConfigurationMapper.toCheckoutConfiguration
import com.adyen.checkout.googlepay.BillingAddressParameters
import com.adyen.checkout.googlepay.GooglePayAllowedPaymentMethods
import com.adyen.checkout.googlepay.GooglePayButtonAppearance
import com.adyen.checkout.googlepay.GooglePayButtonTheme
import com.adyen.checkout.googlepay.GooglePayButtonType
import com.adyen.checkout.googlepay.GooglePayConfiguration
import com.adyen.checkout.googlepay.IssuerCountryCodes
import com.adyen.checkout.googlepay.MerchantInfo
import com.adyen.checkout.googlepay.ShippingAddressParameters
import com.adyen.checkout.googlepay.SoftwareInfo
import com.google.android.gms.wallet.WalletConstants
import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Assertions.assertNull
import org.junit.jupiter.api.Assertions.assertThrows
import org.junit.jupiter.api.Assertions.assertTrue
import org.junit.jupiter.api.Test

internal class ConfigurationMapperTest {
    @Test
    fun `when configuration is mapped then environment client key and submit button are kept`() {
        val result = checkoutConfiguration(environment = EnvironmentDTO.LIVE_EUROPE).toCheckoutConfiguration()

        assertEquals(Environment.LIVE_EUROPE, result.environment)
        assertEquals("test_client_key", result.clientKey)
        assertEquals(true, result.showSubmitButton)
    }

    @Test
    fun `when analytics is enabled then analytics level is all`() {
        val result = checkoutConfiguration(analyticsEnabled = true).toCheckoutConfiguration()

        assertEquals(AnalyticsLevel.ALL, result.analyticsConfiguration?.level)
    }

    @Test
    fun `when analytics is disabled then analytics level is none`() {
        val result = checkoutConfiguration(analyticsEnabled = false).toCheckoutConfiguration()

        assertEquals(AnalyticsLevel.NONE, result.analyticsConfiguration?.level)
    }

    @Test
    fun `when optional configurations are unset then no configuration is registered`() {
        val result = checkoutConfiguration().toCheckoutConfiguration()

        assertTrue(configurations(result).isEmpty())
    }

    @Test
    fun `when card is configured then every card field is mapped`() {
        val result =
            checkoutConfiguration(
                card =
                    CardConfigurationDTO(
                        billingAddressMode =
                            billingAddressMode(
                                type = BillingAddressModeTypeDTO.FULL,
                                supportedCountryCodes = listOf("NL", "BE"),
                                hideForCardBrands = listOf("visa"),
                            ),
                        koreanAuthenticationVisibility = CheckoutFieldVisibilityDTO.SHOW,
                        showCardholderName = true,
                        showSecurityCode = false,
                        showSecurityCodeForStoredCard = true,
                        showStorePaymentMethod = false,
                        showCardScanner = true,
                        socialSecurityNumberVisibility = CheckoutFieldVisibilityDTO.AUTO,
                        supportedCardBrands = listOf("visa", "mc"),
                    ),
            ).toCheckoutConfiguration()

        val card = result.configurationOf<CardConfiguration>()
        assertEquals(
            BillingAddressMode.Full(
                supportedCountryCodes = setOf("NL", "BE"),
                hideForCardBrands = setOf(CardBrand.VISA),
            ),
            card.billingAddressMode,
        )
        assertEquals(CheckoutFieldVisibility.SHOW, card.koreanAuthenticationVisibility)
        assertEquals(true, card.showCardholderName)
        assertEquals(false, card.showSecurityCode)
        assertEquals(true, card.showSecurityCodeForStoredCard)
        assertEquals(false, card.showStorePaymentMethod)
        assertEquals(true, card.showCardScanner)
        assertNull(card.socialSecurityNumberVisibility)
        assertEquals(listOf(CardBrand.VISA, CardBrand.MASTERCARD), card.supportedCardBrands)
        assertNull(card.showSupportedCardBrandLogos)
        assertNull(card.installmentConfiguration)
    }

    @Test
    fun `when card field visibility is hide then it maps to hide`() {
        val result =
            checkoutConfiguration(
                card =
                    cardConfiguration(billingAddressMode(BillingAddressModeTypeDTO.NONE)).copy(
                        socialSecurityNumberVisibility = CheckoutFieldVisibilityDTO.HIDE,
                    ),
            ).toCheckoutConfiguration()

        assertEquals(
            CheckoutFieldVisibility.HIDE,
            result.configurationOf<CardConfiguration>().socialSecurityNumberVisibility,
        )
    }

    @Test
    fun `when drop-in is configured then every drop-in field is mapped`() {
        val result =
            checkoutConfiguration(
                dropIn =
                    DropInConfigurationDTO(
                        hideStoredPaymentMethods = true,
                        startWithLastStoredPaymentMethod = false,
                    ),
            ).toCheckoutConfiguration()

        val dropIn = result.configurationOf<DropInConfiguration>()
        assertEquals(true, dropIn.hideStoredPaymentMethods)
        assertEquals(false, dropIn.startWithLastStoredPaymentMethod)
    }

    @Test
    fun `when authentication is configured then the app url is mapped`() {
        val result =
            checkoutConfiguration(
                authentication =
                    AuthenticationConfigurationDTO(threeDSRequestorAppURL = "https://merchant.example/3ds"),
            ).toCheckoutConfiguration()

        val authentication = result.authenticationConfiguration()
        assertEquals("https://merchant.example/3ds", authentication.field("threeDSRequestorAppURL"))
    }

    @Test
    fun `when google pay is configured then every google pay field is mapped`() {
        val allowedPaymentMethods =
            GooglePayAllowedPaymentMethodsDTO(
                card =
                    GooglePayAllowedCardDTO(
                        allowedAuthMethods = listOf("PAN_ONLY"),
                        allowedCardNetworks = listOf("VISA"),
                        allowPrepaidCards = false,
                        allowCreditCards = true,
                        issuerCountryCodes =
                            IssuerCountryCodesDTO(IssuerCountryCodesTypeDTO.BLOCKED, listOf("US")),
                        assuranceDetailsRequired = true,
                        billingAddressRequired = true,
                        billingAddressParameters =
                            BillingAddressParametersDTO(format = "FULL", isPhoneNumberRequired = true),
                    ),
            )
        val result =
            checkoutConfiguration(
                googlePay =
                    GooglePayConfigurationDTO(
                        googlePayEnvironment = GooglePayEnvironmentDTO.PRODUCTION,
                        countryCode = " nl ",
                        merchantAccount = "MerchantAccount",
                        merchantInfo =
                            MerchantInfoDTO(
                                merchantName = "Merchant",
                                softwareInfo = SoftwareInfoDTO(id = "flutter", version = "2.0.0"),
                            ),
                        totalPriceStatus = TotalPriceStatusDTO.FINAL_PRICE,
                        isEmailRequired = true,
                        isExistingPaymentMethodRequired = false,
                        isShippingAddressRequired = true,
                        shippingAddressParameters =
                            ShippingAddressParametersDTO(
                                allowedCountryCodes = listOf("NL"),
                                isPhoneNumberRequired = true,
                            ),
                        allowedPaymentMethods = allowedPaymentMethods,
                        checkoutOption = "COMPLETE_IMMEDIATE_PURCHASE",
                        appearance =
                            GooglePayButtonAppearanceDTO(
                                theme = GooglePayButtonThemeDTO.DARK,
                                type = GooglePayButtonTypeDTO.PAY,
                                cornerRadius = 12,
                            ),
                    ),
            ).toCheckoutConfiguration()

        val googlePay = result.configurationOf<GooglePayConfiguration>()
        assertEquals("MerchantAccount", googlePay.merchantAccount)
        assertEquals(WalletConstants.ENVIRONMENT_PRODUCTION, googlePay.googlePayEnvironment)
        assertEquals("FINAL", googlePay.totalPriceStatus)
        assertEquals("NL", googlePay.countryCode)
        assertEquals(
            MerchantInfo(merchantName = "Merchant", softwareInfo = SoftwareInfo(id = "flutter", version = "2.0.0")),
            googlePay.merchantInfo,
        )
        assertEquals(
            nativeMapping { allowedPaymentMethods.toNativeAllowedPaymentMethods() },
            googlePay.allowedPaymentMethods,
        )
        assertEquals(true, googlePay.isEmailRequired)
        assertEquals(false, googlePay.isExistingPaymentMethodRequired)
        assertEquals(true, googlePay.isShippingAddressRequired)
        assertEquals(
            ShippingAddressParameters(allowedCountryCodes = listOf("NL"), isPhoneNumberRequired = true),
            googlePay.shippingAddressParameters,
        )
        assertEquals("COMPLETE_IMMEDIATE_PURCHASE", googlePay.checkoutOption)
        assertEquals(
            GooglePayButtonAppearance(
                theme = GooglePayButtonTheme.DARK,
                type = GooglePayButtonType.PAY,
                cornerRadius = 12,
            ),
            googlePay.appearance,
        )
    }

    @Test
    fun `when google pay country code is blank then it throws an error`() {
        val configuration = checkoutConfiguration(googlePay = googlePayConfiguration(countryCode = "  "))

        val error = assertThrows(IllegalArgumentException::class.java) { configuration.toCheckoutConfiguration() }

        assertEquals("countryCode is required when Google Pay is configured.", error.message)
    }

    @Test
    fun `when billing address mode is none then it maps to none`() {
        val result = nativeMapping { billingAddressMode(BillingAddressModeTypeDTO.NONE).toNativeBillingAddressMode() }

        assertEquals(BillingAddressMode.None(), result)
    }

    @Test
    fun `when billing address mode is postal code then it maps to postal code with hidden brands`() {
        val result =
            nativeMapping {
                billingAddressMode(
                    type = BillingAddressModeTypeDTO.POSTAL_CODE,
                    hideForCardBrands = listOf("visa", "mc", "visa"),
                ).toNativeBillingAddressMode()
            }

        assertEquals(
            BillingAddressMode.PostalCode(hideForCardBrands = setOf(CardBrand.VISA, CardBrand.MASTERCARD)),
            result,
        )
    }

    @Test
    fun `when billing address mode is full then it maps to full with country codes and hidden brands`() {
        val result =
            nativeMapping {
                billingAddressMode(
                    type = BillingAddressModeTypeDTO.FULL,
                    supportedCountryCodes = listOf("NL", "BE", "NL"),
                    hideForCardBrands = listOf("visa"),
                ).toNativeBillingAddressMode()
            }

        assertEquals(
            BillingAddressMode.Full(
                supportedCountryCodes = setOf("NL", "BE"),
                hideForCardBrands = setOf(CardBrand.VISA),
            ),
            result,
        )
    }

    @Test
    fun `when billing address mode is full without country codes then all countries are supported`() {
        val result = nativeMapping { billingAddressMode(BillingAddressModeTypeDTO.FULL).toNativeBillingAddressMode() }

        assertEquals(BillingAddressMode.Full(), result)
    }

    @Test
    fun `when issuer country codes are allowed then they map to allowed`() {
        val result =
            nativeMapping {
                IssuerCountryCodesDTO(IssuerCountryCodesTypeDTO.ALLOWED, listOf("NL")).toNativeIssuerCountryCodes()
            }

        assertEquals(IssuerCountryCodes.Allowed(codes = listOf("NL")), result)
    }

    @Test
    fun `when issuer country codes are blocked then they map to blocked`() {
        val result =
            nativeMapping {
                IssuerCountryCodesDTO(IssuerCountryCodesTypeDTO.BLOCKED, listOf("US", "GB"))
                    .toNativeIssuerCountryCodes()
            }

        assertEquals(IssuerCountryCodes.Blocked(codes = listOf("US", "GB")), result)
    }

    @Test
    fun `when button appearance is dark with corner radius then it maps to the native appearance`() {
        val result =
            nativeMapping {
                GooglePayButtonAppearanceDTO(
                    theme = GooglePayButtonThemeDTO.DARK,
                    type = GooglePayButtonTypeDTO.PAY,
                    cornerRadius = 8,
                ).toNativeAppearance()
            }

        assertEquals(
            GooglePayButtonAppearance(
                theme = GooglePayButtonTheme.DARK,
                type = GooglePayButtonType.PAY,
                cornerRadius = 8,
            ),
            result,
        )
    }

    @Test
    fun `when every button type is configured then it maps to the matching native type`() {
        val expected =
            mapOf(
                GooglePayButtonTypeDTO.BOOK to GooglePayButtonType.BOOK,
                GooglePayButtonTypeDTO.BUY to GooglePayButtonType.BUY,
                GooglePayButtonTypeDTO.CHECKOUT to GooglePayButtonType.CHECKOUT,
                GooglePayButtonTypeDTO.DONATE to GooglePayButtonType.DONATE,
                GooglePayButtonTypeDTO.ORDER to GooglePayButtonType.ORDER,
                GooglePayButtonTypeDTO.PAY to GooglePayButtonType.PAY,
                GooglePayButtonTypeDTO.PLAIN to GooglePayButtonType.PLAIN,
                GooglePayButtonTypeDTO.SUBSCRIBE to GooglePayButtonType.SUBSCRIBE,
                GooglePayButtonTypeDTO.PIX to GooglePayButtonType.PIX,
                GooglePayButtonTypeDTO.EWALLET to GooglePayButtonType.EWALLET,
            )

        val result =
            nativeMapping {
                expected.keys.associateWith { GooglePayButtonAppearanceDTO(type = it).toNativeAppearance().type }
            }

        assertEquals(expected, result)
    }

    @Test
    fun `when allowed payment methods are configured then card parameters are mapped`() {
        val result =
            nativeMapping {
                GooglePayAllowedPaymentMethodsDTO(
                    card =
                        GooglePayAllowedCardDTO(
                            allowedAuthMethods = listOf("PAN_ONLY"),
                            allowedCardNetworks = listOf("VISA", "MASTERCARD"),
                            allowPrepaidCards = false,
                            allowCreditCards = true,
                            issuerCountryCodes = IssuerCountryCodesDTO(IssuerCountryCodesTypeDTO.ALLOWED, listOf("NL")),
                            assuranceDetailsRequired = true,
                            billingAddressRequired = true,
                            billingAddressParameters =
                                BillingAddressParametersDTO(format = "FULL", isPhoneNumberRequired = true),
                        ),
                ).toNativeAllowedPaymentMethods()
            }

        assertEquals(
            GooglePayAllowedPaymentMethods(
                card =
                    GooglePayAllowedPaymentMethods.Card(
                        allowedAuthMethods = listOf("PAN_ONLY"),
                        allowedCardNetworks = listOf("VISA", "MASTERCARD"),
                        allowPrepaidCards = false,
                        allowCreditCards = true,
                        issuerCountryCodes = IssuerCountryCodes.Allowed(codes = listOf("NL")),
                        assuranceDetailsRequired = true,
                        billingAddressRequired = true,
                        billingAddressParameters =
                            BillingAddressParameters(format = "FULL", isPhoneNumberRequired = true),
                    ),
            ),
            result,
        )
    }

    @Test
    fun `when merchant info has software info then it maps to the native merchant info`() {
        val result =
            nativeMapping {
                MerchantInfoDTO(
                    merchantName = "Merchant",
                    softwareInfo = SoftwareInfoDTO(id = "flutter", version = "2.0.0"),
                ).toNativeMerchantInfo()
            }

        assertEquals(
            MerchantInfo(merchantName = "Merchant", softwareInfo = SoftwareInfo(id = "flutter", version = "2.0.0")),
            result,
        )
    }

    private fun checkoutConfiguration(
        environment: EnvironmentDTO = EnvironmentDTO.TEST,
        analyticsEnabled: Boolean = false,
        card: CardConfigurationDTO? = null,
        googlePay: GooglePayConfigurationDTO? = null,
        dropIn: DropInConfigurationDTO? = null,
        authentication: AuthenticationConfigurationDTO? = null,
    ) = CheckoutConfigurationDTO(
        environment = environment,
        clientKey = "test_client_key",
        analyticsConfiguration = AnalyticsConfigurationDTO(isEnabled = analyticsEnabled),
        showSubmitButton = true,
        card = card,
        googlePay = googlePay,
        dropIn = dropIn,
        authentication = authentication,
    )

    private fun cardConfiguration(billingAddressMode: BillingAddressModeDTO) =
        CardConfigurationDTO(
            billingAddressMode = billingAddressMode,
            koreanAuthenticationVisibility = CheckoutFieldVisibilityDTO.AUTO,
            showCardholderName = true,
            showSecurityCode = true,
            showSecurityCodeForStoredCard = true,
            showStorePaymentMethod = true,
            showCardScanner = true,
            socialSecurityNumberVisibility = CheckoutFieldVisibilityDTO.AUTO,
            supportedCardBrands = listOf("visa"),
        )

    private fun billingAddressMode(
        type: BillingAddressModeTypeDTO,
        supportedCountryCodes: List<String> = emptyList(),
        hideForCardBrands: List<String> = emptyList(),
    ) = BillingAddressModeDTO(
        type = type,
        supportedCountryCodes = supportedCountryCodes,
        hideForCardBrands = hideForCardBrands,
    )

    private fun googlePayConfiguration(countryCode: String) =
        GooglePayConfigurationDTO(
            googlePayEnvironment = GooglePayEnvironmentDTO.TEST,
            countryCode = countryCode,
        )

    private fun <T> nativeMapping(block: ConfigurationMapper.() -> T): T = ConfigurationMapper.block()

    private fun configurations(configuration: CheckoutConfiguration): Map<String, Any> {
        val field = CheckoutConfiguration::class.java.getDeclaredField("availableConfigurations")
        field.isAccessible = true
        @Suppress("UNCHECKED_CAST")
        return field.get(configuration) as Map<String, Any>
    }

    private inline fun <reified T : Any> CheckoutConfiguration.configurationOf(): T =
        configurations(this).values.filterIsInstance<T>().single()

    private fun CheckoutConfiguration.authenticationConfiguration(): Any =
        configurations(this).values.single { it.javaClass.simpleName == "AuthenticationConfiguration" }

    private fun Any.field(name: String): Any? =
        javaClass.getDeclaredField(name).apply { isAccessible = true }.get(this)
}
