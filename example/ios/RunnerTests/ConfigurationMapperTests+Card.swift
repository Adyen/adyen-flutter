@_spi(AdyenInternal) import Adyen
@testable import adyen_checkout
import UIKit
import XCTest

/// Spins the main run loop until `condition` holds or `timeout` elapses, so animated UIKit updates can complete.
@MainActor
func spinMainRunLoop(timeout: TimeInterval, until condition: () -> Bool) -> Bool {
    let deadline = Date().addingTimeInterval(timeout)
    while !condition(), Date() < deadline {
        RunLoop.main.run(until: Date().addingTimeInterval(0.01))
    }
    return condition()
}

/// Hosts a view in a window, as the Flutter platform view is in the app, so UIKit performs layout passes for it.
/// The returned window must be kept alive for as long as the view is used.
@MainActor
func hostInWindow(_ view: UIView) -> UIWindow {
    let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
    window.addSubview(view)
    window.isHidden = false
    return window
}

#if canImport(AdyenCard)
    @testable import AdyenCard
#endif
#if canImport(AdyenEncryption)
    @testable import AdyenEncryption
#endif

extension ConfigurationMapperTests {

    // MARK: - UnencryptedCard Mapping Tests

    func test_mapToUnencryptedCard_withAllFields_shouldMapCorrectly() {
        let sut = UnencryptedCardDTO(
            cardNumber: "4111111111111111",
            expiryMonth: "03",
            expiryYear: "2030",
            cvc: "737"
        )

        let result = sut.mapToUnencryptedCard()

        XCTAssertEqual(result.number, "4111111111111111")
        XCTAssertEqual(result.expiryMonth, "03")
        XCTAssertEqual(result.expiryYear, "2030")
        XCTAssertEqual(result.securityCode, "737")
    }

    // MARK: - CardConfigurationDTO Mapping Tests

    func test_localizationParameters_withShopperLocale_shouldBeSet() {
        let sut = createCardConfigurationDTO()

        let result = sut.mapToCardComponentConfiguration(shopperLocale: "nl-NL")

        XCTAssertNotNil(result.localizationParameters)
    }

    func test_localizationParameters_withoutShopperLocale_shouldBeNil() {
        let sut = createCardConfigurationDTO()

        let result = sut.mapToCardComponentConfiguration(shopperLocale: nil)

        XCTAssertNil(result.localizationParameters)
    }

    func test_showsHolderNameField_withRequired_shouldBeTrue() {
        let sut = createCardConfigurationDTO(holderNameRequired: true)

        let result = sut.mapToCardComponentConfiguration(shopperLocale: nil)

        XCTAssertTrue(result.showsHolderNameField)
    }

    func test_showsHolderNameField_withNotRequired_shouldBeFalse() {
        let sut = createCardConfigurationDTO(holderNameRequired: false)

        let result = sut.mapToCardComponentConfiguration(shopperLocale: nil)

        XCTAssertFalse(result.showsHolderNameField)
    }

    func test_showsStorePaymentMethodField_withEnabled_shouldBeTrue() {
        let sut = createCardConfigurationDTO(showStorePaymentField: true)

        let result = sut.mapToCardComponentConfiguration(shopperLocale: nil)

        XCTAssertTrue(result.showsStorePaymentMethodField)
    }

    func test_showsSecurityCodeField_withShow_shouldBeTrue() {
        let sut = createCardConfigurationDTO(showCvc: true)

        let result = sut.mapToCardComponentConfiguration(shopperLocale: nil)

        XCTAssertTrue(result.showsSecurityCodeField)
    }

    func test_showsSecurityCodeField_withHide_shouldBeFalse() {
        let sut = createCardConfigurationDTO(showCvc: false)

        let result = sut.mapToCardComponentConfiguration(shopperLocale: nil)

        XCTAssertFalse(result.showsSecurityCodeField)
    }

    func test_koreanAuthenticationMode_withShow_shouldBeShow() {
        let sut = createCardConfigurationDTO(kcpFieldVisibility: .show)

        let result = sut.mapToCardComponentConfiguration(shopperLocale: nil)

        XCTAssertEqual(result.koreanAuthenticationMode, .show)
    }

    func test_koreanAuthenticationMode_withHide_shouldBeHide() {
        let sut = createCardConfigurationDTO(kcpFieldVisibility: .hide)

        let result = sut.mapToCardComponentConfiguration(shopperLocale: nil)

        XCTAssertEqual(result.koreanAuthenticationMode, .hide)
    }

