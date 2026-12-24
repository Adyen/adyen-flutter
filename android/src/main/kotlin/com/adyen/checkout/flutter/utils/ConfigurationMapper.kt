package com.adyen.checkout.flutter.utils

import com.adyen.checkout.authentication.authentication
import com.adyen.checkout.card.BillingAddressMode
import com.adyen.checkout.card.card
import com.adyen.checkout.core.common.CardBrand
import com.adyen.checkout.core.common.CheckoutFieldVisibility as SdkFieldVisibility
import com.adyen.checkout.core.common.Environment as SdkEnvironment
import com.adyen.checkout.core.components.AnalyticsConfiguration
import com.adyen.checkout.core.components.AnalyticsLevel
import com.adyen.checkout.core.components.CheckoutConfiguration
import com.adyen.checkout.dropin.dropIn
import com.adyen.checkout.flutter.generated.AnalyticsConfigurationDTO
import com.adyen.checkout.flutter.generated.BillingAddressModeDTO
import com.adyen.checkout.flutter.generated.BillingAddressModeTypeDTO
import com.adyen.checkout.flutter.generated.BillingAddressParametersDTO
import com.adyen.checkout.flutter.generated.CheckoutConfigurationDTO
import com.adyen.checkout.flutter.generated.CheckoutFieldVisibilityDTO
import com.adyen.checkout.flutter.generated.EnvironmentDTO
import com.adyen.checkout.flutter.generated.GooglePayAllowedCardDTO
import com.adyen.checkout.flutter.generated.GooglePayAllowedPaymentMethodsDTO
import com.adyen.checkout.flutter.generated.GooglePayButtonAppearanceDTO
import com.adyen.checkout.flutter.generated.GooglePayButtonThemeDTO
import com.adyen.checkout.flutter.generated.GooglePayButtonTypeDTO
import com.adyen.checkout.flutter.generated.GooglePayEnvironmentDTO
import com.adyen.checkout.flutter.generated.IssuerCountryCodesDTO
import com.adyen.checkout.flutter.generated.IssuerCountryCodesTypeDTO
import com.adyen.checkout.flutter.generated.MerchantInfoDTO
import com.adyen.checkout.flutter.generated.ShippingAddressParametersDTO
import com.adyen.checkout.flutter.generated.SoftwareInfoDTO
import com.adyen.checkout.flutter.generated.TotalPriceStatusDTO
import com.adyen.checkout.googlepay.BillingAddressParameters
import com.adyen.checkout.googlepay.GooglePayAllowedPaymentMethods
import com.adyen.checkout.googlepay.GooglePayButtonAppearance
import com.adyen.checkout.googlepay.GooglePayButtonTheme
import com.adyen.checkout.googlepay.GooglePayButtonType
import com.adyen.checkout.googlepay.IssuerCountryCodes
import com.adyen.checkout.googlepay.MerchantInfo
import com.adyen.checkout.googlepay.ShippingAddressParameters
import com.adyen.checkout.googlepay.SoftwareInfo
import com.adyen.checkout.googlepay.googlePay
import com.google.android.gms.wallet.WalletConstants

