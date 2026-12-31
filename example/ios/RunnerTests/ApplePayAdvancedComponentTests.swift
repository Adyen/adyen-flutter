@_spi(AdyenInternal) import Adyen
@testable import adyen_checkout
import Flutter
import XCTest
#if canImport(AdyenComponents)
    import AdyenComponents
#endif

@MainActor
final class ApplePayAdvancedComponentTests: XCTestCase {
    func test_handlePaymentEvent_withAcceptedResultCode_shouldFinalizeWithSuccess() throws {
        for resultCode in ["Authorised", "Received", "Pending"] {
            let sut = try makeSpyApplePayAdvancedComponent()

            sut.handlePaymentEvent(paymentEventDTO: makeFinishedEvent(resultCode: resultCode))

            XCTAssertEqual(sut.finalizedWithSuccess, [true], resultCode)
        }
    }

    func test_handlePaymentEvent_withNotAcceptedResultCode_shouldFinalizeWithFailure() throws {
        for resultCode in ["Refused", "Cancelled", "Error"] {
            let sut = try makeSpyApplePayAdvancedComponent()

            sut.handlePaymentEvent(paymentEventDTO: makeFinishedEvent(resultCode: resultCode))

            XCTAssertEqual(sut.finalizedWithSuccess, [false], resultCode)
        }
    }

    func test_handlePaymentEvent_withUnknownResultCode_shouldFinalizeWithSuccess() throws {
        for resultCode in ["PartiallyAuthorised", "", nil] {
            let sut = try makeSpyApplePayAdvancedComponent()

            sut.handlePaymentEvent(paymentEventDTO: makeFinishedEvent(resultCode: resultCode))

            XCTAssertEqual(sut.finalizedWithSuccess, [true], resultCode ?? "nil")
        }
    }

    // MARK: - Helpers

    private func makeFinishedEvent(resultCode: String?) -> PaymentEventDTO {
        PaymentEventDTO(paymentEventType: .finished, result: resultCode)
    }

    private func makeSpyApplePayAdvancedComponent() throws -> SpyApplePayAdvancedComponent {
        try SpyApplePayAdvancedComponent(
            componentFlutterApi: makeComponentFlutterInterface(),
            configuration: makeInstantPaymentConfigurationDTO(),
            paymentMethodResponse: #"{"type":"applepay","name":"Apple Pay","brands":["visa","mc"]}"#,
            componentId: "APPLE_PAY_ADVANCED_COMPONENT"
        )
    }

    private func makeInstantPaymentConfigurationDTO() -> InstantPaymentConfigurationDTO {
        InstantPaymentConfigurationDTO(
            instantPaymentType: .applePay,
            environment: .test,
            clientKey: testClientKey,
            countryCode: "NL",
            amount: AmountDTO(currency: "EUR", value: 1000),
            analyticsOptionsDTO: AnalyticsOptionsDTO(enabled: false, version: "0.0.0"),
            applePayConfigurationDTO: ApplePayConfigurationDTO(
                merchantId: "merchant.com.adyen.test",
                merchantName: "Test Merchant",
                allowOnboarding: true,
                hasOnSelectShippingMethod: false,
                hasOnSelectShippingContact: false,
                hasOnChangeCouponCode: false,
                hasOnAuthorize: false
            )
        )
    }
}

private final class SpyApplePayAdvancedComponent: ApplePayAdvancedComponent {
    private(set) var finalizedWithSuccess: [Bool] = []

    override func finalizeAndDismissComponent(success: Bool, completion: @escaping (() -> Void)) {
        finalizedWithSuccess.append(success)
        completion()
    }
}
