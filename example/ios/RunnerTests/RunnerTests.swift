import Adyen
@testable import adyen_checkout
import AdyenCard
import AdyenEncryption
import AdyenUI
import Contacts
import PassKit
import UIKit
import XCTest

final class RunnerTests: XCTestCase {
    func test_checkoutEvent_withComponentIdentity_shouldKeepIdentifiers() {
        let event = CheckoutEventDTO(
            type: .componentReady,
            checkoutId: "checkout-id",
            componentId: "component-id",
            requiresUserInteraction: true
        )

        XCTAssertEqual(event.checkoutId, "checkout-id")
        XCTAssertEqual(event.componentId, "component-id")
        XCTAssertEqual(event.requiresUserInteraction, true)
    }

    func test_applePayRequest_withOmittedShippingContactEditing_shouldUsePassKitDefault() throws {
        let request = try makeApplePayPaymentRequest(
            dto: ApplePayConfigurationDTO(
                merchantId: "",
                merchantName: "Test Merchant",
                amount: AmountDTO(currency: "EUR", value: 11295),
                countryCode: "NL"
            ),
            amount: Adyen.Amount(value: 11295, currencyCode: "EUR"),
            countryCode: "NL"
        )

        XCTAssertEqual(request.shippingContactEditingMode.rawValue, 1)
    }

    func test_applePayRequest_withShippingMethods_shouldConvertAmountsPerCurrency() throws {
        let amounts: [(currency: String, minorUnits: Int64, expected: String)] = [
            ("EUR", 1999, "19.99"),
            ("JPY", 500, "500"),
            ("KWD", 1234, "1.234")
        ]

        for amount in amounts {
            let amountDTO = AmountDTO(currency: amount.currency, value: amount.minorUnits)
            let configuration = ApplePayConfigurationDTO(
                merchantId: "merchant.test",
                merchantName: "Test Merchant",
                amount: amountDTO,
                countryCode: "NL",
                shippingMethods: [
                    ApplePayShippingMethodDTO(label: "Standard", detail: "3 days", amount: amountDTO, identifier: "standard")
                ]
            )

            let request = try makeApplePayPaymentRequest(
                dto: configuration,
                amount: Amount(value: Int(amount.minorUnits), currencyCode: amount.currency),
                countryCode: "NL"
            )

            XCTAssertEqual(request.shippingMethods?.first?.amount, NSDecimalNumber(string: amount.expected), amount.currency)
        }
    }

    func test_applePayContact_withMultiLineStreet_shouldSplitAddressLines() {
        let address = CNMutablePostalAddress()
        address.street = "Simon Carmiggeltstraat 6\nFloor 2"
        let contact = PKContact()
        contact.postalAddress = address

        XCTAssertEqual(contact.toCallbackDTO().addressLines, ["Simon Carmiggeltstraat 6", "Floor 2"])
    }

    func test_themeColors_withoutDarkColors_shouldUseLightValueInBothAppearances() {
        let theme = CheckoutThemeDTO(colors: CheckoutColorsDTO(background: 0xFF11_2233)).toNativeTheme()

        assertColor(theme.colors.background, equals: 0xFF11_2233, in: .light)
        assertColor(theme.colors.background, equals: 0xFF11_2233, in: .dark)
    }

    func test_themeColors_withDarkColors_shouldResolvePerAppearance() {
        let theme = CheckoutThemeDTO(
            colors: CheckoutColorsDTO(primary: 0xFF00_00FF),
            darkColors: CheckoutColorsDTO(primary: 0xFFFF_0000)
        ).toNativeTheme()

        assertColor(theme.colors.primary, equals: 0xFF00_00FF, in: .light)
        assertColor(theme.colors.primary, equals: 0xFFFF_0000, in: .dark)
    }

    func test_themeColors_withMissingValueOnOneSide_shouldFallBackToDefaultForThatAppearance() {
        let theme = CheckoutThemeDTO(
            colors: CheckoutColorsDTO(text: 0xFF11_2233),
            darkColors: CheckoutColorsDTO(background: 0xFF44_5566)
        ).toNativeTheme()

        assertColor(theme.colors.background, equals: CheckoutColors.default.background, in: .light)
        assertColor(theme.colors.background, equals: 0xFF44_5566, in: .dark)
        assertColor(theme.colors.text, equals: 0xFF11_2233, in: .light)
        assertColor(theme.colors.text, equals: CheckoutColors.default.text, in: .dark)
    }

    func test_themeColors_withNoValuesOnEitherSide_shouldKeepNativeDefault() {
        let theme = CheckoutThemeDTO(
            colors: CheckoutColorsDTO(),
            darkColors: CheckoutColorsDTO()
        ).toNativeTheme()

        assertColor(theme.colors.separator, equals: CheckoutColors.default.separator, in: .light)
        assertColor(theme.colors.separator, equals: CheckoutColors.default.separator, in: .dark)
    }

