import '../../checkout_runtime.dart';
import 'card_brand.dart';

/// Validates card numbers with the native SDK.
abstract final class CardNumberValidator {
  /// Returns whether [cardNumber] is valid. Set [enableLuhnCheck] to false to skip the Luhn checksum.
  static Future<bool> isValid(
    String cardNumber, {
    bool enableLuhnCheck = true,
  }) =>
      CheckoutRuntime.instance.validateCardNumber(
        cardNumber: cardNumber,
        enableLuhnCheck: enableLuhnCheck,
      );
}

/// Validates card expiry dates.
abstract final class CardExpiryDateValidator {
  /// Returns whether the expiry date is valid. Both [expiryMonth] and [expiryYear] must be two digits, for example
  /// `03` and `30`.
  static Future<bool> isValid({
    required String expiryMonth,
    required String expiryYear,
  }) =>
      CheckoutRuntime.instance.validateCardExpiryDate(
        expiryMonth: expiryMonth,
        expiryYear: expiryYear,
      );
}

/// Validates card security codes.
abstract final class CardSecurityCodeValidator {
  /// Returns whether [securityCode] is valid. Pass [cardBrand] to validate the length for that brand.
  static Future<bool> isValid(
    String securityCode, {
    CardBrand? cardBrand,
  }) =>
      CheckoutRuntime.instance.validateCardSecurityCode(
        securityCode: securityCode,
        cardBrand: cardBrand?.txVariant,
      );
}
