import Adyen
import AdyenCheckout
import Foundation

extension Checkout {
    func setupResult(checkoutId: String) -> CheckoutSetupResultDTO {
        CheckoutSetupResultDTO(
            checkoutId: checkoutId,
            regularPaymentMethods: paymentMethods.regular.map { method in
                RegularPaymentMethodDTO(
                    id: method.id,
                    type: method.type.rawValue,
                    name: method.name,
                    card: (method as? CardPaymentMethod).map { card in
                        CardPaymentMethodDetailsDTO(
                            brands: card.brands.map(\.rawValue),
                            fundingSource: card.fundingSource?.rawValue
                        )
                    }
                )
            },
            storedPaymentMethods: paymentMethods.stored.map { method in
                StoredPaymentMethodDTO(
                    id: method.id,
                    type: method.type.rawValue,
                    name: method.name,
                    card: (method as? StoredCardPaymentMethod).map { card in
                        StoredCardPaymentMethodDetailsDTO(
                            brand: card.brand.rawValue,
                            lastFour: card.lastFour,
                            expiryMonth: card.expiryMonth,
                            expiryYear: card.expiryYear
                        )
                    }
                )
            }
        )
    }

    /// Looks up a regular or stored payment method of this checkout by its `id`.
    func paymentMethod(withId id: String) -> (any PaymentMethod)? {
        if let regular = paymentMethods.regular.first(where: { $0.id == id }) {
            return regular
        }
        return paymentMethods.stored.first { $0.id == id }
    }
}

extension SessionResponseDTO {
    func toSessionResponse() -> SessionResponse {
        SessionResponse(id: id, sessionData: sessionData)
    }
}
