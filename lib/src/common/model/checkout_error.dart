/// An error from the native Checkout SDKs or from the plugin.
///
/// Compare [code] with the constants of this class, such as [cancelledCode].
class CheckoutError implements Exception {
  static const String genericCode = 'Generic';
  static const String callbackFailureCode = 'CallbackFailure';
  static const String cancelledCode = 'Cancelled';
  static const String invalidConfigurationCode = 'InvalidConfiguration';
  static const String paymentMethodFailureCode = 'PaymentMethodFailure';
  static const String alreadyActiveCode = 'CheckoutAlreadyActive';
  static const String missingControllerCode = 'MissingController';
  static const String invalidClientKeyCode = 'InvalidClientKey';
  static const String invalidLocaleCode = 'InvalidLocale';
  static const String invalidCurrencyCodeCode = 'InvalidCurrencyCode';
  static const String invalidAmountValueCode = 'InvalidAmountValue';
  static const String sessionSetupFailureCode = 'SessionSetupFailure';
  static const String httpErrorCode = 'HttpError';

  final String code;
  final String? message;
  final Object? cause;

  const CheckoutError({
    required this.code,
    this.message,
    this.cause,
  });

  CheckoutError.callbackFailure({String? message, Object? cause})
      : this(
          code: callbackFailureCode,
          message: message ?? 'A checkout callback failed.',
          cause: cause,
        );

  CheckoutError.alreadyActive()
      : this(
          code: alreadyActiveCode,
          message: 'Another checkout flow is already active.',
        );

  CheckoutError.missingController()
      : this(
          code: missingControllerCode,
          message: 'A CheckoutController is required for this payment method.',
        );

  @override
  String toString() => message == null
      ? 'CheckoutError($code)'
      : 'CheckoutError($code): $message';
}
