/// Card data to encrypt with `CheckoutEncryptor.encryptCard`.
///
/// [toString] does not show the card data.
class CheckoutCard {
  /// The card number.
  final String? number;

  /// The two-digit expiry month.
  final String? expiryMonth;

  /// The two-digit expiry year.
  final String? expiryYear;

  /// The security code of the card.
  final String? securityCode;

  const CheckoutCard({
    this.number,
    this.expiryMonth,
    this.expiryYear,
    this.securityCode,
  });

  @override
  String toString() => 'CheckoutCard(<redacted>)';
}
