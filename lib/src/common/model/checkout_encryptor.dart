import '../../checkout_runtime.dart';
import 'checkout_card.dart';
import 'checkout_encrypted_card.dart';

/// A field of card data that `CheckoutEncryptor.encryptField` can encrypt.
enum CheckoutEncryptorField {
  /// The card number.
  cardNumber,

  /// The expiry month.
  expiryMonth,

  /// The expiry year.
  expiryYear,

  /// The security code.
  securityCode,

  /// The KCP password of a Korean card.
  kcpPassword,

  /// The bank account number.
  bankAccountNumber,

  /// The bank routing number.
  bankRoutingNumber,
}

/// Encrypts card data on the device with an Adyen public key.
///
/// Failures throw `CheckoutEncryptorError`.
abstract final class CheckoutEncryptor {
  /// Encrypts [card] with [publicKey].
  static Future<CheckoutEncryptedCard> encryptCard({
    required CheckoutCard card,
    required String publicKey,
  }) =>
      CheckoutRuntime.instance.encryptCard(card: card, publicKey: publicKey);

  /// Encrypts a single [value] of the given [field] with [publicKey].
  static Future<String> encryptField({
    required CheckoutEncryptorField field,
    required String value,
    required String publicKey,
  }) =>
      CheckoutRuntime.instance.encryptField(
        field: field,
        value: value,
        publicKey: publicKey,
      );
}
