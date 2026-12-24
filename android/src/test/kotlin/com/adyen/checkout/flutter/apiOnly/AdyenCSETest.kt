package com.adyen.checkout.flutter.apiOnly

import com.adyen.checkout.cse.CheckoutEncryptor
import com.adyen.checkout.flutter.generated.CheckoutEncryptorFieldDTO
import org.junit.jupiter.api.Assertions.assertSame
import org.junit.jupiter.api.Test

internal class AdyenCSETest {
    @Test
    fun `when each encryptor field is mapped then it maps to the matching native field`() {
        assertSame(CheckoutEncryptor.Field.CardNumber, AdyenCSE.toNativeField(CheckoutEncryptorFieldDTO.CARD_NUMBER))
        assertSame(CheckoutEncryptor.Field.ExpiryMonth, AdyenCSE.toNativeField(CheckoutEncryptorFieldDTO.EXPIRY_MONTH))
        assertSame(CheckoutEncryptor.Field.ExpiryYear, AdyenCSE.toNativeField(CheckoutEncryptorFieldDTO.EXPIRY_YEAR))
        assertSame(CheckoutEncryptor.Field.SecurityCode, AdyenCSE.toNativeField(CheckoutEncryptorFieldDTO.SECURITY_CODE))
        assertSame(CheckoutEncryptor.Field.KcpPassword, AdyenCSE.toNativeField(CheckoutEncryptorFieldDTO.KCP_PASSWORD))
        assertSame(
            CheckoutEncryptor.Field.BankAccountNumber,
            AdyenCSE.toNativeField(CheckoutEncryptorFieldDTO.BANK_ACCOUNT_NUMBER),
        )
        assertSame(
            CheckoutEncryptor.Field.BankRoutingNumber,
            AdyenCSE.toNativeField(CheckoutEncryptorFieldDTO.BANK_ROUTING_NUMBER),
        )
    }
}
