@_spi(AdyenInternal) import Adyen
@testable import adyen_checkout
import Flutter
import UIKit
import XCTest
#if canImport(AdyenCard)
    @testable import AdyenCard
#endif

@MainActor
final class CardComponentManagerTests: XCTestCase {
    func test_submitComponent_withMultipleRegisteredComponents_shouldSubmitOnlyMatchingComponent() {
        let manager = CardComponentManager()
        let firstComponent = makeSpyCardComponent(viewId: 1)
        let secondComponent = makeSpyCardComponent(viewId: 2)
        manager.register(baseComponent: firstComponent)
        manager.register(baseComponent: secondComponent)

        manager.submitComponent(viewId: 2)

        XCTAssertEqual(firstComponent.submitCount, 0)
        XCTAssertEqual(secondComponent.submitCount, 1)
    }

    func test_submitComponent_withUnknownViewId_shouldBeNoOp() {
        let manager = CardComponentManager()
        let component = makeSpyCardComponent(viewId: 1)
        manager.register(baseComponent: component)

        manager.submitComponent(viewId: 99)

        XCTAssertEqual(component.submitCount, 0)
    }

    func test_updateViewHeight_withMultipleRegisteredComponents_shouldNotifyOnlyMatchingComponent() {
        let manager = CardComponentManager()
        let firstComponent = makeSpyCardComponent(viewId: 1)
        let secondComponent = makeSpyCardComponent(viewId: 2)
        manager.register(baseComponent: firstComponent)
        manager.register(baseComponent: secondComponent)

        manager.updateViewHeight(viewId: 1)

        XCTAssertEqual(firstComponent.heightNotificationCount, 1)
        XCTAssertEqual(secondComponent.heightNotificationCount, 0)
    }

    func test_updateViewHeight_withUnchangedHeight_shouldSendResizeAgain() throws {
        let manager = CardComponentManager()
        let messenger = ComponentCommunicationRecordingMessenger()
        let component = makeBaseCardComponent(messenger: messenger)
        manager.register(baseComponent: component)
        try showCardComponent(of: component)
        let height = try XCTUnwrap(messenger.lastReportedHeight)
        let countBeforeRequest = messenger.recordedCommunications.count

        manager.updateViewHeight(viewId: component.viewId)

        XCTAssertEqual(messenger.recordedCommunications.count, countBeforeRequest + 1)
        XCTAssertEqual(messenger.lastReportedHeight, height)
    }

    func test_unregister_withRegisteredComponent_shouldStopRoutingSubmitToComponent() {
        let manager = CardComponentManager()
        let firstComponent = makeSpyCardComponent(viewId: 1)
        let secondComponent = makeSpyCardComponent(viewId: 2)
        manager.register(baseComponent: firstComponent)
        manager.register(baseComponent: secondComponent)

        manager.unregister(viewId: 1)
        manager.submitComponent(viewId: 1)
        manager.submitComponent(viewId: 2)

        XCTAssertEqual(firstComponent.submitCount, 0)
        XCTAssertEqual(secondComponent.submitCount, 1)
        XCTAssertTrue(manager.currentBaseComponent === secondComponent)
    }

    func test_onDispose_withReplacedComponent_shouldDisposeOnlyMatchingComponent() {
        let manager = CardComponentManager()
        let replacedComponent = makeSpyCardComponent(viewId: 1)
        let currentComponent = makeSpyCardComponent(viewId: 2)
        manager.register(baseComponent: replacedComponent)
        manager.register(baseComponent: currentComponent)

        manager.onDispose(viewId: 1)
        manager.submitComponent(viewId: 1)
        manager.submitComponent(viewId: 2)

        XCTAssertEqual(replacedComponent.disposeCount, 1)
        XCTAssertEqual(replacedComponent.submitCount, 0)
        XCTAssertEqual(currentComponent.disposeCount, 0)
        XCTAssertEqual(currentComponent.submitCount, 1)
        XCTAssertTrue(manager.currentBaseComponent === currentComponent)
    }

    func test_onDispose_withCurrentComponent_shouldDisposeAndClearCurrentBaseComponent() {
        let manager = CardComponentManager()
        let component = makeSpyCardComponent(viewId: 1)
        manager.register(baseComponent: component)

        manager.onDispose(viewId: 1)

        XCTAssertEqual(component.disposeCount, 1)
        XCTAssertNil(manager.currentBaseComponent)
    }

