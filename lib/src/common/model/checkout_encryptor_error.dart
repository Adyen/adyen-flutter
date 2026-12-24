/// An error thrown by `CheckoutEncryptor`.
///
/// Compare [code] with [invalidCardCode], [invalidPublicKeyCode] or [encryptionFailedCode]. Other platform errors are
/// reported as [encryptionFailedCode] with the original error in [cause].
class CheckoutEncryptorError implements Exception {
  static const String invalidCardCode = 'InvalidCard';
  static const String invalidPublicKeyCode = 'InvalidPublicKey';
  static const String encryptionFailedCode = 'EncryptionFailed';

  /// The error code.
  final String code;

  /// A message that describes the error, when the native SDK provides one.
  final String? message;

  /// The original error, when the error came from the platform.
  final Object? cause;

  const CheckoutEncryptorError({
    required this.code,
    this.message,
    this.cause,
  });

  @override
  String toString() => message == null
      ? 'CheckoutEncryptorError($code)'
      : 'CheckoutEncryptorError($code): $message';
}