    func test_socialSecurityNumberMode_withShow_shouldBeShow() {
        let sut = createCardConfigurationDTO(socialSecurityNumberFieldVisibility: .show)

        let result = sut.mapToCardComponentConfiguration(shopperLocale: nil)

        XCTAssertEqual(result.socialSecurityNumberMode, .show)
    }

    func test_socialSecurityNumberMode_withHide_shouldBeHide() {
        let sut = createCardConfigurationDTO(socialSecurityNumberFieldVisibility: .hide)

        let result = sut.mapToCardComponentConfiguration(shopperLocale: nil)

        XCTAssertEqual(result.socialSecurityNumberMode, .hide)
    }

    func test_storedCardShowsSecurityCodeField_withShow_shouldBeTrue() {
        let sut = createCardConfigurationDTO(showCvcForStoredCard: true)

        let result = sut.mapToCardComponentConfiguration(shopperLocale: nil)

        XCTAssertTrue(result.stored.showsSecurityCodeField)
    }

    func test_storedCardShowsSecurityCodeField_withHide_shouldBeFalse() {
        let sut = createCardConfigurationDTO(showCvcForStoredCard: false)

        let result = sut.mapToCardComponentConfiguration(shopperLocale: nil)

        XCTAssertFalse(result.stored.showsSecurityCodeField)
    }

    // MARK: - Submit Button Mapping Tests

    func test_showsSubmitButton_withTrue_shouldBeTrue() {
        let sut = createCardConfigurationDTO()

        let result = sut.mapToCardComponentConfiguration(shopperLocale: nil, showsSubmitButton: true)

        XCTAssertTrue(result.showsSubmitButton)
    }

    func test_showsSubmitButton_withFalse_shouldBeFalse() {
        let sut = createCardConfigurationDTO()

        let result = sut.mapToCardComponentConfiguration(shopperLocale: nil, showsSubmitButton: false)

        XCTAssertFalse(result.showsSubmitButton)
    }

    func test_showsSubmitButton_withoutExplicitValue_shouldDefaultToTrue() {
        let sut = createCardConfigurationDTO()

        let result = sut.mapToCardComponentConfiguration(shopperLocale: nil)

        XCTAssertTrue(result.showsSubmitButton)
    }

    @MainActor
    func test_componentViewPreferredContentHeight_withSubmitButtonHidden_shouldReturnPositiveHeight() throws {
        let sut = makeBaseCardComponent(showSubmitButton: false)
        try showCardComponent(of: sut)

        let height = try XCTUnwrap(sut.componentViewPreferredContentHeight())
        let scrollView = try XCTUnwrap(sut.componentWrapperView.arrangedSubviews.first as? UIScrollView)

        XCTAssertGreaterThan(height, 0)
        XCTAssertFalse(scrollView.isScrollEnabled)
        XCTAssertFalse(scrollView.bounces)
        XCTAssertFalse(sut.componentWrapperView.isLayoutMarginsRelativeArrangement)
    }

    @MainActor
    func test_componentViewPreferredContentHeight_withSubmitButtonShown_shouldReturnPositiveHeight() throws {
        let sut = makeBaseCardComponent(showSubmitButton: true)
        try showCardComponent(of: sut)

        let height = try XCTUnwrap(sut.componentViewPreferredContentHeight())

        XCTAssertGreaterThan(height, 0)
        XCTAssertFalse(sut.componentWrapperView.isLayoutMarginsRelativeArrangement)
    }

    @MainActor
    func test_componentViewPreferredContentHeight_afterInvalidSubmitWithButtonHidden_shouldGrowForValidationErrors() throws {
        let sut = makeBaseCardComponent(showSubmitButton: false)
        try showCardComponent(of: sut)
        sut.componentWrapperView.frame = CGRect(x: 0, y: 0, width: 390, height: 100)
        let window = hostInWindow(sut.componentWrapperView)
        window.layoutIfNeeded()
        let initialHeight = try XCTUnwrap(sut.componentViewPreferredContentHeight())

        sut.submit()

        // Validation errors are shown through an animated hide, so the grown layout lands on a later layout pass.
        let didGrow = spinMainRunLoop(timeout: 2.0) {
            window.layoutIfNeeded()
            return (sut.componentViewPreferredContentHeight() ?? 0) > initialHeight
        }
        XCTAssertTrue(didGrow)
    }

    @MainActor
    func test_componentViewPreferredContentHeight_withoutCardComponent_shouldReturnNil() {
        let sut = makeBaseCardComponent(showSubmitButton: false)

        XCTAssertNil(sut.componentViewPreferredContentHeight())
    }

    // MARK: - InstallmentConfigurationDTO Mapping Tests