    func test_onDispose_withUnknownViewId_shouldKeepCurrentComponent() {
        let manager = CardComponentManager()
        let component = makeSpyCardComponent(viewId: 1)
        manager.register(baseComponent: component)

        manager.onDispose(viewId: 99)

        XCTAssertEqual(component.disposeCount, 0)
        XCTAssertTrue(manager.currentBaseComponent === component)
    }

    func test_submitComponent_afterComponentDeallocated_shouldBeNoOp() {
        let manager = CardComponentManager()
        let releasedComponent = registerTransientComponent(in: manager, viewId: 1)
        let currentComponent = makeSpyCardComponent(viewId: 2)
        manager.register(baseComponent: currentComponent)
        XCTAssertNil(releasedComponent.component)

        manager.submitComponent(viewId: 1)

        XCTAssertEqual(currentComponent.submitCount, 0)
        XCTAssertTrue(manager.currentBaseComponent === currentComponent)
    }

    func test_updateViewHeight_afterComponentDeallocated_shouldBeNoOp() {
        let manager = CardComponentManager()
        let releasedComponent = registerTransientComponent(in: manager, viewId: 1)
        let currentComponent = makeSpyCardComponent(viewId: 2)
        manager.register(baseComponent: currentComponent)
        XCTAssertNil(releasedComponent.component)

        manager.updateViewHeight(viewId: 1)

        XCTAssertEqual(currentComponent.heightNotificationCount, 0)
    }

    /// Registers a component that is only retained by the manager's weak registry, then returns a weak handle to it.
    private func registerTransientComponent(in manager: CardComponentManager, viewId: Int64) -> WeakSpyCardComponent {
        let component = makeSpyCardComponent(viewId: viewId)
        manager.register(baseComponent: component)
        return WeakSpyCardComponent(component: component)
    }

    func test_componentPlatformApi_submitComponent_withRegisteredCardComponent_shouldRouteToComponent() {
        let api = makeComponentPlatformApi()
        let component = makeSpyCardComponent(viewId: 7)
        api.register(cardBaseComponent: component)

        api.submitComponent(viewId: 7)

        XCTAssertEqual(component.submitCount, 1)
    }

    func test_componentPlatformApi_submitComponent_afterCardComponentDisposed_shouldNotSubmit() {
        let api = makeComponentPlatformApi()
        let component = makeSpyCardComponent(viewId: 7)
        api.register(cardBaseComponent: component)

        api.onDispose(componentId: CardComponentManager.Constants.cardAdvancedComponentId, viewId: 7)
        api.submitComponent(viewId: 7)

        XCTAssertEqual(component.disposeCount, 1)
        XCTAssertEqual(component.submitCount, 0)
    }

    func test_componentPlatformApi_onDispose_withoutViewId_shouldKeepCardComponent() {
        let api = makeComponentPlatformApi()
        let component = makeSpyCardComponent(viewId: 7)
        api.register(cardBaseComponent: component)

        api.onDispose(componentId: CardComponentManager.Constants.cardAdvancedComponentId, viewId: nil)

        XCTAssertEqual(component.disposeCount, 0)
    }

    // MARK: - Height Reporting

    func test_notifyHeightChanged_withFractionalHeight_shouldRoundUp() {
        let messenger = ComponentCommunicationRecordingMessenger()
        let sut = FixedHeightComponent(
            viewId: 1,
            componentId: "component",
            componentFlutterApi: ComponentFlutterInterface(binaryMessenger: messenger),
            componentPlatformApi: makeComponentPlatformApi()
        )

        sut.notifyHeightChanged()

        XCTAssertEqual(messenger.lastReportedHeight, 101)
    }

    // MARK: - Submit Button Hidden Layout

    func test_componentWrapperLayout_withSmallFrameAndSubmitButtonHidden_shouldNotCompressCardView() throws {
        let sut = makeBaseCardComponent(showSubmitButton: false)
        try showCardComponent(of: sut)
        sut.componentWrapperView.frame = CGRect(x: 0, y: 0, width: 390, height: 100)

        sut.componentWrapperView.layoutIfNeeded()

        let cardView = try XCTUnwrap(sut.cardComponent?.viewController.view)
        let preferredHeight = try XCTUnwrap(sut.componentViewPreferredContentHeight())
        XCTAssertGreaterThan(cardView.frame.height, 100)
        XCTAssertEqual(cardView.frame.width, 374)
        XCTAssertEqual(preferredHeight, cardView.frame.height + 16, accuracy: 1)
        XCTAssertEqual(sut.componentWrapperView.backgroundColor, cardView.backgroundColor)
        XCTAssertTrue(sut.componentWrapperView.clipsToBounds)
    }

