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
        let sut = CardSessionComponent(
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
        try showCardComponent(of: sut)
        let failed = expectation(description: "Failed payment is finalized")
        let succeeded = expectation(description: "Successful payment is finalized")

        sut.finalizeAndDismissSessionComponent(success: false) { failed.fulfill() }
        wait(for: [failed], timeout: 2.0)
        XCTAssertNotNil(sut.cardComponent)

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

private final class BinInfoProviderStub: AnyBinInfoProvider {
    func provide(for _: String, supportedTypes _: [CardType], completion _: @escaping (BinLookupResponse) -> Void) {}
}

private struct WeakSpyCardComponent {
    weak var component: SpyCardComponent?
}

private final class SpyCardComponent: BaseCardComponent {
    private(set) var submitCount = 0
    private(set) var heightNotificationCount = 0
    private(set) var disposeCount = 0

    override func submit() {
        submitCount += 1
    }

    override func notifyHeightChanged() {
        heightNotificationCount += 1
    }

    override func onDispose() {
        disposeCount += 1
    }
}

private final class SpyCardAdvancedComponent: CardAdvancedComponent {
    private(set) var stopLoadingOnErrorCount = 0

    override func stopLoadingOnError() {
        stopLoadingOnErrorCount += 1
        super.stopLoadingOnError()
    }
}
