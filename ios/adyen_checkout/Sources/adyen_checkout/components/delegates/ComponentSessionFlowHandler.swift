import Adyen
#if canImport(AdyenCard)
    import AdyenCard
#endif
#if canImport(AdyenComponents)
    import AdyenComponents
#endif
#if canImport(AdyenSession)
    import AdyenSession
#endif

class ComponentSessionFlowHandler: AdyenSessionDelegate {
    private let componentFlutterApi: ComponentFlutterInterface
    private var componentRegistrations: [ComponentRegistration] = []
    private var currentFlowRegistration: ComponentRegistration?

    init(
        componentFlutterApi: ComponentFlutterInterface
    ) {
        self.componentFlutterApi = componentFlutterApi
    }

    /// Registers a component for session results.
    ///
    /// All cards share one `componentId`. Pass the `component` so that each result reaches the card that it belongs to.
    func register(
        componentId: String,
        component: PaymentComponent? = nil,
        finalizeCallback: @escaping (Bool, @escaping (() -> Void)) -> Void
    ) {
        componentRegistrations.removeAll { $0.componentId == componentId && $0.component == nil }
        componentRegistrations.append(
            ComponentRegistration(
                componentId: componentId,
                component: component,
                finalizeCallback: finalizeCallback
            )
        )
    }
    
    func setCurrentFlow(componentId: String) {
        currentFlowRegistration = latestRegistration(for: componentId)
    }

    func reset() {
        componentRegistrations.removeAll()
        currentFlowRegistration = nil
    }

    func handlerForPayments(in component: PaymentComponent, session: AdyenSession) -> AdyenSessionPaymentsHandler? {
        handlePaymentStart(in: component)
        return nil
    }

    func handlePaymentStart(in component: PaymentComponent) {
        guard let componentId = sessionComponentId(for: component) else {
            currentFlowRegistration = nil
            return
        }
        currentFlowRegistration = registration(for: component)
        notifyPaymentStartedIfNeeded(componentId: componentId)
    }
    
    func didComplete(with result: AdyenSessionResult, component: Component, session: AdyenSession) {
        guard let registration = registration(for: component) ?? currentFlowRegistration else { return }
        let resultCode = result.resultCode
        let success = resultCode == .authorised || resultCode == .received || resultCode == .pending
        registration.finalizeCallback(success) { [weak self] in
            let paymentResult = PaymentResultModelDTO(
                sessionId: session.sessionContext.identifier,
                sessionData: session.sessionContext.data,
                sessionResult: result.encodedResult,
                resultCode: result.resultCode.rawValue
            )
            let componentCommunicationModel = ComponentCommunicationModel(
                type: ComponentCommunicationType.result,
                componentId: registration.componentId,
                paymentResult: PaymentResultDTO(
                    type: PaymentResultEnum.finished,
                    result: paymentResult
                )
            )
            self?.componentFlutterApi.onComponentCommunication(
                componentCommunicationModel: componentCommunicationModel,
                completion: { _ in }
            )
        }
    }
    
    func didFail(with error: Error, from component: Component, session: AdyenSession) {
        handleFailure(with: error, from: component)
    }

    func handleFailure(with error: Error, from component: Component) {
        guard let registration = registration(for: component) ?? currentFlowRegistration else { return }
        registration.finalizeCallback(false) { [weak self] in
            guard let self else { return }
            let componentCommunicationModel = ComponentCommunicationModel(
                type: ComponentCommunicationType.result,
                componentId: registration.componentId,
                paymentResult: PaymentResultDTO(
                    type: .from(error: error),
                    reason: error.localizedDescription
                )
            )
            self.componentFlutterApi.onComponentCommunication(
                componentCommunicationModel: componentCommunicationModel,
                completion: { _ in }
            )
        }
    }

    private func notifyPaymentStartedIfNeeded(componentId: String) {
        guard componentId == CardComponentManager.Constants.cardSessionComponentId else { return }
        let componentCommunicationModel = ComponentCommunicationModel(
            type: ComponentCommunicationType.paymentStarted,
            componentId: componentId
        )
        componentFlutterApi.onComponentCommunication(
            componentCommunicationModel: componentCommunicationModel,
            completion: { _ in }
        )
    }

    private func registration(for component: Component) -> ComponentRegistration? {
        guard let paymentComponent = component as? PaymentComponent,
              let componentId = sessionComponentId(for: paymentComponent) else {
            return nil
        }
        return componentRegistrations.last { $0.component === paymentComponent } ?? latestRegistration(for: componentId)
    }

    private func latestRegistration(for componentId: String) -> ComponentRegistration? {
        componentRegistrations.last { $0.componentId == componentId }
    }

    private func sessionComponentId(for component: PaymentComponent) -> String? {
        let paymentMethod = component.paymentMethod
        switch paymentMethod {
        case is AnyCardPaymentMethod:
            return CardComponentManager.Constants.cardSessionComponentId
        case is BLIKPaymentMethod, is StoredBLIKPaymentMethod:
            return BlikComponentManager.Constants.blikSessionComponentId
        case is ApplePayPaymentMethod:
            return ApplePayComponentManager.Constants.applePaySessionComponentId
        case is InstantPaymentMethod, is StoredInstantPaymentMethod:
            return InstantComponentManager.Constants.instantSessionComponentId
        default:
            return nil
        }
    }
}

struct ComponentRegistration {
    let componentId: String
    weak var component: PaymentComponent?
    let finalizeCallback: (Bool, @escaping (() -> Void)) -> Void
}
