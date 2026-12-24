/// Configures the Drop-in that `Checkout.startDropIn` presents.
class DropInConfiguration {
  /// Whether stored payment methods are hidden in Drop-in.
  final bool hideStoredPaymentMethods;

  /// Whether Drop-in starts with the last stored payment method selected.
  final bool startWithLastStoredPaymentMethod;

  const DropInConfiguration({
    this.hideStoredPaymentMethods = false,
    this.startWithLastStoredPaymentMethod = true,
  });

  @override
  String toString() => 'DropInConfiguration('
      'hideStoredPaymentMethods: $hideStoredPaymentMethods, '
      'startWithLastStoredPaymentMethod: $startWithLastStoredPaymentMethod)';
}
