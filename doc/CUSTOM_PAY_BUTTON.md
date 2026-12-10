# Custom Pay Button for the Card Component

By default, `AdyenCardComponent` renders its own native pay button inside the platform view. In the **Advanced flow**, if you want to place your own Flutter pay button elsewhere on the screen (for example, in a sticky footer or using your app's design system), you can hide the SDK pay button and trigger payment submission with a `CheckoutController`.

## Usage

1. Create a `CheckoutController` in your widget state.
2. Set `showSubmitButton: false` on `CardComponentConfiguration`.
3. Pass the `controller` to `AdyenCardComponent` (with `AdvancedCheckout`).
4. Start your button's loading/disabled state inside `AdvancedCheckout.onSubmit` (which only fires after native form validation passes), and reset it inside `onPaymentResult`.
5. Call `controller.submit()` when your custom Flutter button is pressed.

```dart
class _CheckoutScreenState extends State<CheckoutScreen> {
  final CheckoutController _controller = CheckoutController();
  bool _isSubmitting = false;

  @override
  Widget build(BuildContext context) {
    final configuration = CardComponentConfiguration(
      environment: Environment.test,
      clientKey: clientKey,
      countryCode: 'NL',
      showSubmitButton: false,
    );

    final advancedCheckout = AdvancedCheckout(
      onSubmit: (data, [extra]) async {
        if (mounted) {
          setState(() => _isSubmitting = true);
        }
        return makePaymentsRequest(data, extra);
      },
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
              onPaymentResult: (result) async {
                if (mounted) {
                  setState(() => _isSubmitting = false);
                }
                handlePaymentResult(result);
              },
            ),
          ),
        ),
        FilledButton(
          onPressed: _isSubmitting ? null : _controller.submit,
          child: _isSubmitting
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

## Behavior

- **Validation & submission:** `controller.submit()` validates the native card form and submits the payment as if the SDK pay button had been tapped. Invalid fields are highlighted inside the form and do not emit `onSubmit` or `onPaymentResult`.
- **Payment result:** The `Future<void>` returned by `submit()` completes once the submit request is dispatched to native. The payment outcome continues to be delivered through `AdvancedCheckout.onSubmit`, `onAdditionalDetails`, and `onPaymentResult`.
- **Required controller when hidden:** Passing `showSubmitButton: false` without a `controller` throws an `ArgumentError`.
- **Lifecycle:** A `CheckoutController` can be attached to one active `AdyenCardComponent` at a time. Calling `submit()` before the platform view is created or after the widget is disposed throws a `StateError`. Once the widget is disposed, the controller is detached and can be reused.
- **Multi-tap protection:** Both Android and iOS guard against duplicate submissions while a payment request is in flight (and Android additionally debounces rapid taps). Retrying is automatically re-enabled after an error or cancellation.
- **Loading state:** Do not disable your custom button unconditionally inside `onPressed` before validation succeeds — invalid input does not fire `onSubmit` or `onPaymentResult`, so the button would stay disabled. Set your loading/disabled state inside `AdvancedCheckout.onSubmit` and reset it inside `onPaymentResult`.

## Limitations

- **Advanced flow only:** Hiding the submit button and submitting through `CheckoutController` is supported only with `AdvancedCheckout`. If a `controller` or `showSubmitButton: false` is passed with `SessionCheckout`, the SDK logs a message, keeps the SDK pay button visible, does not attach the controller, and calling `controller.submit()` throws a `StateError`.
- **Stored cards are not supported:** Only new card components are supported. On iOS, stored card CVC entry is presented in a modal alert whose button cannot be detached. If a `controller` or `showSubmitButton: false` is passed for a stored card, the SDK pay button remains visible, the controller is not attached, and calling `controller.submit()` throws a `StateError`.
- **Card component only:** Currently supported for `AdyenCardComponent`.
