@_spi(AdyenInternal) import Adyen
import Flutter
#if canImport(AdyenCard)
    import AdyenCard
#endif
#if canImport(AdyenNetworking)
    import AdyenNetworking
#endif

class BaseCardComponent: BasePlatformViewComponent {
    private enum HiddenSubmitButtonLayout {
        static let horizontalPadding: CGFloat = 8
        static let bottomPadding: CGFloat = 16
    }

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
    /// `true` from the moment that the card data is submitted until the payment ends. Not set for stored cards.
    private(set) var isPaymentStarted = false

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
            shopperLocale: cardComponentConfiguration.shopperLocale,
            showsSubmitButton: isStoredPaymentMethod ? true : cardComponentConfiguration.showSubmitButton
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
        if usesHiddenSubmitButtonLayout {
            pinCardViewWithoutSubmitButton(cardView: cardView)
        } else {
            componentWrapperView.addArrangedSubview(cardView)
        }
        disableNativeScrollingAndBouncing(componentView: cardView)
        notifyHeightChanged()
    }

    /// Without a submit button, the native form has no scroll view and no padding of its own.
    /// The bottom constraint has a low priority, so the form is not compressed while the Flutter view is still too small.
    private func pinCardViewWithoutSubmitButton(cardView: UIView) {
        componentWrapperView.backgroundColor = cardView.backgroundColor
        componentWrapperView.clipsToBounds = true
        cardView.translatesAutoresizingMaskIntoConstraints = false
        componentWrapperView.addSubview(cardView)
        let bottomConstraint = cardView.bottomAnchor.constraint(
            equalTo: componentWrapperView.bottomAnchor,
            constant: -HiddenSubmitButtonLayout.bottomPadding
        )
        bottomConstraint.priority = .defaultLow
        NSLayoutConstraint.activate([
            cardView.topAnchor.constraint(equalTo: componentWrapperView.topAnchor),
            cardView.leadingAnchor.constraint(
                equalTo: componentWrapperView.leadingAnchor,
                constant: HiddenSubmitButtonLayout.horizontalPadding
            ),
            cardView.trailingAnchor.constraint(
                equalTo: componentWrapperView.trailingAnchor,
                constant: -HiddenSubmitButtonLayout.horizontalPadding
            ),
            bottomConstraint
        ])
    }

    private var usesHiddenSubmitButtonLayout: Bool {
        cardComponentConfiguration?.showSubmitButton == false && !isStoredPaymentMethod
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
            self?.isPaymentStarted = false
            if let viewController = self?.getViewController() {
                viewController.dismiss(animated: true, completion: {
                    completion()
                })
            } else {
                completion()
            }
        }
    }

    override func onDispose() {
        componentWrapperView.subviews.forEach { $0.removeFromSuperview() }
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
        guard let viewController = cardComponent?.viewController else { return nil }
        return usesHiddenSubmitButtonLayout
            ? heightWithoutSubmitButton(of: viewController.view)
            : viewController.preferredContentSize.height
    }

    /// The native form reports no preferred height without a submit button, so it is measured for the current width.
    /// Flutter lays out the view only after it receives a height, so the first height is measured for the screen width.
    private func heightWithoutSubmitButton(of cardView: UIView) -> CGFloat {
        let currentWidth = componentWrapperView.bounds.width
        let availableWidth = currentWidth > 0 ? currentWidth : UIScreen.main.bounds.width
        let fittingSize = cardView.systemLayoutSizeFitting(
            CGSize(
                width: availableWidth - 2 * HiddenSubmitButtonLayout.horizontalPadding,
                height: UIView.layoutFittingCompressedSize.height
            ),
            withHorizontalFittingPriority: .required,
            verticalFittingPriority: .fittingSizeLevel
        )
        return fittingSize.height + HiddenSubmitButtonLayout.bottomPadding
    }

    override func additionalViewportSpace() -> CGFloat {
        isStoredPaymentMethod ? storedCardComponentAdditionalHeight : 0
    }
}

extension BaseCardComponent: CardComponentDelegate {
    func didSubmit(lastFour: String, finalBIN: String, component: CardComponent) {
        isSubmitting = true
        isPaymentStarted = true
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
