import Adyen
@testable import adyen_checkout
import PassKit
import XCTest

final class RunnerTests: XCTestCase {
    func test_generatedCheckoutEventCarriesCheckoutIdentity() {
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

    func test_omittedShippingContactEditingUsesPassKitDefault() throws {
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
}
