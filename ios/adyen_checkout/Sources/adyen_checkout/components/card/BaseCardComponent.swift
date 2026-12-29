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
    private var hiddenSubmitButtonScrollView: UIScrollView?
    private var contentSizeObservation: NSKeyValueObservation?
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
            embedCardViewInHiddenSubmitButtonScrollView(cardView: cardView)
        } else {
            componentWrapperView.addArrangedSubview(cardView)
        }
        disableNativeScrollingAndBouncing(componentView: cardView)
        notifyHeightChanged()
    }

    /// Without a submit button the form is not embedded in a scroll view, so UIKit reports no preferred height.
    /// The form is wrapped in a non-scrolling scroll view instead, whose `contentSize` describes the form's natural height.
    /// Unlike layout margins, this never compresses the form vertically while the height is being updated.
    /// The card view controller is intentionally not attached as a child, so its `viewDidAppear` does not focus a field.
    private func embedCardViewInHiddenSubmitButtonScrollView(cardView: UIView) {
        let scrollView = UIScrollView()
        scrollView.delegate = self
        scrollView.isScrollEnabled = false
        scrollView.bounces = false
        scrollView.alwaysBounceVertical = false
        scrollView.showsVerticalScrollIndicator = false
        scrollView.showsHorizontalScrollIndicator = false
        scrollView.contentInsetAdjustmentBehavior = .never
        scrollView.backgroundColor = cardView.backgroundColor

        cardView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(cardView)
        NSLayoutConstraint.activate([
            cardView.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor),
            cardView.leadingAnchor.constraint(
                equalTo: scrollView.contentLayoutGuide.leadingAnchor,
                constant: HiddenSubmitButtonLayout.horizontalPadding
            ),
            cardView.trailingAnchor.constraint(
                equalTo: scrollView.contentLayoutGuide.trailingAnchor,
                constant: -HiddenSubmitButtonLayout.horizontalPadding
            ),
            cardView.bottomAnchor.constraint(
                equalTo: scrollView.contentLayoutGuide.bottomAnchor,
                constant: -HiddenSubmitButtonLayout.bottomPadding
            ),
            cardView.widthAnchor.constraint(
                equalTo: scrollView.frameLayoutGuide.widthAnchor,
                constant: -2 * HiddenSubmitButtonLayout.horizontalPadding
            )
        ])

        componentWrapperView.addArrangedSubview(scrollView)
        hiddenSubmitButtonScrollView = scrollView
        contentSizeObservation = scrollView.observe(\.contentSize, options: [.new]) { [weak self] observedScrollView, _ in
            guard observedScrollView.contentSize.height > 0 else { return }
            self?.notifyHeightChanged()
        }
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
        contentSizeObservation?.invalidate()
        contentSizeObservation = nil
        hiddenSubmitButtonScrollView = nil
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
        guard let viewController = cardComponent?.viewController else { return nil }
        let preferredHeight = viewController.preferredContentSize.height
        if preferredHeight > 0 {
            return preferredHeight
        }
        guard usesHiddenSubmitButtonLayout else { return preferredHeight }
        if let contentHeight = hiddenSubmitButtonScrollView?.contentSize.height, contentHeight > 0 {
            return contentHeight
        }
        // Before the first layout pass the content size is not known yet, so measure the form directly.
        guard let formView = viewController.view else { return preferredHeight }
        return measuredFormHeight(of: formView)
    }

    private func measuredFormHeight(of formView: UIView) -> CGFloat? {
        let horizontalInset = 2 * HiddenSubmitButtonLayout.horizontalPadding
        let verticalInset = HiddenSubmitButtonLayout.bottomPadding
        let availableWidth = componentWrapperView.bounds.width > 0
            ? componentWrapperView.bounds.width
            : (formView.bounds.width > 0 ? formView.bounds.width : UIScreen.main.bounds.width)
        let targetWidth = max(availableWidth - horizontalInset, 1)
        let fittingSize = formView.systemLayoutSizeFitting(
            CGSize(width: targetWidth, height: UIView.layoutFittingCompressedSize.height),
            withHorizontalFittingPriority: .required,
            verticalFittingPriority: .fittingSizeLevel
        )
        guard fittingSize.height > 0 else { return nil }
        return fittingSize.height + verticalInset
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
