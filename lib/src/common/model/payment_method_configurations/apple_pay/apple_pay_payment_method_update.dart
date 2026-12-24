import 'apple_pay_payment_error.dart';
import 'apple_pay_summary_item.dart';

/// The update to the Apple Pay summary after the shopper selected a payment method.
class ApplePayPaymentMethodUpdate {
  final List<ApplePaySummaryItem> summaryItems;

  /// Errors to show in the Apple Pay sheet. Null shows no errors.
  final List<ApplePayPaymentError>? errors;

  const ApplePayPaymentMethodUpdate({
    required this.summaryItems,
    this.errors,
  });
}
