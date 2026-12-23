@_spi(AdyenInternal) import Adyen
@testable import adyen_checkout
import Flutter
import UIKit
import XCTest
#if canImport(AdyenCard)
    import AdyenCard
#endif
#if canImport(AdyenComponents)
    import AdyenComponents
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

    func test_unregister_withCurrentComponent_shouldClearCurrentBaseComponent() {
        let manager = CardComponentManager()
        let component = makeSpyCardComponent(viewId: 3)
        manager.register(baseComponent: component)

        manager.unregister(viewId: 3)

        XCTAssertNil(manager.currentBaseComponent)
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

    // MARK: - Submit Button Hidden Layout

    func test_componentWrapperLayout_withSmallFrameAndSubmitButtonHidden_shouldNotCompressCardView() throws {
        let sut = makeRecordingBaseCardComponent(messenger: ComponentCommunicationRecordingMessenger(), showSubmitButton: false)
        try showCardComponent(of: sut)
        sut.componentWrapperView.frame = CGRect(x: 0, y: 0, width: 390, height: 100)

        sut.componentWrapperView.layoutIfNeeded()

        let scrollView = try XCTUnwrap(sut.componentWrapperView.arrangedSubviews.first as? UIScrollView)
        let cardView = try XCTUnwrap(scrollView.subviews.first)
        XCTAssertGreaterThan(cardView.frame.height, 100)
        let preferredHeight = try XCTUnwrap(sut.componentViewPreferredContentHeight())
        XCTAssertGreaterThan(preferredHeight, 100)
    }

    func test_notifyHeightChanged_withUnchangedHeight_shouldSendResizeOnlyOnce() throws {
        let messenger = ComponentCommunicationRecordingMessenger()
        let sut = makeRecordingBaseCardComponent(messenger: messenger, showSubmitButton: false)
        try showCardComponent(of: sut)
        XCTAssertEqual(messenger.componentCommunicationCount, 1)

        sut.notifyHeightChanged()
        sut.notifyHeightChanged()
        XCTAssertEqual(messenger.componentCommunicationCount, 1)

        sut.notifyHeightChanged(force: true)
        XCTAssertEqual(messenger.componentCommunicationCount, 2)
    }

    func test_contentSizeObservation_withValidationErrorsAfterSubmit_shouldSendResizeWithoutExplicitNotify() throws {
        let messenger = ComponentCommunicationRecordingMessenger()
        let sut = makeRecordingBaseCardComponent(messenger: messenger, showSubmitButton: false)
        try showCardComponent(of: sut)
        sut.componentWrapperView.frame = CGRect(x: 0, y: 0, width: 390, height: 100)
        let window = hostInWindow(sut.componentWrapperView)
        window.layoutIfNeeded()
        let countBeforeSubmit = messenger.componentCommunicationCount

        // Calls the card component directly so no explicit height notification is involved.
        sut.cardComponent?.submit()

        let didSendResize = spinMainRunLoop(timeout: 15.0) {
            window.layoutIfNeeded()
            return messenger.componentCommunicationCount > countBeforeSubmit
        }
        let reportedHeights = messenger.recordedCommunications.map { String(describing: $0.data) }
        let preferredHeight = String(describing: sut.componentViewPreferredContentHeight())
        XCTAssertTrue(didSendResize, "Reported heights: \(reportedHeights), preferred height: \(preferredHeight)")
    }

    // MARK: - Submit Guard

    func test_submit_withEmptyCardInput_shouldLeaveSubmittingStateUnlocked() throws {
        let sut = makeBaseCardComponent()
        try showCardComponent(of: sut)

        sut.submit()

        XCTAssertFalse(sut.isSubmitting)
    }

    func test_submit_withEmptyCardInputRepeated_shouldKeepSubmittingStateUnlocked() throws {
        let sut = makeBaseCardComponent()
        try showCardComponent(of: sut)

        sut.submit()
        sut.submit()

        XCTAssertFalse(sut.isSubmitting)
    }

    func test_resetSubmittingState_withIdleComponent_shouldKeepSubmittingStateUnlocked() throws {
        let sut = makeBaseCardComponent()
        try showCardComponent(of: sut)

        sut.resetSubmittingState()

        XCTAssertFalse(sut.isSubmitting)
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

    func test_advancedFlowDelegate_didFailWithoutOnError_shouldNotCrash() throws {
        let sut = makeBaseCardComponent()
        try showCardComponent(of: sut)
        let paymentComponent = try XCTUnwrap(sut.cardComponent)
        let delegate = AdvancedFlowDelegate(
            componentFlutterApi: makeComponentFlutterInterface(),
            componentId: "CARD_ADVANCED_COMPONENT"
        )

        delegate.didFail(with: PlatformError(errorDescription: "Network failure"), from: paymentComponent)

        XCTAssertNotNil(sut.cardComponent)
    }

    func test_finalizeAndDismiss_withFailure_shouldResetSubmittingStateAndKeepCardComponent() throws {
        let sut = makeBaseCardComponent()
        try showCardComponent(of: sut)
        let completed = expectation(description: "finalizeAndDismiss completes")

        sut.finalizeAndDismiss(success: false) {
            completed.fulfill()
        }

        wait(for: [completed], timeout: 2.0)
        XCTAssertFalse(sut.isSubmitting)
        XCTAssertNotNil(sut.cardComponent)
    }

    func test_cardAdvancedComponent_stopLoadingOnError_shouldKeepSubmittingStateUnlocked() {
        let sut = CardAdvancedComponent(
            frame: .zero,
            viewIdentifier: 1,
            arguments: makeBaseCardComponentArguments(showSubmitButton: false),
            binaryMessenger: FlutterBinaryMessengerStub(),
            componentFlutterApi: makeComponentFlutterInterface(),
            componentPlatformApi: makeComponentPlatformApi()
        )

        sut.stopLoadingOnError()

        XCTAssertFalse(sut.isSubmitting)
    }

    func test_handlePaymentEvent_withUndecodableAction_shouldStopLoadingBeforeSendingError() {
        let messenger = ComponentCommunicationRecordingMessenger()
        let sut = SpyCardAdvancedComponent(
            frame: .zero,
            viewIdentifier: 1,
            arguments: makeBaseCardComponentArguments(showSubmitButton: false),
            binaryMessenger: messenger,
            componentFlutterApi: ComponentFlutterInterface(binaryMessenger: messenger),
            componentPlatformApi: makeComponentPlatformApi()
        )
        messenger.reset()

        sut.handlePaymentEvent(
            paymentEventDTO: PaymentEventDTO(paymentEventType: .action, data: ["type": "unsupported"])
        )

        XCTAssertEqual(sut.stopLoadingOnErrorCount, 1)
        XCTAssertEqual(messenger.recordedCommunications.map(\.type), [.result])
        XCTAssertEqual(messenger.recordedCommunications.first?.paymentResult?.type, .error)
    }

    func test_advancedFlowDelegate_didSubmit_shouldSendPaymentStartedBeforeOnSubmit() throws {
        let messenger = ComponentCommunicationRecordingMessenger()
        let sut = makeRecordingBaseCardComponent(messenger: messenger, showSubmitButton: false)
        try showCardComponent(of: sut)
        let paymentComponent = try XCTUnwrap(sut.cardComponent)
        messenger.reset()
        let flutterApi = ComponentFlutterInterface(binaryMessenger: messenger)
        let delegate = AdvancedFlowDelegate(
            componentFlutterApi: flutterApi,
            componentId: CardComponentManager.Constants.cardAdvancedComponentId,
            onSubmitStarted: { sut.notifyPaymentStarted() }
        )
        let paymentData = PaymentComponentData(
            paymentMethodDetails: InstantPaymentDetails(type: .other("scheme")),
            amount: nil,
            order: nil
        )

        delegate.didSubmit(paymentData, from: paymentComponent)

        let eventTypes = messenger.recordedCommunications.map(\.type)
        XCTAssertEqual(eventTypes, [.paymentStarted, .onSubmit])
    }

    func test_sessionFlowHandler_handlePaymentStart_forCardComponent_shouldEmitPaymentStarted() throws {
        let messenger = ComponentCommunicationRecordingMessenger()
        let flutterApi = ComponentFlutterInterface(binaryMessenger: messenger)
        let handler = ComponentSessionFlowHandler(componentFlutterApi: flutterApi)
        let sut = makeBaseCardComponent()
        try showCardComponent(of: sut)
        let paymentComponent = try XCTUnwrap(sut.cardComponent)

        handler.handlePaymentStart(in: paymentComponent)

        XCTAssertEqual(messenger.recordedCommunications.count, 1)
        XCTAssertEqual(messenger.recordedCommunications.first?.type, .paymentStarted)
        XCTAssertEqual(
            messenger.recordedCommunications.first?.componentId,
            CardComponentManager.Constants.cardSessionComponentId
        )
    }

    func test_sessionFlowHandler_handlePaymentStart_forNonCardComponent_shouldNotEmitPaymentStarted() throws {
        let messenger = ComponentCommunicationRecordingMessenger()
        let flutterApi = ComponentFlutterInterface(binaryMessenger: messenger)
        let handler = ComponentSessionFlowHandler(componentFlutterApi: flutterApi)
        let blikMethod = try JSONDecoder().decode(
            BLIKPaymentMethod.self,
            from: Data(#"{"type":"blik","name":"BLIK"}"#.utf8)
        )
        let blikComponent = try BLIKComponent(
            paymentMethod: blikMethod,
            context: createCardComponentConfigurationDTO().createAdyenContext()
        )

        handler.handlePaymentStart(in: blikComponent)

        XCTAssertTrue(messenger.recordedCommunications.isEmpty)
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

    private func makeRecordingBaseCardComponent(
        messenger: ComponentCommunicationRecordingMessenger,
        showSubmitButton: Bool
    ) -> BaseCardComponent {
        BaseCardComponent(
            frame: .zero,
            viewIdentifier: 1,
            arguments: makeBaseCardComponentArguments(showSubmitButton: showSubmitButton),
            binaryMessenger: messenger,
            componentFlutterApi: ComponentFlutterInterface(binaryMessenger: messenger),
            componentPlatformApi: makeComponentPlatformApi()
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
    private(set) var componentCommunicationCount = 0
    private(set) var recordedCommunications: [ComponentCommunicationModel] = []

    func reset() {
        componentCommunicationCount = 0
        recordedCommunications.removeAll()
    }

    func send(onChannel _: String, message _: Data?) {}

    func send(onChannel channel: String, message: Data?, binaryReply _: FlutterBinaryReply?) {
        if channel.contains("ComponentFlutterInterface.onComponentCommunication") {
            componentCommunicationCount += 1
            if let message,
               let args = PlatformApiPigeonCodec.shared.decode(message) as? [Any?],
               let model = args.first as? ComponentCommunicationModel {
                recordedCommunications.append(model)
            }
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

    override func notifyHeightChanged(force _: Bool = false) {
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
