import '../../checkout_runtime.dart';
import 'action.dart';
import 'checkout_callbacks.dart';
import 'checkout_configuration.dart';
import 'checkout_error.dart';
import 'checkout_results.dart';

/// The callbacks of an [ActionOnlyCheckout].
class ActionOnlyCheckoutCallbacks {
  /// Returns the additional details of the action, for example after a 3D Secure 2 challenge.
  final AdditionalDetailsCallback onAdditionalDetails;

  /// Called when the action fails, including when the native setup fails.
  final void Function(CheckoutError error) onFailure;

  /// Called when the action completes.
  final void Function(AdvancedCheckoutResult result)? onComplete;

  const ActionOnlyCheckoutCallbacks({
    required this.onAdditionalDetails,
    required this.onFailure,
    this.onComplete,
  });
}

/// Handles a single action, such as 3D Secure 2, without a Sessions checkout.
///
/// Create one with `Checkout.setupActionOnly`. Call [handle] to run the action. The results and errors are delivered
/// through [ActionOnlyCheckoutCallbacks].
final class ActionOnlyCheckout {
  final CheckoutConfiguration _configuration;
  final ActionOnlyCheckoutCallbacks _callbacks;
  final CheckoutRuntime _runtime;

  ActionOnlyCheckout._({
    required CheckoutConfiguration configuration,
    required ActionOnlyCheckoutCallbacks callbacks,
    required CheckoutRuntime runtime,
  })  : _configuration = configuration,
        _callbacks = callbacks,
        _runtime = runtime;

  /// Runs [action].
  ///
  /// Native setup runs here, because Android needs the action during setup. Setup errors, and calling [handle] while
  /// another action is in progress, are reported through `onFailure`. This method returns immediately.
  void handle(Action action) => _runtime.handleActionOnly(
        action: action,
        configuration: _configuration,
        callbacks: _callbacks,
      );
}

ActionOnlyCheckout createActionOnlyCheckout({
  required CheckoutConfiguration configuration,
  required ActionOnlyCheckoutCallbacks callbacks,
  required CheckoutRuntime runtime,
}) =>
    ActionOnlyCheckout._(
      configuration: configuration,
      callbacks: callbacks,
      runtime: runtime,
    );
