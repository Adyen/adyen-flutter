/// Submits the payment of an `AdyenCardComponent` from your own pay button.
class CheckoutController {
  Object? _owner;
  Future<void> Function()? _submit;

  /// Validates the form and submits the payment, as if the SDK pay button was
  /// tapped.
  ///
  /// If the input is invalid, the form shows the errors and no payment starts.
  /// The payment result arrives in `onPaymentResult`, not in this [Future].
  ///
  /// Throws a [StateError] if no card is using this controller, or if the card
  /// is not ready yet. Stored cards never use the controller.
  Future<void> submit() async {
    final submit = _submit;
    if (submit == null) {
      throw StateError('CheckoutController is not attached to a component.');
    }
    await submit();
  }

  void _attach(Object owner, Future<void> Function() submit) {
    if (_owner != null && !identical(_owner, owner)) {
      throw StateError(
        'CheckoutController is already attached to a component.',
      );
    }
    _owner = owner;
    _submit = submit;
  }

  void _detach(Object owner) {
    if (!identical(_owner, owner)) {
      return;
    }
    _owner = null;
    _submit = null;
  }
}

void attachCheckoutController(
  CheckoutController? controller,
  Object owner,
  Future<void> Function() submit,
) {
  controller?._attach(owner, submit);
}

void detachCheckoutController(CheckoutController? controller, Object owner) {
  controller?._detach(owner);
}
