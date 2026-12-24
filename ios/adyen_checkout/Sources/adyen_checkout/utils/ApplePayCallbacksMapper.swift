import Adyen
import AdyenComponents
import Foundation
import PassKit

extension ApplePayCallbacksDTO {
    func makeCallbacks(
        callbacksApi: CheckoutCallbacksFlutterApi,
        checkoutId: String,
        currencyCode: String
    ) -> ApplePayCallbacks {
        var callbacks = ApplePayCallbacks()
        if hasOnSelectShippingMethod {
            callbacks = attachShippingMethodCallback(
                to: callbacks,
                callbacksApi: callbacksApi,
                checkoutId: checkoutId,
                currencyCode: currencyCode
            )
        }
        if hasOnSelectShippingContact {
            callbacks = attachShippingContactCallback(
                to: callbacks,
                callbacksApi: callbacksApi,
                checkoutId: checkoutId,
                currencyCode: currencyCode
            )
        }
        if hasOnChangeCouponCode {
            callbacks = attachCouponCodeCallback(
                to: callbacks,
                callbacksApi: callbacksApi,
                checkoutId: checkoutId,
                currencyCode: currencyCode
            )
        }
        if hasOnSelectPaymentMethod {
            callbacks = attachPaymentMethodCallback(
                to: callbacks,
                callbacksApi: callbacksApi,
                checkoutId: checkoutId,
                currencyCode: currencyCode
            )
        }
        if hasOnAuthorize {
            callbacks = attachAuthorizationCallback(
                to: callbacks,
                callbacksApi: callbacksApi,
                checkoutId: checkoutId,
                currencyCode: currencyCode
            )
        }
        return callbacks
    }

    private func attachShippingMethodCallback(
        to callbacks: ApplePayCallbacks,
        callbacksApi: CheckoutCallbacksFlutterApi,
        checkoutId: String,
        currencyCode: String
    ) -> ApplePayCallbacks {
        callbacks.onSelectShippingMethod { method, currentItems in
            await withCheckedContinuation { continuation in
                callbacksApi.onApplePaySelectShippingMethod(
                    checkoutId: checkoutId,
                    shippingMethod: method.toCallbackDTO(currencyCode: currencyCode),
                    currentSummaryItems: currentItems.map { $0.toCallbackDTO(currencyCode: currencyCode) }
                ) { result in
                    switch result {
                    case let .success(update):
                        continuation.resume(returning: update.toCallbackShippingMethodUpdate())
                    case .failure:
                        continuation.resume(returning: PKPaymentRequestShippingMethodUpdate(paymentSummaryItems: currentItems))
                    }
                }
            }
        }
    }

    private func attachShippingContactCallback(
        to callbacks: ApplePayCallbacks,
        callbacksApi: CheckoutCallbacksFlutterApi,
        checkoutId: String,
        currencyCode: String
    ) -> ApplePayCallbacks {
        callbacks.onSelectShippingContact { contact, currentItems in
            await withCheckedContinuation { continuation in
                callbacksApi.onApplePaySelectShippingContact(
                    checkoutId: checkoutId,
                    contact: contact.toCallbackDTO(),
                    currentSummaryItems: currentItems.map { $0.toCallbackDTO(currencyCode: currencyCode) }
                ) { result in
                    switch result {
                    case let .success(update):
                        continuation.resume(returning: update.toCallbackShippingContactUpdate())
                    case .failure:
                        continuation.resume(returning: PKPaymentRequestShippingContactUpdate(
                            errors: [NSError(domain: "AdyenCheckout", code: 1)],
                            paymentSummaryItems: currentItems,
                            shippingMethods: []
                        ))
                    }
                }
            }
        }
    }