    func test_notifyHeightChanged_withUnchangedHeight_shouldSendResizeOnlyOnce() throws {
        let messenger = ComponentCommunicationRecordingMessenger()
        let sut = makeBaseCardComponent(showSubmitButton: false, messenger: messenger)
        sut.componentWrapperView.frame = CGRect(x: 0, y: 0, width: 390, height: 100)
        try showCardComponent(of: sut)
        XCTAssertEqual(messenger.recordedCommunications.count, 1)

        sut.notifyHeightChanged()
        sut.notifyHeightChanged()
        XCTAssertEqual(messenger.recordedCommunications.count, 1)

        sut.notifyHeightChanged(force: true)
        XCTAssertEqual(messenger.recordedCommunications.count, 2)
    }

    /// Flutter does not lay out the view until it receives a height, so the first height must not depend on a layout pass.
    func test_attachCardView_beforeFirstLayoutAndSubmitButtonHidden_shouldSendResize() throws {
        let messenger = ComponentCommunicationRecordingMessenger()
        let sut = makeBaseCardComponent(showSubmitButton: false, messenger: messenger)
        XCTAssertEqual(sut.componentWrapperView.bounds, .zero)

        try showCardComponent(of: sut)

        XCTAssertGreaterThan(try XCTUnwrap(messenger.lastReportedHeight), 100)
    }

    func test_layout_withValidationErrorsShownAndCleared_shouldSendResizeWithoutExplicitNotify() throws {
        let messenger = ComponentCommunicationRecordingMessenger()
        let sut = makeBaseCardComponent(showSubmitButton: false, messenger: messenger)
        try showCardComponent(of: sut)
        sut.componentWrapperView.frame = CGRect(x: 0, y: 0, width: 390, height: 100)
        let window = hostInWindow(sut.componentWrapperView)
        window.layoutIfNeeded()
        let initialHeight = try XCTUnwrap(messenger.lastReportedHeight)
        sut.componentWrapperView.frame.size.height = CGFloat(initialHeight)

        // Calls the card component directly so no explicit height notification is involved.
        sut.cardComponent?.submit()
        let didGrow = spinMainRunLoop(timeout: 5.0) {
            window.layoutIfNeeded()
            return (messenger.lastReportedHeight ?? 0) > initialHeight
        }
        XCTAssertTrue(didGrow, "Reported heights: \(messenger.recordedCommunications.map { String(describing: $0.data) })")
        sut.componentWrapperView.frame.size.height = try CGFloat(XCTUnwrap(messenger.lastReportedHeight))

        sut.cardComponent?.cardViewController.resetForm()
        let didShrink = spinMainRunLoop(timeout: 5.0) {
            window.layoutIfNeeded()
            return messenger.lastReportedHeight == initialHeight
        }
        XCTAssertTrue(didShrink, "Reported heights: \(messenger.recordedCommunications.map { String(describing: $0.data) })")
    }

    func test_onDispose_withSubmitButtonHidden_shouldRemoveCardView() throws {
        let sut = makeBaseCardComponent(showSubmitButton: false)
        try showCardComponent(of: sut)
        XCTAssertFalse(sut.componentWrapperView.subviews.isEmpty)

        sut.onDispose()

        XCTAssertTrue(sut.componentWrapperView.subviews.isEmpty)
    }

    // MARK: - Submit Guard

    func test_submit_withEmptyCardInput_shouldLeaveSubmittingStateUnlocked() throws {
        let sut = makeBaseCardComponent()
        try showCardComponent(of: sut)

        sut.submit()

        XCTAssertFalse(sut.isSubmitting)
    }

    func test_submit_whilePaymentIsInFlight_shouldSubmitOnlyOnce() throws {
        let sut = makeBaseCardComponent()
        let publicKeyProvider = PendingPublicKeyProvider()
        let cardComponent = try makeFilledCardComponent(publicKeyProvider: publicKeyProvider)
        sut.showCardComponent(cardComponent: cardComponent)
        let fetchCountBeforeSubmit = publicKeyProvider.fetchCount

        sut.submit()
        sut.submit()

        XCTAssertTrue(sut.isSubmitting)
        XCTAssertEqual(publicKeyProvider.fetchCount, fetchCountBeforeSubmit + 1)

        sut.resetSubmittingState()
        sut.submit()

        XCTAssertEqual(publicKeyProvider.fetchCount, fetchCountBeforeSubmit + 2)
    }

