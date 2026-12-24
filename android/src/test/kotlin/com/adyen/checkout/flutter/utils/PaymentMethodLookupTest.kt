package com.adyen.checkout.flutter.utils

import com.adyen.checkout.core.common.CheckoutContext
import com.adyen.checkout.core.components.paymentmethod.PaymentMethods
import com.adyen.checkout.core.components.paymentmethod.RegularPaymentMethod
import com.adyen.checkout.core.components.paymentmethod.StoredPaymentMethod
import com.adyen.checkout.flutter.generated.AdyenPigeonError
import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Assertions.assertSame
import org.junit.jupiter.api.Assertions.assertThrows
import org.junit.jupiter.api.Test
import org.mockito.Mockito

internal class PaymentMethodLookupTest {
    @Test
    fun `when regular payment method id is found then it is returned`() {
        val regular = regularPaymentMethod(id = "visa-id", type = "scheme")
        val context = checkoutContext(regular = listOf(regular), stored = emptyList())

        val result = context.findPaymentMethod("visa-id")

        assertSame(regular, result)
    }

    @Test
    fun `when stored payment method id is found then it is returned`() {
        val stored = storedPaymentMethod(id = "stored-id", type = "scheme")
        val context = checkoutContext(regular = emptyList(), stored = listOf(stored))

        val result = context.findPaymentMethod("stored-id")

        assertSame(stored, result)
    }

    @Test
    fun `when only the type matches then payment method is not found`() {
        val context =
            checkoutContext(regular = listOf(regularPaymentMethod(id = "abc", type = "scheme")), stored = emptyList())

        val error = assertThrows(AdyenPigeonError::class.java) { context.findPaymentMethod("scheme") }

        assertEquals(ErrorCodes.PAYMENT_METHOD_FAILURE, error.code)
    }

    @Test
    fun `when payment method id is unknown then payment method is not found`() {
        val context = checkoutContext(regular = emptyList(), stored = emptyList())

        val error = assertThrows(AdyenPigeonError::class.java) { context.findPaymentMethod("unknown") }

        assertEquals(ErrorCodes.PAYMENT_METHOD_FAILURE, error.code)
    }

    private fun checkoutContext(
        regular: List<RegularPaymentMethod>,
        stored: List<StoredPaymentMethod>,
    ): CheckoutContext {
        val paymentMethods = Mockito.mock(PaymentMethods::class.java)
        Mockito.`when`(paymentMethods.regular).thenReturn(regular)
        Mockito.`when`(paymentMethods.stored).thenReturn(stored)
        val context = Mockito.mock(CheckoutContext.Sessions::class.java)
        Mockito.`when`(context.paymentMethods).thenReturn(paymentMethods)
        return context
    }

    private fun regularPaymentMethod(
        id: String,
        type: String,
    ): RegularPaymentMethod {
        val paymentMethod = Mockito.mock(RegularPaymentMethod::class.java)
        Mockito.`when`(paymentMethod.id).thenReturn(id)
        Mockito.`when`(paymentMethod.type).thenReturn(type)
        return paymentMethod
    }

    private fun storedPaymentMethod(
        id: String,
        type: String,
    ): StoredPaymentMethod {
        val paymentMethod = Mockito.mock(StoredPaymentMethod::class.java)
        Mockito.`when`(paymentMethod.id).thenReturn(id)
        Mockito.`when`(paymentMethod.type).thenReturn(type)
        return paymentMethod
    }
}