    @available(iOS 15.0, *)
    private func attachCouponCodeCallback(
        to callbacks: ApplePayCallbacks,
        callbacksApi: CheckoutCallbacksFlutterApi,
        checkoutId: String,
        currencyCode: String
    ) -> ApplePayCallbacks {
        callbacks.onChangeCouponCode { code, currentItems in
            await withCheckedContinuation { continuation in
                callbacksApi.onApplePayChangeCouponCode(
                    checkoutId: checkoutId,
                    couponCode: code,
                    currentSummaryItems: currentItems.map { $0.toCallbackDTO(currencyCode: currencyCode) }
                ) { result in
                    switch result {
                    case let .success(update):
                        continuation.resume(returning: update.toCallbackCouponCodeUpdate())
                    case .failure:
                        continuation.resume(returning: PKPaymentRequestCouponCodeUpdate(
                            errors: [NSError(domain: "AdyenCheckout", code: 1)],
                            paymentSummaryItems: currentItems,
                            shippingMethods: []
                        ))
                    }
                }
            }
        }
    }

    private func attachPaymentMethodCallback(
        to callbacks: ApplePayCallbacks,
        callbacksApi: CheckoutCallbacksFlutterApi,
        checkoutId: String,
        currencyCode: String
    ) -> ApplePayCallbacks {
        callbacks.onSelectPaymentMethod { paymentMethod, currentItems in
            await withCheckedContinuation { continuation in
                callbacksApi.onApplePaySelectPaymentMethod(
                    checkoutId: checkoutId,
                    paymentMethod: paymentMethod.toCallbackDTO(),
                    currentSummaryItems: currentItems.map { $0.toCallbackDTO(currencyCode: currencyCode) }
                ) { result in
                    switch result {
                    case let .success(update):
                        continuation.resume(returning: update.toCallbackPaymentMethodUpdate())
                    case .failure:
                        continuation.resume(returning: PKPaymentRequestPaymentMethodUpdate(paymentSummaryItems: currentItems))
                    }
                }
            }
        }
    }

    private func attachAuthorizationCallback(
        to callbacks: ApplePayCallbacks,
        callbacksApi: CheckoutCallbacksFlutterApi,
        checkoutId: String,
        currencyCode: String
    ) -> ApplePayCallbacks {
        callbacks.onAuthorize { payment in
            await withCheckedContinuation { continuation in
                callbacksApi.onApplePayAuthorize(
                    checkoutId: checkoutId,
                    payment: payment.toCallbackDTO(currencyCode: currencyCode)
                ) { result in
                    switch result {
                    case let .success(value):
                        continuation.resume(returning: value.toCallbackAuthorizationResult())
                    case .failure:
                        continuation.resume(returning: PKPaymentAuthorizationResult(status: .failure, errors: nil))
                    }
                }
            }
        }
    }
}

extension PKPaymentMethod {
    func toCallbackDTO() -> ApplePayPaymentMethodDTO {
        ApplePayPaymentMethodDTO(
            type: type.toCallbackType(),
            displayName: displayName,
            network: network?.rawValue
        )
    }
}

extension PKPaymentMethodType {
    func toCallbackType() -> ApplePayPaymentMethodTypeDTO {
        switch self {
        case .debit: .debit
        case .credit: .credit
        case .prepaid: .prepaid
        case .store: .store
        case .eMoney: .eMoney
        default: .unknown
        }
    }
}

private extension PKShippingMethod {
    func toCallbackDTO(currencyCode: String) -> ApplePayShippingMethodDTO {
        ApplePayShippingMethodDTO(
            label: label,
            detail: detail ?? "",
            amount: amount.toCallbackDTO(currencyCode: currencyCode),
            identifier: identifier ?? "",
            startDate: nil,
            endDate: nil
        )
    }
}

private extension NSDecimalNumber {
    func toCallbackDTO(currencyCode: String) -> AmountDTO {
        AmountDTO(
            currency: currencyCode,
            value: Int64(AmountFormatter.minorUnitAmount(from: decimalValue, currencyCode: currencyCode))
        )
    }
}

private extension PKPaymentSummaryItem {
    func toCallbackDTO(currencyCode: String) -> ApplePaySummaryItemDTO {
        ApplePaySummaryItemDTO(
            label: label,
            amount: amount.toCallbackDTO(currencyCode: currencyCode),
            type: type == .pending ? .pending : .definite
        )
    }
}

