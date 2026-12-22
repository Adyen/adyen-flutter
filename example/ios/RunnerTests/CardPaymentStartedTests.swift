@_spi(AdyenInternal) import Adyen
@testable import adyen_checkout
import Flutter
import XCTest
#if canImport(AdyenCard)
    import AdyenCard
#endif
#if canImport(AdyenComponents)
    import AdyenComponents
#endif

@MainActor
final class CardPaymentStartedTests: XCTestCase {
    func test_advancedFlowDelegate_didSubmit_shouldNotifySubmitStartedBeforeOnSubmit() throws {
        let messenger = RecordingMessenger()
        var eventCountAtSubmitStarted: Int?
        let delegate = AdvancedFlowDelegate(
            componentFlutterApi: ComponentFlutterInterface(binaryMessenger: messenger),
            componentId: CardComponentManager.Constants.cardAdvancedComponentId,
            onSubmitStarted: { eventCountAtSubmitStarted = messenger.events.count }
        )
        let paymentData = PaymentComponentData(
            paymentMethodDetails: InstantPaymentDetails(type: .other("scheme")),
            amount: nil,
            order: nil
        )

        try delegate.didSubmit(paymentData, from: makeCardComponent())

        XCTAssertEqual(eventCountAtSubmitStarted, 0)
        XCTAssertEqual(messenger.events.map(\.type), [.onSubmit])
    }

    func test_sessionFlowHandler_handlePaymentStart_forCardComponent_shouldSendPaymentStarted() throws {
        let messenger = RecordingMessenger()
        let handler = ComponentSessionFlowHandler(
            componentFlutterApi: ComponentFlutterInterface(binaryMessenger: messenger)
        )

        try handler.handlePaymentStart(in: makeCardComponent())

        XCTAssertEqual(messenger.events.map(\.type), [.paymentStarted])
        XCTAssertEqual(messenger.events.first?.componentId, CardComponentManager.Constants.cardSessionComponentId)
    }

    func test_sessionFlowHandler_handlePaymentStart_forBlikComponent_shouldNotSendPaymentStarted() throws {
        let messenger = RecordingMessenger()
        let handler = ComponentSessionFlowHandler(
            componentFlutterApi: ComponentFlutterInterface(binaryMessenger: messenger)
        )
        let paymentMethod = try JSONDecoder().decode(
            BLIKPaymentMethod.self,
            from: Data(#"{"type":"blik","name":"BLIK"}"#.utf8)
        )
        let blikComponent = try BLIKComponent(
            paymentMethod: paymentMethod,
            context: createBlikComponentConfigurationDTO().createAdyenContext()
        )

        handler.handlePaymentStart(in: blikComponent)

        XCTAssertTrue(messenger.events.isEmpty)
    }

    private func makeCardComponent() throws -> CardComponent {
        let paymentMethod = try JSONDecoder().decode(
            CardPaymentMethod.self,
            from: Data(#"{"type":"scheme","name":"Card","brands":["visa","mc"]}"#.utf8)
        )
        return try CardComponent(
            paymentMethod: paymentMethod,
            context: createBlikComponentConfigurationDTO().createAdyenContext()
        )
    }
}

private final class RecordingMessenger: NSObject, FlutterBinaryMessenger {
    private(set) var events: [ComponentCommunicationModel] = []

    func send(onChannel _: String, message _: Data?) {}

    func send(onChannel _: String, message: Data?, binaryReply _: FlutterBinaryReply?) {
        if let message,
           let args = PlatformApiPigeonCodec.shared.decode(message) as? [Any?],
           let model = args.first as? ComponentCommunicationModel {
            events.append(model)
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