    func test_billingAddressMode_withFullType_shouldMapCountriesAndHiddenBrands() {
        let mode = BillingAddressModeDTO(
            type: .full,
            supportedCountryCodes: ["NL", "BE"],
            hideForCardBrands: ["amex"]
        ).toNativeBillingAddressMode()

        guard case let .full(countryCodes, hiddenBrands) = mode else {
            return XCTFail("Expected a full billing address mode.")
        }
        XCTAssertEqual(countryCodes, ["NL", "BE"])
        XCTAssertEqual(hiddenBrands, [CardBrand(rawValue: "amex")])
    }

    func test_billingAddressMode_withPostalCodeType_shouldMapHiddenBrands() {
        let mode = BillingAddressModeDTO(
            type: .postalCode,
            supportedCountryCodes: [],
            hideForCardBrands: ["maestro"]
        ).toNativeBillingAddressMode()

        guard case let .postalCode(hiddenBrands) = mode else {
            return XCTFail("Expected a postal code billing address mode.")
        }
        XCTAssertEqual(hiddenBrands, [CardBrand(rawValue: "maestro")])
    }

    func test_billingAddressMode_withNoneType_shouldMapToNone() {
        let mode = BillingAddressModeDTO(type: .none, supportedCountryCodes: [], hideForCardBrands: []).toNativeBillingAddressMode()

        guard case .none = mode else {
            return XCTFail("Expected no billing address mode.")
        }
    }

    func test_applePayButtonStyle_shouldMapToPassKitStyle() {
        XCTAssertEqual(ApplePayButtonStyleDTO.black.toNativeButtonStyle(), .black)
        XCTAssertEqual(ApplePayButtonStyleDTO.white.toNativeButtonStyle(), .white)
        XCTAssertEqual(ApplePayButtonStyleDTO.whiteOutline.toNativeButtonStyle(), .whiteOutline)
        XCTAssertEqual(ApplePayButtonStyleDTO.automatic.toNativeButtonStyle(), .automatic)
    }

    func test_applePayButtonType_shouldMapToPassKitType() {
        XCTAssertEqual(ApplePayButtonTypeDTO.plain.toNativeButtonType(), .plain)
        XCTAssertEqual(ApplePayButtonTypeDTO.buy.toNativeButtonType(), .buy)
        XCTAssertEqual(ApplePayButtonTypeDTO.tip.toNativeButtonType(), .tip)
    }

    func test_encryptorField_shouldMapEveryDTOValueToNativeField() {
        let mapping: [(CheckoutEncryptorFieldDTO, CheckoutEncryptor.Field)] = [
            (.cardNumber, .cardNumber),
            (.expiryMonth, .expiryMonth),
            (.expiryYear, .expiryYear),
            (.securityCode, .securityCode),
            (.kcpPassword, .kcpPassword),
            (.bankAccountNumber, .bankAccountNumber),
            (.bankRoutingNumber, .bankRoutingNumber)
        ]

        for (dto, expected) in mapping {
            XCTAssertEqual(dto.toNativeField(), expected)
        }
        XCTAssertEqual(Set(mapping.map(\.1)).count, mapping.count)
    }

    func test_applePayPaymentMethodType_shouldMapToDTOType() {
        XCTAssertEqual(PKPaymentMethodType.debit.toCallbackType(), .debit)
        XCTAssertEqual(PKPaymentMethodType.credit.toCallbackType(), .credit)
        XCTAssertEqual(PKPaymentMethodType.eMoney.toCallbackType(), .eMoney)
        XCTAssertEqual(PKPaymentMethodType.unknown.toCallbackType(), .unknown)
    }

    func test_authenticationConfiguration_withInvalidRequestorAppURL_shouldThrowInvalidConfiguration() {
        let configuration = AuthenticationConfigurationDTO(threeDSRequestorAppURL: "not a valid url")

        XCTAssertThrowsError(try configuration.toNativeConfiguration(theme: nil)) { error in
            XCTAssertEqual((error as? CheckoutError)?.code.rawValue, CheckoutError.Code.invalidConfiguration.rawValue)
        }
    }

    func test_authenticationConfiguration_withValidRequestorAppURL_shouldNotThrow() {
        let configuration = AuthenticationConfigurationDTO(threeDSRequestorAppURL: "myapp://3ds-return")

        XCTAssertNoThrow(try configuration.toNativeConfiguration(theme: nil))
    }

    private func assertColor(_ color: UIColor, equals argb: UInt32, in style: UIUserInterfaceStyle) {
        let expected: [CGFloat] = [
            CGFloat((argb >> 16) & 0xFF) / 255,
            CGFloat((argb >> 8) & 0xFF) / 255,
            CGFloat(argb & 0xFF) / 255,
            CGFloat(argb >> 24) / 255
        ]
        zip(components(of: color, in: style), expected).forEach { actualValue, expectedValue in
            XCTAssertEqual(actualValue, expectedValue, accuracy: 0.001)
        }
    }

    private func assertColor(_ color: UIColor, equals reference: UIColor, in style: UIUserInterfaceStyle) {
        XCTAssertEqual(components(of: color, in: style), components(of: reference, in: style))
    }

    private func components(of color: UIColor, in style: UIUserInterfaceStyle) -> [CGFloat] {
        let resolved = color.resolvedColor(with: UITraitCollection(userInterfaceStyle: style))
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var alpha: CGFloat = 0
        resolved.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        return [red, green, blue, alpha]
    }
}