extension PKContact {
    func toCallbackDTO() -> ApplePayContactDTO {
        ApplePayContactDTO(
            phoneNumber: phoneNumber?.stringValue,
            emailAddress: emailAddress as String?,
            givenName: name?.givenName,
            familyName: name?.familyName,
            phoneticGivenName: name?.phoneticRepresentation?.givenName,
            phoneticFamilyName: name?.phoneticRepresentation?.familyName,
            addressLines: postalAddress?.street.components(separatedBy: "\n"),
            subLocality: postalAddress?.subLocality,
            city: postalAddress?.city,
            postalCode: postalAddress?.postalCode,
            subAdministrativeArea: postalAddress?.subAdministrativeArea,
            administrativeArea: postalAddress?.state,
            country: postalAddress?.country,
            countryCode: postalAddress?.isoCountryCode
        )
    }
}

private extension PKPayment {
    func toCallbackDTO(currencyCode: String) -> ApplePayAuthorizedPaymentDTO {
        ApplePayAuthorizedPaymentDTO(
            token: token.paymentData.base64EncodedString(),
            network: token.paymentMethod.network?.rawValue ?? "",
            billingContact: billingContact?.toCallbackDTO(),
            shippingContact: shippingContact?.toCallbackDTO(),
            shippingMethod: shippingMethod?.toCallbackDTO(currencyCode: currencyCode)
        )
    }
}

private extension ApplePaySummaryItemDTO {
    func toCallbackSummaryItem() throws -> PKPaymentSummaryItem {
        PKPaymentSummaryItem(
            label: label,
            amount: AmountFormatter.decimalAmount(Int(amount.value), currencyCode: amount.currency),
            type: type == .pending ? .pending : .final
        )
    }
}

private extension ApplePayShippingMethodDTO {
    func toCallbackShippingMethod() throws -> PKShippingMethod {
        let method = PKShippingMethod()
        method.label = label
        method.detail = detail
        method.identifier = identifier
        method.amount = AmountFormatter.decimalAmount(Int(amount.value), currencyCode: amount.currency)
        return method
    }
}

private extension ApplePayShippingMethodUpdateDTO {
    func toCallbackShippingMethodUpdate() -> PKPaymentRequestShippingMethodUpdate {
        PKPaymentRequestShippingMethodUpdate(
            paymentSummaryItems: summaryItems.compactMap { try? $0.toCallbackSummaryItem() }
        )
    }
}

private extension ApplePayShippingContactUpdateDTO {
    func toCallbackShippingContactUpdate() -> PKPaymentRequestShippingContactUpdate {
        PKPaymentRequestShippingContactUpdate(
            errors: errors?.compactMap { $0.toCallbackError() },
            paymentSummaryItems: summaryItems.compactMap { try? $0.toCallbackSummaryItem() },
            shippingMethods: shippingMethods?.compactMap { try? $0.toCallbackShippingMethod() } ?? []
        )
    }
}

@available(iOS 15.0, *)
private extension ApplePayCouponCodeUpdateDTO {
    func toCallbackCouponCodeUpdate() -> PKPaymentRequestCouponCodeUpdate {
        PKPaymentRequestCouponCodeUpdate(
            errors: errors?.compactMap { $0.toCallbackError() },
            paymentSummaryItems: summaryItems.compactMap { try? $0.toCallbackSummaryItem() },
            shippingMethods: shippingMethods?.compactMap { try? $0.toCallbackShippingMethod() } ?? []
        )
    }
}

private extension ApplePayPaymentMethodUpdateDTO {
    func toCallbackPaymentMethodUpdate() -> PKPaymentRequestPaymentMethodUpdate {
        PKPaymentRequestPaymentMethodUpdate(
            errors: errors?.compactMap { $0.toCallbackError() },
            paymentSummaryItems: summaryItems.compactMap { try? $0.toCallbackSummaryItem() }
        )
    }
}

private extension ApplePayAuthorizationResultDTO {
    func toCallbackAuthorizationResult() -> PKPaymentAuthorizationResult {
        PKPaymentAuthorizationResult(
            status: isSuccess ? .success : .failure,
            errors: errors?.compactMap { $0.toCallbackError() }
        )
    }
}

private extension ApplePayPaymentErrorDTO {
    func toCallbackError() -> Error {
        NSError(
            domain: "AdyenCheckout.ApplePay",
            code: 1,
            userInfo: [NSLocalizedDescriptionKey: localizedDescription]
        )
    }
}