    func test_submit_afterNativePayButtonSubmission_shouldNotSubmitAgain() throws {
        let sut = makeBaseCardComponent()
        let publicKeyProvider = StubPublicKeyProvider()
        let cardComponent = try makeFilledCardComponent(publicKeyProvider: publicKeyProvider)
        cardComponent.cardComponentDelegate = sut
        sut.showCardComponent(cardComponent: cardComponent)

        cardComponent.submit()
        let fetchCountAfterNativeSubmit = publicKeyProvider.fetchCount
        sut.submit()

        XCTAssertTrue(sut.isSubmitting)
        XCTAssertEqual(publicKeyProvider.fetchCount, fetchCountAfterNativeSubmit)
    }

    func test_advancedFlowDelegate_didFail_shouldInvokeOnError() throws {
        let sut = makeBaseCardComponent()
        try showCardComponent(of: sut)
        let paymentComponent = try XCTUnwrap(sut.cardComponent)
        var errorCallbackCount = 0
        let delegate = AdvancedFlowDelegate(
            componentFlutterApi: makeComponentFlutterInterface(),
            componentId: "CARD_ADVANCED_COMPONENT",
            onError: { errorCallbackCount += 1 }
        )

        delegate.didFail(with: PlatformError(errorDescription: "Network failure"), from: paymentComponent)

        XCTAssertEqual(errorCallbackCount, 1)
    }

    func test_finalizeAndDismiss_withFailure_shouldResetSubmittingStateAndKeepCardComponent() throws {
        let sut = makeBaseCardComponent()
        try sut.showCardComponent(cardComponent: makeFilledCardComponent(publicKeyProvider: PendingPublicKeyProvider()))
        sut.submit()
        XCTAssertTrue(sut.isSubmitting)
        let completed = expectation(description: "finalizeAndDismiss completes")

        sut.finalizeAndDismiss(success: false) {
            completed.fulfill()
        }

        wait(for: [completed], timeout: 2.0)
        XCTAssertFalse(sut.isSubmitting)
        XCTAssertNotNil(sut.cardComponent)
    }

    func test_cardSessionComponent_finalize_shouldKeepCardComponentOnlyAfterFailure() throws {
        let sut = makeCardSessionComponent()
        try startPayment(of: sut)
        let failed = expectation(description: "Failed payment is finalized")
        let succeeded = expectation(description: "Successful payment is finalized")

        sut.finalizeAndDismissSessionComponent(success: false) { failed.fulfill() }
        wait(for: [failed], timeout: 2.0)
        XCTAssertNotNil(sut.cardComponent)

        try startPayment(of: sut)
        sut.finalizeAndDismissSessionComponent(success: true) { succeeded.fulfill() }
        wait(for: [succeeded], timeout: 2.0)
        XCTAssertNil(sut.cardComponent)
    }

    func test_onDispose_withPaymentInFlight_shouldReleaseCardAndResetState() throws {
        let sut = makeBaseCardComponent()
        try sut.showCardComponent(cardComponent: makeFilledCardComponent(publicKeyProvider: PendingPublicKeyProvider()))
        sut.submit()
        XCTAssertTrue(sut.isSubmitting)

        sut.onDispose()

        XCTAssertNil(sut.cardComponent)
        XCTAssertTrue(sut.componentWrapperView.arrangedSubviews.isEmpty)
        XCTAssertFalse(sut.isSubmitting)
    }

    func test_cardAdvancedComponent_stopLoadingOnError_shouldResetSubmittingState() throws {
        let sut = CardAdvancedComponent(
            frame: .zero,
            viewIdentifier: 1,
            arguments: makeBaseCardComponentArguments(),
            binaryMessenger: FlutterBinaryMessengerStub(),
            componentFlutterApi: makeComponentFlutterInterface(),
            componentPlatformApi: makeComponentPlatformApi()
        )

        try sut.showCardComponent(cardComponent: makeFilledCardComponent(publicKeyProvider: PendingPublicKeyProvider()))
        sut.submit()
        XCTAssertTrue(sut.isSubmitting)

        sut.stopLoadingOnError()

        XCTAssertFalse(sut.isSubmitting)
    }