    func test_mapToInstallmentConfiguration_withDefaultAndCardBasedOptions_shouldMapCorrectly() {
        let sut = InstallmentConfigurationDTO(
            defaultOptions: DefaultInstallmentOptionsDTO(
                values: [3, 6, nil],
                includesRevolving: true
            ),
            cardBasedOptions: [
                CardBasedInstallmentOptionsDTO(
                    values: [9, 12, nil],
                    includesRevolving: false,
                    cardBrand: "visa"
                ),
                nil
            ],
            showInstallmentAmount: true
        )

        let result = sut.mapToInstallmentConfiguration()

        XCTAssertNotNil(result)
        XCTAssertEqual(result?.showInstallmentAmount, true)
        XCTAssertEqual(result?.defaultOptions?.regularInstallmentMonths, [3, 6])
        XCTAssertEqual(result?.defaultOptions?.includesRevolving, true)
        XCTAssertEqual(result?.cardBasedOptions?.count, 1)
        XCTAssertEqual(result?.cardBasedOptions?[CardType(rawValue: "visa")]?.regularInstallmentMonths, [9, 12])
        XCTAssertEqual(result?.cardBasedOptions?[CardType(rawValue: "visa")]?.includesRevolving, false)
    }

    func test_mapToInstallmentConfiguration_withCardBasedOptionsOnly_shouldMapCorrectly() {
        let sut = InstallmentConfigurationDTO(
            defaultOptions: nil,
            cardBasedOptions: [
                CardBasedInstallmentOptionsDTO(
                    values: [3, 6],
                    includesRevolving: true,
                    cardBrand: "mc"
                )
            ],
            showInstallmentAmount: false
        )

        let result = sut.mapToInstallmentConfiguration()

        XCTAssertNotNil(result)
        XCTAssertNil(result?.defaultOptions)
        XCTAssertEqual(result?.showInstallmentAmount, false)
        XCTAssertEqual(result?.cardBasedOptions?.count, 1)
        XCTAssertEqual(result?.cardBasedOptions?[CardType(rawValue: "mc")]?.regularInstallmentMonths, [3, 6])
        XCTAssertEqual(result?.cardBasedOptions?[CardType(rawValue: "mc")]?.includesRevolving, true)
    }

    func test_mapToInstallmentConfiguration_withNoOptions_shouldReturnNil() {
        let sut = InstallmentConfigurationDTO(
            defaultOptions: nil,
            cardBasedOptions: nil,
            showInstallmentAmount: true
        )

        let result = sut.mapToInstallmentConfiguration()

        XCTAssertNil(result)
    }

    func test_mapToCardComponentConfiguration_withInstallmentConfiguration_shouldMapInstallments() {
        let installmentConfiguration = InstallmentConfigurationDTO(
            defaultOptions: DefaultInstallmentOptionsDTO(
                values: [3, 6],
                includesRevolving: false
            ),
            cardBasedOptions: nil,
            showInstallmentAmount: false
        )
        let sut = createCardConfigurationDTO(installmentConfiguration: installmentConfiguration)

        let result = sut.mapToCardComponentConfiguration(shopperLocale: nil)

        XCTAssertNotNil(result.installmentConfiguration)
        XCTAssertEqual(result.installmentConfiguration?.defaultOptions?.regularInstallmentMonths, [3, 6])
        XCTAssertEqual(result.installmentConfiguration?.showInstallmentAmount, false)
    }

    // MARK: - AddressMode Mapping Tests

    func test_billingAddressMode_withFull_shouldBeFull() {
        let sut = createCardConfigurationDTO(addressMode: .full)

        let result = sut.mapToCardComponentConfiguration(shopperLocale: nil)

        XCTAssertEqual(result.billingAddress.mode, CardComponent.AddressFormType.full)
    }

    func test_billingAddressMode_withPostalCode_shouldBePostalCode() {
        let sut = createCardConfigurationDTO(addressMode: .postalCode)

        let result = sut.mapToCardComponentConfiguration(shopperLocale: nil)

        XCTAssertEqual(result.billingAddress.mode, CardComponent.AddressFormType.postalCode)
    }

    func test_billingAddressMode_withNone_shouldBeNone() {
        let sut = createCardConfigurationDTO(addressMode: .none)

        let result = sut.mapToCardComponentConfiguration(shopperLocale: nil)

        XCTAssertEqual(result.billingAddress.mode, CardComponent.AddressFormType.none)
    }

    // MARK: - Allowed Card Types Tests

