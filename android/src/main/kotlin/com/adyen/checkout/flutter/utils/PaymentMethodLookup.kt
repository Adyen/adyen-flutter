package com.adyen.checkout.flutter.utils

import com.adyen.checkout.core.common.CheckoutContext
import com.adyen.checkout.core.components.paymentmethod.PaymentMethod
import com.adyen.checkout.flutter.generated.AdyenPigeonError

internal fun CheckoutContext.findPaymentMethod(paymentMethodId: String): PaymentMethod =
    (paymentMethods.regular + paymentMethods.stored).firstOrNull { it.id == paymentMethodId }
        ?: throw AdyenPigeonError(ErrorCodes.PAYMENT_METHOD_FAILURE, "Payment method not found in active checkout.")
