import Foundation

class CardComponentManager: BasePlatformViewManager<BaseCardComponent> {
    enum Constants {
        static let cardAdvancedComponentId = "CARD_ADVANCED_COMPONENT"
        static let cardSessionComponentId = "CARD_SESSION_COMPONENT"
    }

    /// The card that submitted the latest payment. It receives the result, even if another card was registered since.
    private weak var submittedComponent: BaseCardComponent?

    func onPaymentSubmitted(by component: BaseCardComponent) {
        submittedComponent = component
    }

    override func unregister(viewId: Int64) {
        super.unregister(viewId: viewId)
        if submittedComponent?.viewId == viewId {
            submittedComponent = nil
        }
    }

    func handlePaymentEvent(paymentEventDTO: PaymentEventDTO) {
        if let component = (submittedComponent ?? currentBaseComponent) as? AdvancedComponentProtocol {
            component.handlePaymentEvent(paymentEventDTO: paymentEventDTO)
        }
    }
}
