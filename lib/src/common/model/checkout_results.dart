import 'checkout_result_code.dart';

/// The result of a completed Sessions checkout.
class CheckoutResult {
  /// The result code of the payment.
  final CheckoutResultCode resultCode;

  /// The identifier of the session that was completed.
  final String sessionId;

  /// The session result, or null when the native SDK does not provide one.
  final String? sessionResult;

  const CheckoutResult({
    required this.resultCode,
    required this.sessionId,
    this.sessionResult,
  });

  @override
  String toString() =>
      'CheckoutResult(resultCode: $resultCode, sessionId: $sessionId)';
}

/// The result of an action that an action-only checkout handled.
class AdvancedCheckoutResult {
  /// The result code of the action.
  final CheckoutResultCode resultCode;

  const AdvancedCheckoutResult({required this.resultCode});

  @override
  String toString() => 'AdvancedCheckoutResult(resultCode: $resultCode)';
}

/// The outcome of the additional details of an action, returned from `AdditionalDetailsCallback`.
sealed class AdditionalDetailsResult {
  const AdditionalDetailsResult._();

  /// Completes the action with [resultCode], as returned by the Adyen API.
  const factory AdditionalDetailsResult.completion(
      {required String resultCode}) = AdditionalDetailsCompletion;
}

/// The [AdditionalDetailsResult.completion] outcome.
final class AdditionalDetailsCompletion extends AdditionalDetailsResult {
  final String resultCode;

  const AdditionalDetailsCompletion({required this.resultCode}) : super._();
}
