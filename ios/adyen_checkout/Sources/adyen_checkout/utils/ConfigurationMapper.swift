import Adyen
import AdyenActions
import AdyenCard
import AdyenCheckout
import AdyenComponents
import AdyenDropIn
import AdyenEncryption
import AdyenUI
import Foundation

extension EnvironmentDTO {
    func toNativeEnvironment() -> Adyen.Environment {
        switch self {
        case .test: return .test
        case .liveEurope: return .liveEurope
        case .liveUnitedStates: return .liveUnitedStates
        case .liveAustralia: return .liveAustralia
        case .liveApse: return .liveApse
        case .liveIndia: return .liveIndia
        case .liveNea: return .liveNea
        }
    }
}

extension AmountDTO {
    func toNativeAmount() -> Adyen.Amount {
        Adyen.Amount(value: Int(value), currencyCode: currency)
    }
}

extension CheckoutConfigurationDTO {
    func toCheckoutConfiguration() throws -> AdyenCheckout.CheckoutConfiguration {
        let nativeTheme = theme?.toNativeTheme()
        let nativeCard = card?.toNativeConfiguration()
        let nativeApplePay = try applePay.map {
            try mapApplePayConfiguration(dto: $0, amount: $0.amount.toNativeAmount(), countryCode: $0.countryCode)
        }
        let nativeDropIn = dropIn?.toNativeConfiguration()
        let nativeAuthentication = try authentication?.toNativeConfiguration(theme: nativeTheme)
        var configuration = try AdyenCheckout.CheckoutConfiguration(
            environment: environment.toNativeEnvironment(),
            clientKey: clientKey,
            analyticsConfiguration: AnalyticsConfiguration(isEnabled: analyticsConfiguration.isEnabled)
        ) {
            if let nativeCard {
                nativeCard
            }
            if let nativeApplePay {
                nativeApplePay
            }
            if let nativeDropIn {
                nativeDropIn
            }
            if let nativeAuthentication {
                nativeAuthentication
            }
        }
        if let nativeTheme {
            configuration = configuration.theme(nativeTheme)
        }
        return configuration.showsSubmitButton(showSubmitButton)
    }
}

extension CheckoutConfigurationDTO {
    /// Apple Pay callbacks require an Apple Pay configuration, which supplies the currency code.
    func toApplePayCallbacks(
        callbacks: ApplePayCallbacksDTO?,
        callbacksApi: CheckoutCallbacksFlutterApi,
        checkoutId: String
    ) -> ApplePayCallbacks? {
        guard let callbacks, let applePay else { return nil }
        return callbacks.makeCallbacks(
            callbacksApi: callbacksApi,
            checkoutId: checkoutId,
            currencyCode: applePay.amount.currency
        )
    }
}

extension CardConfigurationDTO {
    func toNativeConfiguration() -> AdyenCard.CardConfiguration {
        CardConfiguration()
            .billingAddressMode(billingAddressMode.toNativeBillingAddressMode())
            .koreanAuthenticationVisibility(koreanAuthenticationVisibility.toNativeFieldVisibility())
            .socialSecurityNumberVisibility(socialSecurityNumberVisibility.toNativeFieldVisibility())
            .showCardholderName(showCardholderName)
            .showCardScanner(showCardScanner)
            .showSecurityCode(showSecurityCode)
            .showSecurityCodeForStoredCard(showSecurityCodeForStoredCard)
            .showStorePaymentMethod(showStorePaymentMethod)
            .supportedCardBrands(supportedCardBrands?.map { CardBrand(rawValue: $0) })
    }
}

extension BillingAddressModeDTO {
    func toNativeBillingAddressMode() -> AdyenCard.BillingAddressMode {
        let hiddenBrands = Set(hideForCardBrands.map { CardBrand(rawValue: $0) })
        switch type {
        case .none: return .none
        case .postalCode: return .postalCode(hideForCardBrands: hiddenBrands)
        case .full:
            return .full(supportedCountryCodes: Set(supportedCountryCodes), hideForCardBrands: hiddenBrands)
        }
    }
}

extension CheckoutFieldVisibilityDTO {
    func toNativeFieldVisibility() -> Adyen.CheckoutFieldVisibility {
        switch self {
        case .show: return .show
        case .hide: return .hide
        case .auto: return .auto
        }
    }
}

extension DropInConfigurationDTO {
    func toNativeConfiguration() -> AdyenDropIn.DropInConfiguration {
        DropInConfiguration()
            .hideStoredPaymentMethods(hideStoredPaymentMethods)
            .startWithLastStoredPaymentMethod(startWithLastStoredPaymentMethod)
    }
}

extension AuthenticationConfigurationDTO {
    func toNativeConfiguration(theme: CheckoutTheme?) throws -> AdyenActions.AuthenticationConfiguration {
        var configuration = AuthenticationConfiguration(theme: theme ?? .default)
        if let requestorAppURL = threeDSRequestorAppURL {
            guard let url = URL(string: requestorAppURL), url.scheme != nil else {
                throw CheckoutError(
                    code: .invalidConfiguration,
                    message: "The threeDSRequestorAppURL is not a valid URL: \(requestorAppURL)."
                )
            }
            configuration = configuration.requestorAppURL(url)
        }
        return configuration
    }
}

extension CheckoutCardDTO {
    func toCard() -> CheckoutCard {
        CheckoutCard(
            number: number,
            securityCode: securityCode,
            expiryMonth: expiryMonth,
            expiryYear: expiryYear
        )
    }
}

extension CheckoutEncryptedCard {
    func toDTO() -> CheckoutEncryptedCardDTO {
        CheckoutEncryptedCardDTO(
            encryptedCardNumber: number,
            encryptedExpiryMonth: expiryMonth,
            encryptedExpiryYear: expiryYear,
            encryptedSecurityCode: securityCode
        )
    }
}

extension CheckoutEncryptorFieldDTO {
    func toNativeField() -> CheckoutEncryptor.Field {
        switch self {
        case .cardNumber: return .cardNumber
        case .expiryMonth: return .expiryMonth
        case .expiryYear: return .expiryYear
        case .securityCode: return .securityCode
        case .kcpPassword: return .kcpPassword
        case .bankAccountNumber: return .bankAccountNumber
        case .bankRoutingNumber: return .bankRoutingNumber
        }
    }
}
