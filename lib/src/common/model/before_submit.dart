import 'address.dart';
import 'shopper_name.dart';

class BeforeSubmitData {
  final Address? billingAddress;
  final Address? deliveryAddress;
  final ShopperName? shopperName;
  final String? shopperEmail;

  const BeforeSubmitData({
    this.billingAddress,
    this.deliveryAddress,
    this.shopperName,
    this.shopperEmail,
  });
}

/// The result of an `OnBeforeSubmitCallback`.
sealed class BeforeSubmitResult {
  const BeforeSubmitResult();

  /// Continues the payment with [data] and, optionally, [sessionData].
  const factory BeforeSubmitResult.proceed({
    required BeforeSubmitData data,
    String? sessionData,
  }) = BeforeSubmitProceed;

  /// Aborts the payment before it is submitted.
  const factory BeforeSubmitResult.abort() = BeforeSubmitAbort;
}

/// The [BeforeSubmitResult.proceed] result.
final class BeforeSubmitProceed extends BeforeSubmitResult {
  final BeforeSubmitData data;
  final String? sessionData;

  const BeforeSubmitProceed({
    required this.data,
    this.sessionData,
  });
}

/// The [BeforeSubmitResult.abort] result.
final class BeforeSubmitAbort extends BeforeSubmitResult {
  const BeforeSubmitAbort();
}

typedef OnBeforeSubmitCallback = Future<BeforeSubmitResult> Function(
  BeforeSubmitData data,
);
