package com.adyen.checkout.flutter.apiOnly

import com.adyen.checkout.cse.CheckoutCard
import com.adyen.checkout.cse.CheckoutEncryptor
import com.adyen.checkout.flutter.generated.EncryptedCardDTO
import com.adyen.checkout.flutter.generated.UnencryptedCardDTO

internal object AdyenCSE {
    fun encryptCard(
        card: UnencryptedCardDTO,
        publicKey: String,
    ): EncryptedCardDTO {
        val nativeCard =
            CheckoutCard(
                number = card.cardNumber,
                expiryMonth = card.expiryMonth,
                expiryYear = card.expiryYear,
                securityCode = card.cvc,
            )
        val encryptedCard = CheckoutEncryptor.encrypt(nativeCard, publicKey).getOrThrow()
        return EncryptedCardDTO(
            encryptedCardNumber = encryptedCard.encryptedCardNumber,
            encryptedExpiryMonth = encryptedCard.encryptedExpiryMonth,
            encryptedExpiryYear = encryptedCard.encryptedExpiryYear,
            encryptedSecurityCode = encryptedCard.encryptedSecurityCode,
        )
    }

    fun encryptBin(
        bin: String,
        publicKey: String,
    ): String = CheckoutEncryptor.encrypt(CheckoutEncryptor.Field.Bin, bin, publicKey).getOrThrow()
}
