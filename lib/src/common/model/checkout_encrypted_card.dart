/// Encrypted card data returned by `CheckoutEncryptor.encryptCard`.
///
/// [toString] does not show the encrypted values.
class CheckoutEncryptedCard {
  /// The encrypted card number.
  final String? encryptedCardNumber;

  /// The encrypted expiry month.
  final String? encryptedExpiryMonth;

  /// The encrypted expiry year.
  final String? encryptedExpiryYear;

  /// The encrypted security code.
  final String? encryptedSecurityCode;

  const CheckoutEncryptedCard({
    this.encryptedCardNumber,
    this.encryptedExpiryMonth,
    this.encryptedExpiryYear,
    this.encryptedSecurityCode,
  });

  @override
  String toString() => 'CheckoutEncryptedCard(<redacted>)';
}