    func test_cardAdvancedComponent_submitWithFailingPublicKeyRequest_shouldUnlockAndReenableForm() throws {
        let messenger = ComponentCommunicationRecordingMessenger()
        let sut = CardAdvancedComponent(
            frame: .zero,
            viewIdentifier: 1,
            arguments: makeBaseCardComponentArguments(),
            binaryMessenger: messenger,
            componentFlutterApi: ComponentFlutterInterface(binaryMessenger: messenger),
            componentPlatformApi: makeComponentPlatformApi()
        )
        let cardComponent = try makeFilledCardComponent(publicKeyProvider: FailingPublicKeyProvider())
        cardComponent.delegate = try XCTUnwrap(sut.cardComponent?.delegate)
        sut.showCardComponent(cardComponent: cardComponent)

        sut.submit()

        let results = messenger.recordedCommunications.filter { $0.type == .result }
        XCTAssertEqual(results.map(\.paymentResult?.type), [.error])
        XCTAssertFalse(sut.isSubmitting)
        XCTAssertTrue(cardComponent.cardViewController.view.isUserInteractionEnabled)
        XCTAssertFalse(cardComponent.cardViewController.items.button.showsActivityIndicator)
    }

    func test_handlePaymentEvent_withUndecodableAction_shouldStopLoadingBeforeSendingError() {
        let messenger = ComponentCommunicationRecordingMessenger()
        let sut = SpyCardAdvancedComponent(
            frame: .zero,
            viewIdentifier: 1,
            arguments: makeBaseCardComponentArguments(),
            binaryMessenger: messenger,
            componentFlutterApi: ComponentFlutterInterface(binaryMessenger: messenger),
            componentPlatformApi: makeComponentPlatformApi()
        )

        sut.handlePaymentEvent(
            paymentEventDTO: PaymentEventDTO(paymentEventType: .action, data: ["type": "unsupported"])
        )

        XCTAssertEqual(sut.stopLoadingOnErrorCount, 1)
        let results = messenger.recordedCommunications.filter { $0.type == .result }
        XCTAssertEqual(results.map(\.paymentResult?.type), [.error])
    }

    func test_handlePaymentEvent_withUpdate_shouldUnlockCard() throws {
        let api = makeComponentPlatformApi()
        let sut = try makeSubmittedCardAdvancedComponent(viewId: 1, api: api)
        XCTAssertTrue(sut.isSubmitting)

        sendPaymentEvent(.update, to: api)

        XCTAssertFalse(sut.isSubmitting)
        XCTAssertEqual(sut.stopLoadingOnErrorCount, 1)
    }

    // MARK: - Multiple Cards

    func test_handlePaymentEvent_withCardRegisteredDuringPayment_shouldReachOnlySubmittedCard() throws {
        let api = makeComponentPlatformApi()
        let submittedCard = try makeSubmittedCardAdvancedComponent(viewId: 1, api: api)
        let newerCard = makeSpyCardAdvancedComponent(viewId: 2, api: api)

        sendPaymentEvent(.error, to: api)

        XCTAssertFalse(submittedCard.isSubmitting)
        XCTAssertEqual(submittedCard.stopLoadingOnErrorCount, 1)
        XCTAssertEqual(newerCard.stopLoadingOnErrorCount, 0)
    }

    func test_handlePaymentEvent_afterNewerCardWasDisposed_shouldReachSubmittedCard() throws {
        let api = makeComponentPlatformApi()
        let olderCard = makeSpyCardAdvancedComponent(viewId: 1, api: api)
        let newerCard = makeSpyCardAdvancedComponent(viewId: 2, api: api)
        api.onDispose(componentId: newerCard.componentId, viewId: 2)
        try submitFilledCard(on: olderCard)

        sendPaymentEvent(.error, to: api)

        XCTAssertFalse(olderCard.isSubmitting)
        XCTAssertEqual(olderCard.stopLoadingOnErrorCount, 1)
        XCTAssertEqual(newerCard.stopLoadingOnErrorCount, 0)
    }

    func test_handlePaymentEvent_afterSubmittedCardWasDisposed_shouldReachCurrentCard() throws {
        let api = makeComponentPlatformApi()
        let submittedCard = try makeSubmittedCardAdvancedComponent(viewId: 1, api: api)
        let newerCard = makeSpyCardAdvancedComponent(viewId: 2, api: api)
        api.onDispose(componentId: submittedCard.componentId, viewId: 1)

        sendPaymentEvent(.error, to: api)

        XCTAssertEqual(submittedCard.stopLoadingOnErrorCount, 0)
        XCTAssertEqual(newerCard.stopLoadingOnErrorCount, 1)
    }

