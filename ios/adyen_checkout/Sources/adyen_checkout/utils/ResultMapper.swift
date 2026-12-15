import Adyen
import AdyenCheckout
import Foundation

extension Checkout {
    func setupResult(checkoutId: String) throws -> CheckoutSetupResultDTO {
        let regularObjects: [[String: Any]] = paymentMethods.regular.map { method in
            var object: [String: Any] = [
                "id": method.id,
                "type": method.type.rawValue,
                "name": method.name
            ]
            if let card = method as? CardPaymentMethod {
                object["brands"] = card.brands.map(\.rawValue)
                if let fundingSource = card.fundingSource {
                    object["fundingSource"] = fundingSource.rawValue
                }
            }
            return object
        }
        let storedObjects: [[String: Any]] = paymentMethods.stored.map { method in
            var object: [String: Any] = [
                "id": method.id,
                "type": method.type.rawValue,
                "name": method.name
            ]
            if let card = method as? StoredCardPaymentMethod {
                object["brand"] = card.brand.rawValue
                object["lastFour"] = card.lastFour
                object["expiryMonth"] = card.expiryMonth
                object["expiryYear"] = card.expiryYear
            }
            return object
        }
        return CheckoutSetupResultDTO(
            checkoutId: checkoutId,
            regularPaymentMethodsJson: try encodeJsonArray(regularObjects),
            storedPaymentMethodsJson: try encodeJsonArray(storedObjects)
        )
    }

    private func encodeJsonArray(_ objects: [[String: Any]]) throws -> String {
        let data = try JSONSerialization.data(withJSONObject: objects)
        guard let json = String(data: data, encoding: .utf8) else {
            throw AdyenPigeonError(code: ErrorCodes.invalidPaymentMethods, message: "Unable to encode payment methods.", details: nil)
        }
        return json
    }
}

extension SessionResponseDTO {
    func toSessionResponse() -> SessionResponse {
        SessionResponse(id: id, sessionData: sessionData)
    }
}
