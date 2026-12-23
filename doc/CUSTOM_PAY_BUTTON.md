# Custom Pay Button for the Card Component

By default, `AdyenCardComponent` renders its own native pay button inside the platform view. If you want to place your own Flutter pay button elsewhere on the screen (for example, in a sticky footer or using your app's design system), you can hide the SDK pay button and trigger payment submission with a `CheckoutController`. This works in both the **Advanced** and the **Sessions** flow.

## Usage

1. Create a `CheckoutController` in your widget state.
2. Set `showSubmitButton: false` on `CardComponentConfiguration`.
3. Pass the `controller` to `AdyenCardComponent` (with `AdvancedCheckout` or `SessionCheckout`).
4. Set your button's loading/disabled state in `onPaymentStarted`, which is only called after native form validation passes, and reset it inside `onPaymentResult`.
5. Call `controller.submit()` when your custom Flutter button is pressed.

### Advanced flow

```dart
class _CheckoutScreenState extends State<CheckoutScreen> {
  final CheckoutController _controller = CheckoutController();
  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    final configuration = CardComponentConfiguration(
      environment: Environment.test,
      clientKey: clientKey,
      countryCode: 'NL',
      showSubmitButton: false,
    );

    final advancedCheckout = AdvancedCheckout(
      onSubmit: makePaymentsRequest,
      onAdditionalDetails: makePaymentsDetailsRequest,
    );

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            child: AdyenCardComponent(
              configuration: configuration,
              paymentMethod: paymentMethod,
              checkout: advancedCheckout,
              controller: _controller,
              onPaymentStarted: () {
                if (mounted) {
                  setState(() => _isLoading = true);
                }
              },
              onPaymentResult: (result) async {
                if (mounted) {
                  setState(() => _isLoading = false);
                }
                handlePaymentResult(result);
              },
            ),
          ),
        ),
        FilledButton(
          onPressed: _isLoading ? null : _controller.submit,
          child: _isLoading
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Pay'),
        ),
      ],
    );
  }
}
```

### Sessions flow

The setup is identical, only the `checkout` differs. The SDK makes the `/payments` request internally, so `onPaymentStarted` is the only place to learn that the payment has started.

```dart
final sessionCheckout = await AdyenCheckout.session.create(
  sessionId: sessionId,
  sessionData: sessionData,
  configuration: configuration,
);

AdyenCardComponent(
  configuration: configuration,
  paymentMethod: paymentMethod,
  checkout: sessionCheckout,
  controller: _controller,
  onPaymentStarted: () {
    if (mounted) {
      setState(() => _isLoading = true);
    }
  },
  onPaymentResult: (result) async {
    if (mounted) {
      setState(() => _isLoading = false);
    }
    handlePaymentResult(result);
  },
);
```

## Behavior

- **Validation & submission:** `controller.submit()` validates the native card form and submits the payment as if the SDK pay button had been tapped. Invalid fields are highlighted inside the form and do not emit `onPaymentStarted` or `onPaymentResult`.
- **`onPaymentStarted`:** Called once the form is valid and the payment is being submitted, in both flows and also when the SDK pay button is used. It is a notification only. In the Advanced flow it is called right before `AdvancedCheckout.onSubmit`, which is still where you make the payment request. In the Sessions flow the SDK makes the payment request internally.
- **Payment result:** The `Future<void>` returned by `submit()` completes once the submit request is dispatched to native. The payment outcome continues to be delivered through `onPaymentResult` and, in the Advanced flow, `AdvancedCheckout.onSubmit` and `onAdditionalDetails`.
- **Required controller when hidden:** Passing `showSubmitButton: false` without a `controller` throws an `ArgumentError`.
- **Lifecycle:** A `CheckoutController` can be attached to one active `AdyenCardComponent` at a time. Calling `submit()` before the platform view is created or after the widget is disposed throws a `StateError`. Once the widget is disposed, the controller is detached and can be reused.
- **Multi-tap protection:** Both Android and iOS guard against duplicate submissions while a payment request is in flight (and Android additionally debounces rapid taps). Retrying is automatically re-enabled after an error or cancellation in the Advanced flow.
- **Loading state:** Do not disable your custom button unconditionally inside `onPressed` before validation succeeds — invalid input does not fire `onPaymentStarted` or `onPaymentResult`, so the button would stay disabled. Set your loading/disabled state inside `onPaymentStarted` and reset it inside `onPaymentResult`.
- **Sessions flow completion:** A Sessions payment ends with `onPaymentResult`, after which the session is cleared. Create a new `SessionCheckout` to start another payment.

## Limitations

- **Stored cards are not supported:** Only new card components are supported. On iOS, stored card CVC entry is presented in a modal alert whose button cannot be detached. If a `controller` or `showSubmitButton: false` is passed for a stored card, the SDK pay button remains visible, the controller is not attached, and calling `controller.submit()` throws a `StateError`.
- **Card component only:** Currently supported for `AdyenCardComponent`.
- **One card component at a time:** Show only one `AdyenCardComponent` on screen at a time. Payment events are not tied to a specific card instance, so several visible card components in the same flow can receive each other's events.