    func test_sessionFlowHandler_withMultipleCards_shouldFinalizeOnlyCardThatFailed() throws {
        let handler = ComponentSessionFlowHandler(componentFlutterApi: makeComponentFlutterInterface())
        let cards = try (1...2).map { _ in try makeFilledCardComponent(publicKeyProvider: PendingPublicKeyProvider()) }
        var finalizedCards: [Int] = []
        for (index, card) in cards.enumerated() {
            handler.register(
                componentId: CardComponentManager.Constants.cardSessionComponentId,
                component: card,
                finalizeCallback: { _, completion in
                    finalizedCards.append(index)
                    completion()
                }
            )
        }

        handler.handleFailure(with: PlatformError(errorDescription: "Failure"), from: cards[0])
        handler.handleFailure(with: PlatformError(errorDescription: "Failure"), from: cards[1])

        XCTAssertEqual(finalizedCards, [0, 1])
    }

    // MARK: - Dismissal

    func test_cardSessionComponent_failureBeforePaymentStart_shouldKeepModallyPresentedFlutterScreen() throws {
        let flutterViewController = FlutterViewController(project: nil, nibName: nil, bundle: nil)
        let screen = UINavigationController(rootViewController: flutterViewController)
        try present(screen)
        let sut = makeCardSessionComponent()
        try sut.showCardComponent(cardComponent: makeFilledCardComponent(publicKeyProvider: PendingPublicKeyProvider()))
        sut.submit()
        XCTAssertTrue(sut.isSubmitting)

        finalizeFailedPayment(of: sut)

        XCTAssertFalse(sut.isSubmitting)
        XCTAssertNotNil(screen.presentingViewController)
        XCTAssertFalse(screen.isBeingDismissed)
    }

    func test_cardSessionComponent_failureAfterPaymentStart_shouldDismissPresentedViewController() throws {
        let actionViewController = UIViewController()
        try present(actionViewController)
        let sut = makeCardSessionComponent()
        try startPayment(of: sut)

        finalizeFailedPayment(of: sut)

        XCTAssertFalse(sut.isPaymentStarted)
        XCTAssertNil(actionViewController.presentingViewController)
    }

    // MARK: - Sessions

    func test_sessionFlowHandler_handleFailureBeforePaymentStart_shouldFallbackToRegisteredComponent() throws {
        let messenger = ComponentCommunicationRecordingMessenger()
        let flutterApi = ComponentFlutterInterface(binaryMessenger: messenger)
        let handler = ComponentSessionFlowHandler(componentFlutterApi: flutterApi)
        var finalizedWithSuccess: Bool?
        handler.register(
            componentId: CardComponentManager.Constants.cardSessionComponentId,
            finalizeCallback: { success, completion in
                finalizedWithSuccess = success
                completion()
            }
        )
        let sut = makeBaseCardComponent()
        try showCardComponent(of: sut)
        let paymentComponent = try XCTUnwrap(sut.cardComponent)

        handler.handleFailure(
            with: PlatformError(errorDescription: "Public key fetch failed"),
            from: paymentComponent
        )

        XCTAssertEqual(finalizedWithSuccess, false)
        XCTAssertEqual(messenger.recordedCommunications.count, 1)
        XCTAssertEqual(messenger.recordedCommunications.first?.type, .result)
        XCTAssertEqual(messenger.recordedCommunications.first?.paymentResult?.type, .error)
    }

    func test_sessionFlowHandler_handleFailureAfterOtherPaymentFlow_shouldFinalizeOnlyFailedComponent() throws {
        let messenger = ComponentCommunicationRecordingMessenger()
        let handler = ComponentSessionFlowHandler(
            componentFlutterApi: ComponentFlutterInterface(binaryMessenger: messenger)
        )
        let cardComponentId = CardComponentManager.Constants.cardSessionComponentId
        let applePayComponentId = ApplePayComponentManager.Constants.applePaySessionComponentId
        var finalizedComponentIds: [String] = []
        for componentId in [cardComponentId, applePayComponentId] {
            handler.register(
                componentId: componentId,
                finalizeCallback: { _, completion in
                    finalizedComponentIds.append(componentId)
                    completion()
                }
            )
        }
        handler.setCurrentFlow(componentId: applePayComponentId)
        let sut = makeBaseCardComponent()
        try showCardComponent(of: sut)
        let paymentComponent = try XCTUnwrap(sut.cardComponent)

        handler.handleFailure(
            with: PlatformError(errorDescription: "Public key fetch failed"),
            from: paymentComponent
        )

        XCTAssertEqual(finalizedComponentIds, [cardComponentId])
        XCTAssertEqual(messenger.recordedCommunications.map(\.componentId), [cardComponentId])
    }

