/// The authentication methods that Google Pay accepts.
///
/// Use the values with `GooglePayAllowedCard.allowedAuthMethods`.
abstract final class AllowedAuthMethods {
  /// Cards with a PAN only.
  static const String panOnly = 'PAN_ONLY';

  /// Cards with a 3D Secure cryptogram.
  static const String cryptogram3ds = 'CRYPTOGRAM_3DS';
}