    func test_allowedCardTypes_withMultipleTypes_shouldMapAll() {
        let sut = createCardConfigurationDTO(supportedCardTypes: ["visa", "mc", "amex"])

        let result = sut.mapToCardComponentConfiguration(shopperLocale: nil)

        XCTAssertNotNil(result.allowedCardTypes)
        XCTAssertEqual(result.allowedCardTypes?.count, 3)
        XCTAssertTrue(result.allowedCardTypes?.contains(CardType(rawValue: "visa")) ?? false)
        XCTAssertTrue(result.allowedCardTypes?.contains(CardType(rawValue: "mc")) ?? false)
        XCTAssertTrue(result.allowedCardTypes?.contains(CardType(rawValue: "amex")) ?? false)
    }

    func test_allowedCardTypes_withEmptyList_shouldBeNil() {
        let sut = createCardConfigurationDTO(supportedCardTypes: [])

        let result = sut.mapToCardComponentConfiguration(shopperLocale: nil)

        XCTAssertNil(result.allowedCardTypes)
    }

    func test_allowedCardTypes_withUppercase_shouldBeLowercased() {
        let sut = createCardConfigurationDTO(supportedCardTypes: ["VISA", "MC"])

        let result = sut.mapToCardComponentConfiguration(shopperLocale: nil)

        XCTAssertNotNil(result.allowedCardTypes)
        XCTAssertTrue(result.allowedCardTypes?.contains(CardType(rawValue: "visa")) ?? false)
        XCTAssertTrue(result.allowedCardTypes?.contains(CardType(rawValue: "mc")) ?? false)
    }

    func test_allowedCardTypes_withNilValues_shouldFilterNils() {
        let sut = createCardConfigurationDTO(supportedCardTypes: ["visa", nil, "mc"])

        let result = sut.mapToCardComponentConfiguration(shopperLocale: nil)

        XCTAssertNotNil(result.allowedCardTypes)
        XCTAssertEqual(result.allowedCardTypes?.count, 2)
    }

    // MARK: - UnencryptedCard Null Handling Tests

    func test_mapToUnencryptedCard_withNilCardNumber_shouldMapWithNilNumber() {
        let sut = makeUnencryptedCardSut(cardNumber: nil)

        let result = sut.mapToUnencryptedCard()

        XCTAssertNil(result.number)
        XCTAssertEqual(result.expiryMonth, "03")
        XCTAssertEqual(result.expiryYear, "2025")
        XCTAssertEqual(result.securityCode, "737")
    }

    func test_mapToUnencryptedCard_withNilExpiryMonth_shouldMapWithNilExpiryMonth() {
        let sut = makeUnencryptedCardSut(expiryMonth: nil)

        let result = sut.mapToUnencryptedCard()

        XCTAssertEqual(result.number, "4111111111111111")
        XCTAssertNil(result.expiryMonth)
        XCTAssertEqual(result.expiryYear, "2025")
    }

    func test_mapToUnencryptedCard_withNilExpiryYear_shouldMapWithNilExpiryYear() {
        let sut = makeUnencryptedCardSut(expiryYear: nil)

        let result = sut.mapToUnencryptedCard()

        XCTAssertEqual(result.number, "4111111111111111")
        XCTAssertEqual(result.expiryMonth, "03")
        XCTAssertNil(result.expiryYear)
    }

    func test_mapToUnencryptedCard_withNilCvc_shouldMapWithNilSecurityCode() {
        let sut = makeUnencryptedCardSut(cvc: nil)

        let result = sut.mapToUnencryptedCard()

        XCTAssertEqual(result.number, "4111111111111111")
        XCTAssertEqual(result.expiryMonth, "03")
        XCTAssertEqual(result.expiryYear, "2025")
        XCTAssertNil(result.securityCode)
    }

    func test_mapToUnencryptedCard_withAllNilFields_shouldMapToEmptyCard() {
        let sut = makeUnencryptedCardSut(cardNumber: nil, expiryMonth: nil, expiryYear: nil, cvc: nil)

        let result = sut.mapToUnencryptedCard()

        XCTAssertNil(result.number)
        XCTAssertNil(result.expiryMonth)
        XCTAssertNil(result.expiryYear)
        XCTAssertNil(result.securityCode)
    }

    private func makeUnencryptedCardSut(
        cardNumber: String? = "4111111111111111",
        expiryMonth: String? = "03",
        expiryYear: String? = "2025",
        cvc: String? = "737"
    ) -> UnencryptedCardDTO {
        UnencryptedCardDTO(
            cardNumber: cardNumber,
            expiryMonth: expiryMonth,
            expiryYear: expiryYear,
            cvc: cvc
        )
    }
}