    private func makeFilledCardComponent(publicKeyProvider: AnyPublicKeyProvider) throws -> CardComponent {
        let cardComponent = try CardComponent(
            paymentMethod: JSONDecoder().decode(CardPaymentMethod.self, from: Data(testCardPaymentMethodJSON.utf8)),
            context: createCardComponentConfigurationDTO().createAdyenContext(),
            configuration: CardComponent.Configuration(showsSubmitButton: false),
            publicKeyProvider: publicKeyProvider,
            binProvider: BinInfoProviderStub()
        )
        let items = cardComponent.cardViewController.items
        items.numberContainerItem.numberItem.value = "4111111111111111"
        items.expiryDateItem.value = "12/40"
        items.securityCodeItem.value = "737"
        return cardComponent
    }

    private func present(_ viewController: UIViewController) throws {
        let rootViewController = try XCTUnwrap(makeBaseCardComponent().getViewController())
        let presented = expectation(description: "View controller is presented")
        rootViewController.present(viewController, animated: false) { presented.fulfill() }
        wait(for: [presented], timeout: 5.0)
        addTeardownBlock { @MainActor in
            guard viewController.presentingViewController != nil else { return }
            await withCheckedContinuation { continuation in
                rootViewController.dismiss(animated: false) { continuation.resume() }
            }
        }
    }

    private func startPayment(of component: BaseCardComponent) throws {
        try showCardComponent(of: component)
        let cardComponent = try XCTUnwrap(component.cardComponent)
        component.didSubmit(lastFour: "1111", finalBIN: "411111", component: cardComponent)
    }

    private func finalizeFailedPayment(of component: CardSessionComponent) {
        let completed = expectation(description: "Failed payment is finalized")
        component.finalizeAndDismissSessionComponent(success: false) { completed.fulfill() }
        wait(for: [completed], timeout: 5.0)
    }

    private func makeCardSessionComponent() -> CardSessionComponent {
        CardSessionComponent(
            frame: .zero,
            viewIdentifier: 1,
            arguments: makeBaseCardComponentArguments(
                componentId: CardComponentManager.Constants.cardSessionComponentId
            ),
            binaryMessenger: FlutterBinaryMessengerStub(),
            componentFlutterApi: makeComponentFlutterInterface(),
            componentPlatformApi: makeComponentPlatformApi(),
            sessionHolder: SessionHolder()
        )
    }

    private func sendPaymentEvent(_ type: PaymentEventType, to api: ComponentPlatformApi) {
        api.onPaymentsResult(
            componentId: CardComponentManager.Constants.cardAdvancedComponentId,
            paymentsResult: PaymentEventDTO(paymentEventType: type)
        )
    }

    private func makeSubmittedCardAdvancedComponent(
        viewId: Int64,
        api: ComponentPlatformApi
    ) throws -> SpyCardAdvancedComponent {
        let component = makeSpyCardAdvancedComponent(viewId: viewId, api: api)
        try submitFilledCard(on: component)
        return component
    }

    private func submitFilledCard(on component: SpyCardAdvancedComponent) throws {
        let cardComponent = try makeFilledCardComponent(publicKeyProvider: StubPublicKeyProvider())
        cardComponent.delegate = try XCTUnwrap(component.cardComponent?.delegate)
        cardComponent.cardComponentDelegate = component
        component.showCardComponent(cardComponent: cardComponent)
        let paymentStarted = expectation(description: "Payment is started")
        component.onPaymentStarted = { paymentStarted.fulfill() }
        component.submit()
        wait(for: [paymentStarted], timeout: 5.0)
    }

    private func makeSpyCardAdvancedComponent(viewId: Int64, api: ComponentPlatformApi) -> SpyCardAdvancedComponent {
        SpyCardAdvancedComponent(
            frame: .zero,
            viewIdentifier: viewId,
            arguments: makeBaseCardComponentArguments(),
            binaryMessenger: FlutterBinaryMessengerStub(),
            componentFlutterApi: makeComponentFlutterInterface(),
            componentPlatformApi: api
        )
    }

    private func makeSpyCardComponent(viewId: Int64) -> SpyCardComponent {
        SpyCardComponent(
            frame: .zero,
            viewIdentifier: viewId,
            arguments: makeBaseCardComponentArguments(),
            binaryMessenger: FlutterBinaryMessengerStub(),
            componentFlutterApi: makeComponentFlutterInterface(),
            componentPlatformApi: makeComponentPlatformApi()
        )
    }
}

