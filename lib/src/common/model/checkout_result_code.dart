/// The result code of a payment, as returned by the Adyen API.
///
/// Compare it with the constants, such as [authorised], to decide what to show the shopper. The type is open:
/// result codes that are not listed here are still delivered with their original string.
final class CheckoutResultCode {
  /// The raw result code, as returned in the `resultCode` field of the response.
  final String value;

  const CheckoutResultCode(this.value);

  /// The 3D Secure 2 authentication finished.
  static const CheckoutResultCode authenticationFinished =
      CheckoutResultCode('AuthenticationFinished');

  /// The payment does not require 3D Secure 2 authentication.
  static const CheckoutResultCode authenticationNotRequired =
      CheckoutResultCode('AuthenticationNotRequired');

  /// The payment was authorised.
  static const CheckoutResultCode authorised = CheckoutResultCode('Authorised');

  /// The payment was refused.
  static const CheckoutResultCode refused = CheckoutResultCode('Refused');

  /// The final result of the payment is not available yet.
  static const CheckoutResultCode pending = CheckoutResultCode('Pending');

  /// The payment was cancelled.
  static const CheckoutResultCode cancelled = CheckoutResultCode('Cancelled');

  /// An error occurred while the payment was processed.
  static const CheckoutResultCode error = CheckoutResultCode('Error');

  /// The payment request was received, and the final result is not available yet.
  static const CheckoutResultCode received = CheckoutResultCode('Received');

  /// The shopper needs to be redirected to complete the payment.
  static const CheckoutResultCode redirectShopper =
      CheckoutResultCode('RedirectShopper');

  /// The issuer requires the 3D Secure 2 device fingerprint of the shopper.
  static const CheckoutResultCode identifyShopper =
      CheckoutResultCode('IdentifyShopper');

  /// The issuer requires a 3D Secure 2 challenge.
  static const CheckoutResultCode challengeShopper =
      CheckoutResultCode('ChallengeShopper');

  /// A voucher or QR code needs to be presented to the shopper.
  static const CheckoutResultCode presentToShopper =
      CheckoutResultCode('PresentToShopper');

  @override
  bool operator ==(Object other) =>
      other is CheckoutResultCode && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => 'CheckoutResultCode($value)';
}
