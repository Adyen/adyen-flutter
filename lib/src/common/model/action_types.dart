/// Action types that both the Android and iOS SDKs declare publicly.
///
/// Use these with [Action.type]. Values that are not listed here are still delivered with their
/// original string.
abstract final class ActionTypes {
  static const String await = 'await';
  static const String redirect = 'redirect';
  static const String nativeRedirect = 'nativeRedirect';
  static const String threeDS2 = 'threeDS2';
}