/// Binary messenger that records `onComponentCommunication` messages, used to assert event delivery.
private final class ComponentCommunicationRecordingMessenger: NSObject, FlutterBinaryMessenger {
    private(set) var recordedCommunications: [ComponentCommunicationModel] = []

    var lastReportedHeight: Int64? {
        recordedCommunications.last { $0.type == .resize }?.data as? Int64
    }

    func send(onChannel _: String, message _: Data?) {}

    func send(onChannel channel: String, message: Data?, binaryReply _: FlutterBinaryReply?) {
        if channel.contains("ComponentFlutterInterface.onComponentCommunication"),
           let message,
           let args = PlatformApiPigeonCodec.shared.decode(message) as? [Any?],
           let model = args.first as? ComponentCommunicationModel {
            recordedCommunications.append(model)
        }
    }

    func setMessageHandlerOnChannel(
        _ _: String,
        binaryMessageHandler _: FlutterBinaryMessageHandler?
    ) -> FlutterBinaryMessengerConnection {
        0
    }

    func cleanUpConnection(_: FlutterBinaryMessengerConnection) {}
}

/// Counts public key requests and never answers them, so a submitted payment stays in flight.
private final class PendingPublicKeyProvider: AnyPublicKeyProvider {
    private(set) var fetchCount = 0

    func fetch(completion _: @escaping CompletionHandler) {
        fetchCount += 1
    }
}

/// Answers public key requests with an error, so a submitted payment fails before it starts.
private final class FailingPublicKeyProvider: AnyPublicKeyProvider {
    func fetch(completion: @escaping CompletionHandler) {
        completion(.failure(PlatformError(errorDescription: "Public key fetch failed")))
    }
}

/// Counts public key requests and answers them with a throwaway key, so card encryption succeeds.
private final class StubPublicKeyProvider: AnyPublicKeyProvider {
    private static let publicKey = "10001|" +
        "CCA64630285F682D985214057ACC4195AB7D88A6C8DA263B32A5C2A90634A60A" +
        "174ECCB4BA0249FA147F234F7D34FC0233216B7B1B40A6B14A8CB1B4514AB0FC" +
        "EFC5319E8DEE9FAC0659A47BB4BC26995C7EAA6A4A9B6659E99376011B87B431" +
        "FB2CF7BEB814AD8037BCD8C9EF4A73E7E49C6CBF84A6D4BFC0853518A662D19C" +
        "D7500D004B3981C153201A8AF78CC0F6CAE7DA72E90724B77038F5212230AA6E" +
        "2EDCB9ADD98A3F3AC6C6C671D7BDF184D32F65BE5C4CD571F401F820DF196A8E" +
        "359EB7043AA441B2B034D91511485DC4587834F2F8FF5AE3D2C3C62EC9BD85E9" +
        "9CE6C436BBE15090FE7FA32681E50972B831587F86D65592B869553F7D2B3C97"

    private(set) var fetchCount = 0

    func fetch(completion: @escaping CompletionHandler) {
        fetchCount += 1
        completion(.success(Self.publicKey))
    }
}

private final class BinInfoProviderStub: AnyBinInfoProvider {
    func provide(for _: String, supportedTypes _: [CardType], completion _: @escaping (BinLookupResponse) -> Void) {}
}

private struct WeakSpyCardComponent {
    weak var component: SpyCardComponent?
}

private final class FixedHeightComponent: BasePlatformViewComponent {
    override func componentViewPreferredContentHeight() -> CGFloat? {
        100.2
    }
}

private final class SpyCardComponent: BaseCardComponent {
    private(set) var submitCount = 0
    private(set) var heightNotificationCount = 0
    private(set) var disposeCount = 0

    override func submit() {
        submitCount += 1
    }

    override func notifyHeightChanged(force _: Bool = false) {
        heightNotificationCount += 1
    }

    override func onDispose() {
        disposeCount += 1
    }
}

private final class SpyCardAdvancedComponent: CardAdvancedComponent {
    private(set) var stopLoadingOnErrorCount = 0
    var onPaymentStarted: (() -> Void)?

    override func notifyPaymentStarted() {
        super.notifyPaymentStarted()
        onPaymentStarted?()
    }

    override func stopLoadingOnError() {
        stopLoadingOnErrorCount += 1
        super.stopLoadingOnError()
    }
}
