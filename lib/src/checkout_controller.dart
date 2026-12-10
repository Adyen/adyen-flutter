/// Controller for programmatically submitting an Adyen card component in the
/// Advanced flow (for example, when rendering a custom pay button).
class CheckoutController {
  Object? _owner;
  Future<void> Function()? _submit;

  /// Validates the form and submits the payment as if the SDK pay button was
  /// tapped.
  ///
  /// Invalid input is highlighted by the native form and does not produce a
  /// payment result. The payment result is delivered through the component's
  /// existing `onPaymentResult` and `AdvancedCheckout` callbacks, not through
  /// this [Future].
  ///
  /// Throws a [StateError] when the controller is not attached to a mounted
  /// component (never attached, widget already disposed, or passed to an
  /// unsupported component such as a stored card or Sessions flow) or when the
  /// underlying platform view has not been created yet.
  Future<void> submit() async {
    if (_owner == null) {
      throw StateError('CheckoutController is not attached to a component.');
    }
    final submit = _submit;
    if (submit == null) {
      throw StateError('Component submission is not available.');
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
  CheckoutController controller,
  Object owner,
  Future<void> Function() submit,
) {
  controller._attach(owner, submit);
}

void detachCheckoutController(CheckoutController controller, Object owner) {
  controller._detach(owner);
}