object ConfigurationMapper {
    fun CheckoutConfigurationDTO.toCheckoutConfiguration(): CheckoutConfiguration {
        val googlePayCountryCode = googlePay?.countryCode?.trim()?.uppercase()
        if (googlePay != null && googlePayCountryCode.isNullOrEmpty()) {
            throw IllegalArgumentException("countryCode is required when Google Pay is configured.")
        }

        return CheckoutConfiguration(
            environment = environment.toNativeEnvironment(),
            clientKey = clientKey,
            analyticsConfiguration = analyticsConfiguration.toNativeAnalyticsConfiguration(),
            showSubmitButton = showSubmitButton,
        ) {
            card?.let { configuration ->
                card(
                    billingAddressMode = configuration.billingAddressMode.toNativeBillingAddressMode(),
                    koreanAuthenticationVisibility =
                        configuration.koreanAuthenticationVisibility
                            .toNativeFieldVisibility(),
                    showCardholderName = configuration.showCardholderName,
                    showSecurityCode = configuration.showSecurityCode,
                    showSecurityCodeForStoredCard = configuration.showSecurityCodeForStoredCard,
                    showStorePaymentMethod = configuration.showStorePaymentMethod,
                    showCardScanner = configuration.showCardScanner,
                    socialSecurityNumberVisibility =
                        configuration.socialSecurityNumberVisibility
                            .toNativeFieldVisibility(),
                    supportedCardBrands =
                        configuration.supportedCardBrands
                            ?.map(::CardBrand),
                )
            }
            googlePay?.let { configuration ->
                googlePay(
                    merchantAccount = configuration.merchantAccount,
                    googlePayEnvironment = configuration.googlePayEnvironment.toWalletEnvironment(),
                    totalPriceStatus = configuration.totalPriceStatus?.toTotalPriceStatus(),
                    countryCode = googlePayCountryCode,
                    merchantInfo = configuration.merchantInfo?.toNativeMerchantInfo(),
                    allowedPaymentMethods = configuration.allowedPaymentMethods?.toNativeAllowedPaymentMethods(),
                    isEmailRequired = configuration.isEmailRequired,
                    isExistingPaymentMethodRequired = configuration.isExistingPaymentMethodRequired,
                    isShippingAddressRequired = configuration.isShippingAddressRequired,
                    shippingAddressParameters =
                        configuration.shippingAddressParameters
                            ?.toNativeShippingAddressParameters(),
                    checkoutOption = configuration.checkoutOption,
                    appearance = configuration.appearance?.toNativeAppearance(),
                )
            }
            dropIn?.let { configuration ->
                dropIn(
                    hideStoredPaymentMethods = configuration.hideStoredPaymentMethods,
                    startWithLastStoredPaymentMethod = configuration.startWithLastStoredPaymentMethod,
                )
            }
            authentication?.let { configuration ->
                authentication(threeDSRequestorAppURL = configuration.threeDSRequestorAppURL)
            }
        }
    }

    private fun EnvironmentDTO.toNativeEnvironment(): SdkEnvironment =
        when (this) {
            EnvironmentDTO.TEST -> SdkEnvironment.TEST
            EnvironmentDTO.LIVE_EUROPE -> SdkEnvironment.LIVE_EUROPE
            EnvironmentDTO.LIVE_UNITED_STATES -> SdkEnvironment.LIVE_UNITED_STATES
            EnvironmentDTO.LIVE_AUSTRALIA -> SdkEnvironment.LIVE_AUSTRALIA
            EnvironmentDTO.LIVE_APSE -> SdkEnvironment.LIVE_APSE
            EnvironmentDTO.LIVE_INDIA -> SdkEnvironment.LIVE_INDIA
            EnvironmentDTO.LIVE_NEA -> SdkEnvironment.LIVE_NEA
        }

    private fun AnalyticsConfigurationDTO.toNativeAnalyticsConfiguration(): AnalyticsConfiguration =
        AnalyticsConfiguration(
            level = if (isEnabled) AnalyticsLevel.ALL else AnalyticsLevel.NONE,
        )

    internal fun BillingAddressModeDTO.toNativeBillingAddressMode(): BillingAddressMode =
        when (type) {
            BillingAddressModeTypeDTO.NONE -> BillingAddressMode.None()
            BillingAddressModeTypeDTO.POSTAL_CODE ->
                BillingAddressMode.PostalCode(hideForCardBrands = hideForCardBrands.toCardBrands())
            BillingAddressModeTypeDTO.FULL ->
                BillingAddressMode.Full(
                    supportedCountryCodes = supportedCountryCodes.toSet(),
                    hideForCardBrands = hideForCardBrands.toCardBrands(),
                )
        }

    private fun List<String>.toCardBrands(): Set<CardBrand> = map(::CardBrand).toSet()

    private fun CheckoutFieldVisibilityDTO.toNativeFieldVisibility(): SdkFieldVisibility? =
        when (this) {
            CheckoutFieldVisibilityDTO.SHOW -> SdkFieldVisibility.SHOW
            CheckoutFieldVisibilityDTO.HIDE -> SdkFieldVisibility.HIDE
            CheckoutFieldVisibilityDTO.AUTO -> null
        }

    private fun GooglePayEnvironmentDTO.toWalletEnvironment(): Int =
        when (this) {
            GooglePayEnvironmentDTO.TEST -> WalletConstants.ENVIRONMENT_TEST
            GooglePayEnvironmentDTO.PRODUCTION -> WalletConstants.ENVIRONMENT_PRODUCTION
        }

