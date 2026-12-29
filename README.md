![Flutter](https://github.com/Adyen/adyen-flutter/assets/13377878/66a9fab8-dba0-426f-acd4-ab0bfd469d20)

# Adyen Flutter Checkout 2.0

[![Pub Package](https://img.shields.io/pub/v/adyen_checkout.svg)](https://pub.dev/packages/adyen_checkout)
[![Adyen iOS](https://img.shields.io/badge/ios-v6.0.0--alpha.2-brightgreen.svg)](https://github.com/Adyen/adyen-ios/releases/tag/6.0.0-alpha.2)
[![Adyen Android](https://img.shields.io/badge/android-v6.0.0--alpha.2-brightgreen.svg)](https://github.com/Adyen/adyen-android/releases/tag/6.0.0-alpha.2)

This prerelease provides a Flutter wrapper around the public Adyen Checkout v6 APIs. It supports
Sessions, generic native payment components, and one-shot action handling.

The first release is `2.0.0-alpha.1` because the native SDK dependencies are alpha releases.

## Supported flows

- **Sessions**: `Checkout.setup` creates a checkout for a session. The native SDK handles the
  `/sessions` payment lifecycle.
- **Drop-in for Sessions**: `checkout.startDropIn()` presents the native Drop-in.
- **Action-only**: `Checkout.setupActionOnly` handles an action returned by your backend, such as a
  3D Secure 2 challenge. Call `ActionOnlyCheckout.handle` with the action.
- **Payment components**: `CheckoutPaymentComponent` renders a payment method. Card, stored cards,
  BLIK, Google Pay on Android, Apple Pay on iOS, and direct methods (iDEAL, PayPal, Klarna, Pay by
  Bank, and TWINT) use the same generic component API. On iOS, Apple Pay renders the native Apple Pay
  button, styled with `ApplePayButtonAppearance`. The button fills the component width and has a
  fixed height. Wrap `CheckoutPaymentComponent` in a `SizedBox` to control its width.
- **Availability**: `checkout.isPaymentMethodAvailable(paymentMethod)` checks whether a payment method
  can be used in the checkout.
- **Theming**: `CheckoutTheme` sets the colors of the native payment components, with separate light
  and dark colors. See [doc/CUSTOMIZATION.md](doc/CUSTOMIZATION.md).
- **Card utilities**: `CheckoutEncryptor` encrypts card data on the device. `CardNumberValidator`,
  `CardExpiryDateValidator`, and `CardSecurityCodeValidator` validate card fields.

The Advanced flow, partial payments and orders, the separate Instant API, and web or desktop
platforms are not part of this alpha.

## Requirements

- Flutter `>=3.27.0` and Dart `>=3.6.0`.
- Android 7.0 (API 24) or later and a `FlutterFragmentActivity` host.
- iOS 16.0 or later.
- `NSCameraUsageDescription` in your iOS app's `Info.plist` when you offer card payments. The native
  card number field shows a card scanner button by default, and iOS terminates the app if the
  scanner opens without this key.
- iOS integration through Swift Package Manager only; CocoaPods is no longer supported. Flutter
  3.27–3.43 projects must opt in to SwiftPM; Flutter 3.44 and later enables it by default. Use
  [adyen_checkout 1.15.0](https://pub.dev/packages/adyen_checkout/versions/1.15.0) as the last
  version for CocoaPods.
- Checkout API v71 or later.
- AGP 9 is supported with built-in Kotlin disabled (requires Flutter 3.44 or later). Built-in
  Kotlin is not supported yet. Make sure `android/gradle.properties` contains
  `android.builtInKotlin=false` and `android.newDsl=false`; Flutter adds them automatically when
  creating or migrating a project. See the [example app](example/android/gradle.properties).
- Android `compileSdk` 37 or later.
- [Kotlin 2.3.21](https://kotlinlang.org/docs/releases.html) or later. For Kotlin DSL builds,
  migrate legacy `android.kotlinOptions` to
  [`kotlin.compilerOptions`](https://kotlinlang.org/docs/gradle-compiler-options.html).
- [AGP 9.4.1](https://developer.android.com/build/releases/gradle-plugin) or later with Gradle
  9.6.0 or later. Older versions can bundle an R8 version that breaks native 3D Secure 2
  payments in release builds with optimization enabled.
- With AGP 8, pin R8 9.4.18 or later to support native 3D Secure 2 payments in release builds
  with optimization enabled. Add the following to your `android/settings.gradle`, after the
  `pluginManagement` block:
  ```groovy
  buildscript {
      repositories {
          google()
      }
      dependencies {
          classpath "com.android.tools:r8:9.4.18"
      }
  }
  ```

Configure your backend return URL and forward incoming native returns to the native Checkout API:

```swift
func application(
    _ application: UIApplication,
    open url: URL,
    options: [UIApplication.OpenURLOptionsKey: Any] = [:]
) -> Bool {
    Checkout.handleReturn(url: url) || super.application(application, open: url, options: options)
}
```

On Android, declare `CheckoutRedirectActivity` in your manifest with an intent filter for your return
URL, see [doc/RETURN_URL.md](doc/RETURN_URL.md#android). It passes returns on to components and Drop-in,
so both can share one return URL. The Flutter package intentionally does not provide a return-URL
generator; merchants configure the URL with their backend and app URL scheme.

## Optional: smoother native components on Android

On Flutter 3.44 or later, you can make interactions with the native components smoother by enabling
[Hybrid Composition++ (HCPP)](https://docs.flutter.dev/platform-integration/android/platform-views).
Add the following inside `<application>` in `android/app/src/main/AndroidManifest.xml`:

```xml
<meta-data
    android:name="io.flutter.embedding.android.EnableHcpp"
    android:value="true" />
```

Flutter uses HCPP on supported Android 14 (API 34) or later devices running Impeller with Vulkan.
Other devices keep the existing rendering path. This setting applies to all Android platform views
in your app, so test them before release.

## Sessions

```dart
final checkout = await Checkout.setup(
  sessionResponse: SessionResponse(
    id: sessionJson['id'] as String,
    sessionData: sessionJson['sessionData'] as String,
  ),
  configuration: configuration,
  callbacks: CheckoutCallbacks(
    onComplete: (result) => consumeSessionResult(result.sessionResult),
    onFailure: handleCheckoutError,
  ),
);

final card = checkout.paymentMethods.regular
    .whereType<CardPaymentMethod>()
    .first;

if (await checkout.isPaymentMethodAvailable(card)) {
  // In your widget tree:
  CheckoutPaymentComponent(
    checkout: checkout,
    paymentMethod: card,
  );
}
```

`checkout.paymentMethods` has two lists: `regular` for new payments and `stored` for the cards and
other methods that the shopper saved. Compare `PaymentMethod.type` with the constants in
`PaymentMethodTypes`, and use the typed classes such as `CardPaymentMethod` and `StoredCardPaymentMethod`
where they apply.

`checkout.dispose()` releases the native checkout. A completion or failure callback also disposes it.

Payment-method callbacks are passed through `CheckoutCallbacks`, like the native v6 SDKs:
`CheckoutCallbacks(card: CardCallbacks(onBinLookup: ...), applePay: ApplePayCallbacks(onAuthorize: ...))`.

Native components render their own submit button by default. Direct methods (iDEAL, PayPal, Klarna,
Pay by Bank, and TWINT) use this same generic component and show the native pay button inside the
platform view. Keep the component mounted while native Checkout owns the payment and action
lifecycle.

```dart
CheckoutPaymentComponent(
  checkout: checkout,
  paymentMethod: paymentMethod,
);
```

Use an optional `CheckoutController` when `showSubmitButton` is `false` (custom merchant button) or
for programmatic submission. It exposes `isReady`, `requiresUserInteraction`, `submit()`, and
lifecycle state. When `showSubmitButton` is `false`, direct/no-input methods collapse to zero
height and the merchant's own button submits through the controller. Dispose a merchant-created
controller with the owning widget.

## Drop-in

```dart
await checkout.startDropIn();
```

Drop-in reports results through the callbacks passed to `Checkout.setup`. `onComplete` receives the
result, and `onFailure` receives the error. When the shopper dismisses Drop-in, `onFailure` receives
an error whose `code` is `CheckoutError.cancelledCode`. On Android, `CheckoutResult.sessionResult` is
null for Drop-in completions. Redirect payment methods need extra setup on Android, see
[doc/RETURN_URL.md](doc/RETURN_URL.md#android). You can combine Drop-in with `CheckoutPaymentComponent` on
one page by using the same `checkout` for both. Configure Drop-in with `DropInConfiguration`, described below.

## Configuration

`CheckoutConfiguration` takes the environment and client key. Every other setting is optional, and an
omitted setting keeps the native default.

| Parameter | Type | Purpose |
|-----------|------|---------|
| `analyticsConfiguration` | `AnalyticsConfiguration` | Whether the native SDKs send analytics data (`isEnabled`). |
| `showSubmitButton` | `bool` | Whether native components render their own submit button. |
| `theme` | `CheckoutTheme` | The colors of the native payment components. |
| `card` | `CardConfiguration` | Card fields, billing address mode, accepted card brands, and the card scanner. |
| `applePay` | `ApplePayConfiguration` | Apple Pay on iOS: merchant details, amount, country code, and button appearance. |
| `googlePay` | `GooglePayConfiguration` | Google Pay on Android: country code, payment options, and button appearance. |
| `dropIn` | `DropInConfiguration` | Drop-in options for stored payment methods. |
| `authentication` | `AuthenticationConfiguration` | 3D Secure 2 options, such as the app URL for app-to-app challenges. |

```dart
final configuration = CheckoutConfiguration(
  environment: Environment.test,
  clientKey: clientKey,
  theme: const CheckoutTheme(
    colors: CheckoutColors(primary: Color(0xFF00112C)),
  ),
  card: const CardConfiguration(
    showCardholderName: true,
    billingAddressMode: BillingAddressMode.full(
      supportedCountryCodes: {'NL', 'DE'},
    ),
    supportedCardBrands: [CardBrand.visa, CardBrand.mastercard],
  ),
  dropIn: const DropInConfiguration(startWithLastStoredPaymentMethod: false),
);
```

`BillingAddressMode` has three modes: `BillingAddressMode.none()` (the default),
`BillingAddressMode.postalCode()`, and `BillingAddressMode.full()`. Both `postalCode` and `full` take
`hideForCardBrands`, and `full` also takes `supportedCountryCodes`.

The amount and country code live on the payment methods that need them: `ApplePayConfiguration`
(`amount`, `countryCode`) and `GooglePayConfiguration` (`countryCode`). Sessions supply the amount
natively. Options that only one native SDK provides are not exposed, except in the Google Pay and
Apple Pay configurations.

## Card encryption and validation

```dart
final isValid = await CardNumberValidator.isValid(cardNumber);

final encryptedCard = await CheckoutEncryptor.encryptCard(
  card: CheckoutCard(
    number: cardNumber,
    expiryMonth: '03',
    expiryYear: '30',
    securityCode: cvc,
  ),
  publicKey: publicKey,
);

final encryptedExpiryMonth = await CheckoutEncryptor.encryptField(
  field: CheckoutEncryptorField.expiryMonth,
  value: '03',
  publicKey: publicKey,
);
```

Encryption failures throw `CheckoutEncryptorError`. Use `CardExpiryDateValidator.isValid` and
`CardSecurityCodeValidator.isValid` to validate the other card fields.

## Migration

Flutter 2.0 is a breaking release and is not source-compatible with Flutter 1.x. See
[`MIGRATION.md`](MIGRATION.md) for the API mapping and removed integrations.

## Support

For issues, create a GitHub issue or contact Adyen Support through the Customer Area.

## License

MIT license. See [LICENSE](LICENSE).
