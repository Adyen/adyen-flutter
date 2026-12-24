package com.adyen.checkout.flutter.apiOnly

import com.adyen.checkout.cse.CheckoutCard
import com.adyen.checkout.cse.CheckoutEncryptor
import com.adyen.checkout.flutter.generated.CheckoutCardDTO
import com.adyen.checkout.flutter.generated.CheckoutEncryptedCardDTO
import com.adyen.checkout.flutter.generated.CheckoutEncryptorFieldDTO

internal object AdyenCSE {
    fun encryptCard(
        card: CheckoutCardDTO,
        publicKey: String,
    ): CheckoutEncryptedCardDTO {
        val nativeCard =
            CheckoutCard(
                number = card.number,
                expiryMonth = card.expiryMonth,
                expiryYear = card.expiryYear,
                securityCode = card.securityCode,
            )
        val encryptedCard = CheckoutEncryptor.encrypt(nativeCard, publicKey).getOrThrow()
        return CheckoutEncryptedCardDTO(
            encryptedCardNumber = encryptedCard.encryptedCardNumber,
            encryptedExpiryMonth = encryptedCard.encryptedExpiryMonth,
            encryptedExpiryYear = encryptedCard.encryptedExpiryYear,
            encryptedSecurityCode = encryptedCard.encryptedSecurityCode,
        )
    }

    fun encryptField(
        field: CheckoutEncryptorFieldDTO,
        value: String,
        publicKey: String,
    ): String = CheckoutEncryptor.encrypt(toNativeField(field), value, publicKey).getOrThrow()

    fun toNativeField(field: CheckoutEncryptorFieldDTO): CheckoutEncryptor.Field =
        when (field) {
            CheckoutEncryptorFieldDTO.CARD_NUMBER -> CheckoutEncryptor.Field.CardNumber
            CheckoutEncryptorFieldDTO.EXPIRY_MONTH -> CheckoutEncryptor.Field.ExpiryMonth
            CheckoutEncryptorFieldDTO.EXPIRY_YEAR -> CheckoutEncryptor.Field.ExpiryYear
            CheckoutEncryptorFieldDTO.SECURITY_CODE -> CheckoutEncryptor.Field.SecurityCode
            CheckoutEncryptorFieldDTO.KCP_PASSWORD -> CheckoutEncryptor.Field.KcpPassword
            CheckoutEncryptorFieldDTO.BANK_ACCOUNT_NUMBER -> CheckoutEncryptor.Field.BankAccountNumber
            CheckoutEncryptorFieldDTO.BANK_ROUTING_NUMBER -> CheckoutEncryptor.Field.BankRoutingNumber
        }
}
