@testable import adyen_checkout
import Flutter
import XCTest

@MainActor
final class CardComponentManagerTests: XCTestCase {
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

    func test_onDispose_withReplacedComponent_shouldDisposeOnlyMatchingComponent() {
        let manager = CardComponentManager()
        let replacedComponent = makeSpyCardComponent(viewId: 1)
        let currentComponent = makeSpyCardComponent(viewId: 2)
        manager.register(baseComponent: replacedComponent)
        manager.register(baseComponent: currentComponent)

        manager.onDispose(viewId: 1)

        XCTAssertEqual(replacedComponent.disposeCount, 1)
        XCTAssertEqual(currentComponent.disposeCount, 0)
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

    func test_componentPlatformApi_onDispose_withoutViewId_shouldKeepCardComponent() {
        let api = makeComponentPlatformApi()
        let component = makeSpyCardComponent(viewId: 7)
        api.register(cardBaseComponent: component)

        api.onDispose(componentId: CardComponentManager.Constants.cardAdvancedComponentId, viewId: nil)

        XCTAssertEqual(component.disposeCount, 0)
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

private final class SpyCardComponent: BaseCardComponent {
    private(set) var heightNotificationCount = 0
    private(set) var disposeCount = 0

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
