@_spi(AdyenInternal) import Adyen
import Flutter
#if canImport(AdyenCard)
    import AdyenCard
#endif
#if canImport(AdyenNetworking)
    import AdyenNetworking
#endif

class BaseCardComponent: BasePlatformViewComponent {
    let cardComponentConfigurationKey = "cardComponentConfiguration"
    let isStoredPaymentMethodKey = "isStoredPaymentMethod"
    let cardComponentConfiguration: CardComponentConfigurationDTO?
    let isStoredPaymentMethod: Bool
    let storedCardComponentAdditionalHeight = 256.0
    let paymentMethod: String?
    var cardComponent: CardComponent?
    var contentOffset: CGPoint?
    /// `true` while a payment from Flutter or the SDK pay button is in flight, so repeated submissions are ignored.
    private(set) var isSubmitting = false

    init(
        frame _: CGRect,
        viewIdentifier: Int64,
        arguments: NSDictionary,
        binaryMessenger: FlutterBinaryMessenger,
        componentFlutterApi: ComponentFlutterInterface,
        componentPlatformApi: ComponentPlatformApi
    ) {
        cardComponentConfiguration = arguments.value(forKey: cardComponentConfigurationKey) as? CardComponentConfigurationDTO
        paymentMethod = arguments.value(forKey: Constants.paymentMethodKey) as? String
        isStoredPaymentMethod = arguments.value(forKey: isStoredPaymentMethodKey) as? Bool ?? false
        let componentId = arguments.value(forKey: Constants.componentIdKey) as? String ?? ""
        super.init(
            viewId: viewIdentifier,
            componentId: componentId,
            componentFlutterApi: componentFlutterApi,
            componentPlatformApi: componentPlatformApi
        )
    }
    
    func buildCardComponent(
        paymentMethodString: String?,
        isStoredPaymentMethod: Bool,
        cardComponentConfiguration: CardComponentConfigurationDTO?,
        componentDelegate: PaymentComponentDelegate?,
        cardDelegate: CardComponentDelegate?
    ) throws -> CardComponent {
        guard let paymentMethodString = paymentMethod else { throw PlatformError(errorDescription: "Payment method not found") }
        guard let cardComponentConfiguration else { throw PlatformError(errorDescription: "Card configuration not found") }
        let adyenContext = try cardComponentConfiguration.createAdyenContext()
        let cardConfiguration = cardComponentConfiguration.cardConfiguration.mapToCardComponentConfiguration(
            shopperLocale: cardComponentConfiguration.shopperLocale
        )
        let paymentMethod: AnyCardPaymentMethod = isStoredPaymentMethod
            ? try JSONDecoder().decode(StoredCardPaymentMethod.self, from: Data(paymentMethodString.utf8))
            : try JSONDecoder().decode(CardPaymentMethod.self, from: Data(paymentMethodString.utf8))
        let cardComponent = CardComponent(
            paymentMethod: paymentMethod,
            context: adyenContext,
            configuration: cardConfiguration
        )
        cardComponent.delegate = componentDelegate
        cardComponent.cardComponentDelegate = cardDelegate
        return cardComponent
    }

    func showCardComponent(cardComponent: CardComponent) {
        self.cardComponent = cardComponent
        if isStoredPaymentMethod {
            let storedCardViewController = cardComponent.viewController
            attachActivityIndicator()
            getViewController()?.presentViewController(storedCardViewController, animated: true)
        } else {
            guard let cardView = cardComponent.viewController.view else { return }
            attachCardView(cardView: cardView)
        }
    }

    func attachCardView(cardView: UIView) {
        componentWrapperView.addArrangedSubview(cardView)
        disableNativeScrollingAndBouncing(componentView: cardView)
        notifyHeightChanged()
    }

    func attachActivityIndicator() {
        let activityIndicatorView = UIActivityIndicatorView(style: .whiteLarge)
        activityIndicatorView.color = .gray
        activityIndicatorView.startAnimating()
        componentWrapperView.addArrangedSubview(activityIndicatorView)
    }

    func resetSubmittingState() {
        isSubmitting = false
    }

    func notifyPaymentStarted() {
        let componentCommunicationModel = ComponentCommunicationModel(
            type: ComponentCommunicationType.paymentStarted,
            componentId: componentId
        )
        componentFlutterApi.onComponentCommunication(
            componentCommunicationModel: componentCommunicationModel,
            completion: { _ in }
        )
    }

    func finalizeAndDismiss(
        success: Bool,
        completion: @escaping (() -> Void)
    ) {
        cardComponent?.finalizeIfNeeded(with: success) { [weak self] in
            self?.isSubmitting = false
            // Without a view controller on top of Flutter, `dismiss` would close a modally presented Flutter screen.
            if let viewController = self?.getViewController(), !viewController.containsFlutterViewController {
                viewController.dismiss(animated: true, completion: {
                    completion()
                })
            } else {
                completion()
            }
        }
    }

    override func onDispose() {
        componentWrapperView.arrangedSubviews.forEach { $0.removeFromSuperview() }
        cardComponent?.cancelIfNeeded()
        cardComponent = nil
        isSubmitting = false
        super.onDispose()
    }

    override func submit() {
        guard !isSubmitting, let cardComponent else { return }
        guard cardComponent.validate() else {
            componentWrapperView.setNeedsLayout()
            componentWrapperView.layoutIfNeeded()
            notifyHeightChanged()
            return
        }
        isSubmitting = true
        cardComponent.submit()
    }

    override func componentViewPreferredContentHeight() -> CGFloat? {
        cardComponent?.viewController.preferredContentSize.height
    }

    override func additionalViewportSpace() -> CGFloat {
        isStoredPaymentMethod ? storedCardComponentAdditionalHeight : 0
    }
}

private extension UIViewController {
    var containsFlutterViewController: Bool {
        self is FlutterViewController || children.contains(where: \.containsFlutterViewController)
    }
}

extension BaseCardComponent: CardComponentDelegate {
    func didSubmit(lastFour: String, finalBIN: String, component: CardComponent) {
        isSubmitting = true
    }
    
    func didChangeBIN(_ value: String, component: CardComponent) {
        let componentCommunicationModel = ComponentCommunicationModel(
            type: ComponentCommunicationType.binValue,
            componentId: componentId,
            data: value
        )
        componentFlutterApi.onComponentCommunication(
            componentCommunicationModel: componentCommunicationModel,
            completion: { _ in }
        )
    }
    
    func didChangeCardBrand(_ value: [CardBrand]?, component: CardComponent) {
        guard let binLookupData = value else {
            return
        }
        
        let binLookupDataDtoList: [BinLookupDataDTO] = binLookupData.map { cardBrand in
            BinLookupDataDTO(brand: cardBrand.type.rawValue)
        }
        
        let componentCommunicationModel = ComponentCommunicationModel(
            type: ComponentCommunicationType.binLookup,
            componentId: componentId,
            data: binLookupDataDtoList
        )
        componentFlutterApi.onComponentCommunication(
            componentCommunicationModel: componentCommunicationModel,
            completion: { _ in }
        )
    }
}
