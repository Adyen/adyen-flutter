import '../../checkout_runtime.dart';
import 'action_only_checkout.dart';
import 'checkout_callbacks.dart';
import 'checkout_configuration.dart';
import 'checkout_log_level.dart';
import 'payment_method.dart';
import 'session_response.dart';

/// A Sessions checkout.
///
/// Create one with [Checkout.setup]. Only one checkout flow can be active at a time. Call [dispose] when the flow is
/// no longer needed, or wait for the completion or failure callback, which disposes the checkout.
final class Checkout {
  final String _id;
  final PaymentMethods _paymentMethods;
  final CheckoutCallbacks _callbacks;
  final CheckoutRuntime _runtime;
  bool _disposed = false;

  Checkout._({
    required String id,
    required PaymentMethods paymentMethods,
    required CheckoutCallbacks callbacks,
    required CheckoutRuntime runtime,
  })  : _id = id,
        _paymentMethods = paymentMethods,
        _callbacks = callbacks,
        _runtime = runtime;

  /// Sets up a Sessions checkout for [sessionResponse].
  ///
  /// Results are delivered through [callbacks]. Throws `CheckoutError` when another flow is active or the setup fails.
  static Future<Checkout> setup({
    required SessionResponse sessionResponse,
    required CheckoutConfiguration configuration,
    required CheckoutCallbacks callbacks,
  }) =>
      CheckoutRuntime.instance.setupSession(
        sessionResponse: sessionResponse,
        configuration: configuration,
        callbacks: callbacks,
      );

  /// Sets up a checkout that only handles actions, such as 3D Secure 2, without a Sessions checkout.
  ///
  /// Native setup runs when [ActionOnlyCheckout.handle] is called, because Android needs the action during setup.
  /// Setup errors therefore arrive in `ActionOnlyCheckoutCallbacks.onFailure`. Throws `CheckoutError` when another flow
  /// is active.
  static Future<ActionOnlyCheckout> setupActionOnly({
    required CheckoutConfiguration configuration,
    required ActionOnlyCheckoutCallbacks callbacks,
  }) =>
      CheckoutRuntime.instance.setupActionOnly(
        configuration: configuration,
        callbacks: callbacks,
      );

  /// Sets the log level of the native SDKs.
  static Future<void> setLogLevel(CheckoutLogLevel level) =>
      CheckoutRuntime.instance.setLogLevel(level);

  /// Returns the version of the native 3D Secure 2 SDK.
  static Future<String> getThreeDS2SdkVersion() =>
      CheckoutRuntime.instance.getThreeDS2SdkVersion();

  /// The payment methods of this checkout. The lists are built once at setup.
  PaymentMethods get paymentMethods => _paymentMethods;

  /// Returns whether [paymentMethod] can be used in this checkout.
  Future<bool> isPaymentMethodAvailable(PaymentMethod paymentMethod) =>
      _runtime.isPaymentMethodAvailable(
        checkoutId: _id,
        paymentMethodId: paymentMethod.id,
      );

  /// Whether this checkout has been disposed.
  bool get isDisposed => _disposed;

  /// Disposes this checkout and releases its native resources. Calling it more than once has no effect.
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _runtime.disposeCheckout(_id);
  }

  /// Presents Drop-in for this checkout.
  ///
  /// The returned future completes once Drop-in is presented. Payment results are delivered through the callbacks of
  /// [setup]: `onComplete` on completion and `onFailure` on failure. When the shopper dismisses Drop-in, `onFailure`
  /// is invoked with `CheckoutError.cancelledCode`.
  Future<void> startDropIn() => _runtime.startDropIn(_id);
}

Checkout createCheckout({
  required String id,
  required PaymentMethods paymentMethods,
  required CheckoutCallbacks callbacks,
  required CheckoutRuntime runtime,
}) =>
    Checkout._(
      id: id,
      paymentMethods: paymentMethods,
      callbacks: callbacks,
      runtime: runtime,
    );

String checkoutIdOf(Checkout checkout) => checkout._id;

CheckoutCallbacks checkoutCallbacksOf(Checkout checkout) => checkout._callbacks;

CheckoutRuntime checkoutRuntimeOf(Checkout checkout) => checkout._runtime;

void markCheckoutDisposed(Checkout checkout) {
  checkout._disposed = true;
}