    private fun TotalPriceStatusDTO.toTotalPriceStatus(): String =
        when (this) {
            TotalPriceStatusDTO.NOT_CURRENTLY_KNOWN -> "NOT_CURRENTLY_KNOWN"
            TotalPriceStatusDTO.ESTIMATED -> "ESTIMATED"
            TotalPriceStatusDTO.FINAL_PRICE -> "FINAL"
        }

    internal fun MerchantInfoDTO.toNativeMerchantInfo(): MerchantInfo =
        MerchantInfo(
            merchantName = merchantName,
            softwareInfo = softwareInfo?.toNativeSoftwareInfo(),
        )

    private fun SoftwareInfoDTO.toNativeSoftwareInfo(): SoftwareInfo = SoftwareInfo(id = id, version = version)

    internal fun GooglePayAllowedPaymentMethodsDTO.toNativeAllowedPaymentMethods(): GooglePayAllowedPaymentMethods =
        GooglePayAllowedPaymentMethods(card = card?.toNativeCard())

    private fun GooglePayAllowedCardDTO.toNativeCard(): GooglePayAllowedPaymentMethods.Card =
        GooglePayAllowedPaymentMethods.Card(
            allowedAuthMethods = allowedAuthMethods,
            allowedCardNetworks = allowedCardNetworks,
            allowPrepaidCards = allowPrepaidCards,
            allowCreditCards = allowCreditCards,
            issuerCountryCodes = issuerCountryCodes?.toNativeIssuerCountryCodes(),
            assuranceDetailsRequired = assuranceDetailsRequired,
            billingAddressRequired = billingAddressRequired,
            billingAddressParameters = billingAddressParameters?.toNativeBillingAddressParameters(),
        )

    internal fun IssuerCountryCodesDTO.toNativeIssuerCountryCodes(): IssuerCountryCodes =
        when (type) {
            IssuerCountryCodesTypeDTO.ALLOWED -> IssuerCountryCodes.Allowed(codes = codes)
            IssuerCountryCodesTypeDTO.BLOCKED -> IssuerCountryCodes.Blocked(codes = codes)
        }

    private fun BillingAddressParametersDTO.toNativeBillingAddressParameters(): BillingAddressParameters =
        BillingAddressParameters(
            format = format,
            isPhoneNumberRequired = isPhoneNumberRequired,
        )

    internal fun GooglePayButtonAppearanceDTO.toNativeAppearance(): GooglePayButtonAppearance =
        GooglePayButtonAppearance(
            theme = theme?.toNativeButtonTheme(),
            type = type?.toNativeButtonType(),
            cornerRadius = cornerRadius?.toInt(),
        )

    private fun GooglePayButtonThemeDTO.toNativeButtonTheme(): GooglePayButtonTheme =
        when (this) {
            GooglePayButtonThemeDTO.LIGHT -> GooglePayButtonTheme.LIGHT
            GooglePayButtonThemeDTO.DARK -> GooglePayButtonTheme.DARK
        }

    private fun GooglePayButtonTypeDTO.toNativeButtonType(): GooglePayButtonType =
        when (this) {
            GooglePayButtonTypeDTO.BOOK -> GooglePayButtonType.BOOK
            GooglePayButtonTypeDTO.BUY -> GooglePayButtonType.BUY
            GooglePayButtonTypeDTO.CHECKOUT -> GooglePayButtonType.CHECKOUT
            GooglePayButtonTypeDTO.DONATE -> GooglePayButtonType.DONATE
            GooglePayButtonTypeDTO.ORDER -> GooglePayButtonType.ORDER
            GooglePayButtonTypeDTO.PAY -> GooglePayButtonType.PAY
            GooglePayButtonTypeDTO.PLAIN -> GooglePayButtonType.PLAIN
            GooglePayButtonTypeDTO.SUBSCRIBE -> GooglePayButtonType.SUBSCRIBE
            GooglePayButtonTypeDTO.PIX -> GooglePayButtonType.PIX
            GooglePayButtonTypeDTO.EWALLET -> GooglePayButtonType.EWALLET
        }

    private fun ShippingAddressParametersDTO.toNativeShippingAddressParameters(): ShippingAddressParameters =
        ShippingAddressParameters(
            allowedCountryCodes = allowedCountryCodes,
            isPhoneNumberRequired = isPhoneNumberRequired,
        )
}
