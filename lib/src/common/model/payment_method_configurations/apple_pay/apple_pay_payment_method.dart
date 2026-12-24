import 'apple_pay_payment_method_type.dart';

/// The payment method that the shopper selected in the Apple Pay sheet.
class ApplePayPaymentMethod {
  final ApplePayPaymentMethodType type;

  /// The display name of the payment method.
  final String? displayName;

  /// The card network as the PassKit raw value, for example `Visa`.
  final String? network;

  const ApplePayPaymentMethod({
    required this.type,
    this.displayName,
    this.network,
  });

  @override
  String toString() =>
      'ApplePayPaymentMethod(type: $type, displayName: $displayName, network: $network)';
}
