# Migrating to Checkout 2.0

Checkout 2.0 is a breaking prerelease aligned with the public Adyen Android and iOS v6 alpha APIs.
It supports Android and iOS only.

Use the section that matches the version you upgrade from: [2.0.0-alpha.1](#from-200-alpha1) or
[1.x](#from-1x-entry-points).

## From 2.0.0-alpha.1

Each table maps a name, type, or behavior of 2.0.0-alpha.1 to the current API. Rows marked
"Removed" have no replacement. Use the names in the right column.

### Entry points and flows

| 2.0.0-alpha.1 | Current |
|---------------|---------|
| `Checkout.setupSession(...)` returns `SessionCheckout` | `Checkout.setup(...)` returns `Checkout` |
| `Checkout.setupAdvanced(...)` | Removed. Use Sessions. |
| `Checkout.handleAction(action:, configuration:, onAdditionalDetails:)` | `Checkout.setupActionOnly(configuration:, callbacks:)` returns `ActionOnlyCheckout`. Call `handle(action)`. Results and errors arrive through `ActionOnlyCheckoutCallbacks`. |
| `Checkout.enableConsoleLogging(enabled:)` | `Checkout.setLogLevel(CheckoutLogLevel.verbose)` or `CheckoutLogLevel.off` |
| `Checkout.getThreeDS2SdkVersion()` | `Checkout.getThreeDS2SdkVersion()` (unchanged) |
| `SessionCheckout` and the `CheckoutFlow` base class | `Checkout`. The base class is removed. |
| `SessionCheckout.paymentMethods` and `SessionCheckout.storedPaymentMethods` | `checkout.paymentMethods.regular` and `checkout.paymentMethods.stored` |
| `SessionCheckout.id` and `SessionCheckout.callbacks` | Removed from the public API. |
| (none) | `checkout.isPaymentMethodAvailable(paymentMethod)` |
| (none) | `checkout.startDropIn()` |
| `Checkout.encryptCard(card: UnencryptedCard, publicKey:)` returns `EncryptedCard` | `CheckoutEncryptor.encryptCard(card: CheckoutCard, publicKey:)` returns `CheckoutEncryptedCard` |
| `Checkout.encryptBin(...)` | Removed. BIN encryption is not public on iOS. |
| (none) | `CheckoutEncryptor.encryptField(field:, value:, publicKey:)` |
| `Checkout.validateCardNumber(cardNumber:, enableLuhnCheck:)` | `CardNumberValidator.isValid(cardNumber, enableLuhnCheck:)` |
| `Checkout.validateCardExpiryDate(expiryMonth:, expiryYear:)` | `CardExpiryDateValidator.isValid(expiryMonth:, expiryYear:)` |
| `Checkout.validateCardSecurityCode(securityCode:, cardBrand: String?)` | `CardSecurityCodeValidator.isValid(securityCode, cardBrand: CardBrand?)` |

### Callbacks and results

| 2.0.0-alpha.1 | Current |
|---------------|---------|
| `SessionCheckoutCallbacks` | `CheckoutCallbacks`, with the new optional `card` and `applePay` parameters |
| `SessionCheckoutResult` | `CheckoutResult` |
| `SessionCheckoutResult.resultCode: String` | `CheckoutResult.resultCode: CheckoutResultCode`. Compare with the constants, such as `CheckoutResultCode.authorised`, or use `.value` for the raw string. |
| `SessionCheckoutResult.sessionData` | Removed. Use `sessionId`, and `sessionResult` (nullable). |
| `AdvancedCheckoutResult.resultCode: String` | `AdvancedCheckoutResult.resultCode: CheckoutResultCode` |
| `AdvancedCheckoutCallbacks` | Removed. Use `ActionOnlyCheckoutCallbacks` for actions. |
| `SubmitResult`, `SubmitCompletion`, `SubmitAction`, `SubmitRetry`, `PaymentComponentData` | Removed. |
| `BeforeSubmitProceed(data:)` and `BeforeSubmitAbort()` | `BeforeSubmitResult.proceed(data:)` and `BeforeSubmitResult.abort()` |
| `CheckoutError.cancellationCode` | `CheckoutError.cancelledCode` |
| (none) | New `CheckoutError` codes: `invalidClientKeyCode`, `invalidLocaleCode`, `invalidCurrencyCodeCode`, `invalidAmountValueCode`, `sessionSetupFailureCode`, and `httpErrorCode` |
| `EncryptedCard` | `CheckoutEncryptedCard`, with the same field names |
| Encryption failures as `CheckoutError` | `CheckoutEncryptorError`, with the codes `invalidCardCode`, `invalidPublicKeyCode`, and `encryptionFailedCode` |

### Payment methods and constants

| 2.0.0-alpha.1 | Current |
|---------------|---------|
| `PaymentMethod(type:, name:, data:)`, `PaymentMethod.fromJson`, and `PaymentMethod.data` | `PaymentMethod` is abstract, with `id`, `type`, and `name`. The SDK returns `RegularPaymentMethod`, `CardPaymentMethod`, `StoredPaymentMethod`, or `StoredCardPaymentMethod`. Create none yourself. |
| `StoredPaymentMethod.supportedShopperInteractions` | Removed. |
| `PaymentMethods(regular:, stored:)`, `PaymentMethods.fromJson`, `PaymentMethods.toJson`, and the `paymentMethods` and `storedPaymentMethods` getters | `PaymentMethods.regular` and `PaymentMethods.stored`, both unmodifiable. The SDK creates them. |
| Payment method type strings, such as `'scheme'` | `PaymentMethodTypes.scheme`. `PaymentMethod.type` stays a `String`, because the backend can add types. |
| Action type strings, such as `'redirect'` | `ActionTypes.redirect` |
| `List<String>` card brands | `List<CardBrand>`, using `CardBrand.visa`, `CardBrand.mastercard`, or `CardBrand('txVariant')` |
| (none) | `CardPaymentMethod.brands` (`List<CardBrand>`) and `CardPaymentMethod.fundingSource` (`CardFundingSource?`) |
| `resultCode` strings, such as `'Authorised'` | `CheckoutResultCode` constants, such as `CheckoutResultCode.authorised` |

### Configuration

| 2.0.0-alpha.1 | Current |
|---------------|---------|
| `CheckoutConfiguration.cardConfiguration` | `CheckoutConfiguration.card` |
| `CheckoutConfiguration.googlePayConfiguration` | `CheckoutConfiguration.googlePay` |
| `CheckoutConfiguration.applePayConfiguration` | `CheckoutConfiguration.applePay` |
| (none) | `CheckoutConfiguration.theme` (`CheckoutTheme`), `dropIn` (`DropInConfiguration`), and `authentication` (`AuthenticationConfiguration`) |
| `CheckoutConfiguration.countryCode` and `CheckoutConfiguration.amount` | Removed. Use `ApplePayConfiguration.countryCode` and `amount`, and `GooglePayConfiguration.countryCode`. |
| `AnalyticsConfiguration(enabled:)` | `AnalyticsConfiguration(isEnabled:)` |
| `FieldVisibility` | `CheckoutFieldVisibility`, with the same values: `show`, `hide`, and `auto` |
| `BillingAddressMode.none` and `BillingAddressMode.postalCode` (enum values) | Sealed class with factories: `BillingAddressMode.none()`, `BillingAddressMode.postalCode(hideForCardBrands:)`, and `BillingAddressMode.full(supportedCountryCodes:, hideForCardBrands:)` |
| `CardConfiguration.supportedCardBrands: List<String>?` | `List<CardBrand>?` |
| `CardConfiguration.showSupportedCardBrandLogos` | Removed. |
| `CardConfiguration.installmentConfiguration`, `InstallmentConfiguration`, `InstallmentOptions`, `DefaultInstallmentOptions`, and `CardBasedInstallmentOptions` | Removed. Set `installmentOptions` in the `/sessions` request. |
| `CardConfiguration.onBinChange` and `CardConfiguration.onBinLookup` | `CheckoutCallbacks(card: CardCallbacks(onBinChange:, onBinLookup:))` |
| (none) | `CardConfiguration.showCardScanner` (default `true`) |
| `CardConfiguration.socialSecurityNumberVisibility` | Same name. It was ignored on iOS and is applied now. |
| `ApplePayConfiguration.buttonStyle: ApplePayButtonStyle(theme:, type:, cornerRadius:)` | `ApplePayConfiguration.buttonAppearance: ApplePayButtonAppearance(buttonType:, buttonStyle:, cornerRadius:)` |
| `ApplePayButtonTheme` | `ApplePayButtonStyle`, with the values `black`, `white`, `whiteOutline`, and `automatic` |
| `ApplePayButtonType` | Unchanged |
| `ApplePayConfiguration.buttonWidth` and `buttonHeight` | Removed. The native button has a fixed height. |
| `ApplePayConfiguration.onSelectShippingMethod`, `onSelectShippingContact`, `onChangeCouponCode`, and `onAuthorize` | `CheckoutCallbacks(applePay: ApplePayCallbacks(...))`, with the same callback names |
| (none) | `ApplePayCallbacks.onSelectPaymentMethod` |
| `GooglePayConfiguration.emailRequired` | `GooglePayConfiguration.isEmailRequired` |
| `GooglePayConfiguration.existingPaymentMethodRequired` | `GooglePayConfiguration.isExistingPaymentMethodRequired` |
| `GooglePayConfiguration.shippingAddressRequired` | `GooglePayConfiguration.isShippingAddressRequired` |
| (none) | `GooglePayConfiguration.countryCode` (required), `allowedPaymentMethods`, `checkoutOption`, and `appearance` |
| `MerchantInfo.merchantId` | Removed. |
| (none) | `MerchantInfo.softwareInfo` |

## From 1.x: entry points

Replace the v1 session and advanced setup calls:

```dart
AdyenCheckout.session.setup(...)
AdyenCheckout.advanced.setup(...)
```

Replace them with `Checkout.setup(...)`, a static method that returns a `Checkout`. Results are
delivered through `CheckoutCallbacks` and `CheckoutResult`.

```dart
final checkout = await Checkout.setup(
  sessionResponse: sessionResponse,
  configuration: configuration,
  callbacks: CheckoutCallbacks(
    onComplete: onSessionComplete,
    onFailure: onFailure,
  ),
);
```

The Advanced flow is not available in Checkout 2.0. The native Android and iOS v6 SDKs no longer
expose it publicly, so `setupAdvanced`, `AdvancedCheckout`, `AdvancedCheckoutCallbacks`,
`SubmitResult` and `PaymentComponentData` have been removed. Use Sessions instead.

`Checkout.setupActionOnly` replaces the legacy standalone action component. It returns an
`ActionOnlyCheckout`. Call `handle(action)` on it. Results and errors arrive through
`ActionOnlyCheckoutCallbacks`, which also supplies the additional-details callback.

```dart
final actionCheckout = await Checkout.setupActionOnly(
  configuration: configuration,
  callbacks: ActionOnlyCheckoutCallbacks(
    onAdditionalDetails: onAdditionalDetails,
    onFailure: onFailure,
    onComplete: onActionComplete,
  ),
);
actionCheckout.handle(Action.fromJson(actionJson));
```

## From 1.x: components

Replace `AdyenComponent` with `CheckoutPaymentComponent`. The component no longer accepts a
configuration or result callback:

```dart
CheckoutPaymentComponent(
  checkout: checkout,
  paymentMethod: checkout.paymentMethods.regular.first,
  controller: controller,
);
```

Completion and failure are delivered through the callback object passed during setup. Use
`CheckoutController` for direct methods and custom submit buttons.

### Instant methods

The separate v1 Instant API is replaced by the generic component used for other payment methods.
Select iDEAL, PayPal, Klarna, Pay by Bank, or TWINT from `checkout.paymentMethods.regular` and render
it with `CheckoutPaymentComponent`. By default, the native component renders its own pay button, so
you do not need a Flutter button.

If you set `showSubmitButton` to `false`, pass a `CheckoutController`. Show your own button only when
`controller.requiresUserInteraction` is `false`, and call `controller.submit()` from it. Keep the
component mounted while the payment is active so native Checkout can present and complete actions.

## From 1.x: models and callbacks

- Raw payment-method maps become `PaymentMethods`, with `regular` and `stored` lists of typed
  `PaymentMethod` subclasses.
- Action callback payloads become `ActionComponentData`; the data is available through its
  unmodifiable `data` map.
- `PaymentEvent` becomes `AdditionalDetailsResult`, `CheckoutResult`, and `CheckoutError`.
- Payment-method callbacks no longer live on the payment-method configurations. Apple Pay callbacks
  (`onSelectShippingMethod`, `onSelectShippingContact`, `onChangeCouponCode`, `onAuthorize`) move
  from `ApplePayConfiguration` to `ApplePayCallbacks`, and card BIN callbacks (`onBinChange`,
  `onBinLookup`) move from `CardConfiguration` to `CardCallbacks`. Pass them through
  `CheckoutCallbacks(applePay: ..., card: ...)`, mirroring the native v6 SDKs.
- `CardNumberValidator`, `CardExpiryDateValidator`, and `CardSecurityCodeValidator` return `bool`.
  Expiry validation requires two-digit `MM` and `YY` strings.
- `getReturnUrl()` is removed. Configure the return URL in the backend. On iOS, forward incoming URLs to
  the native Checkout API in the host application. On Android, declare `CheckoutRedirectActivity` with an
  intent filter for the URL. See [doc/RETURN_URL.md](doc/RETURN_URL.md).

## From 1.x: removed APIs

Drop-in is available for Sessions again through `checkout.startDropIn()`. The separate Instant API,
partial-payment and order APIs, the legacy action component, generated Pigeon types, granular legacy
3DS2 appearance configuration, and CocoaPods integration are not part of the 2.0 alpha. Instant
payment methods work through the generic component (see Instant methods above).

## From 1.x: configuration

`CheckoutConfiguration` now accepts the v6-aligned fields:

- `environment` and `clientKey`;
- `analyticsConfiguration`, `showSubmitButton`, `theme`, `dropIn`, and `authentication`;
- `card`, `applePay`, and `googlePay` (Google Pay is supported on Android only).

`CardConfiguration.installmentConfiguration` is removed. Set `installmentOptions` in the `/sessions`
request instead.

Unsupported fields are removed rather than silently ignored. The top-level `amount` and
`countryCode` are gone: move them into `ApplePayConfiguration` (`amount` and `countryCode`, both
required) and `GooglePayConfiguration` (`countryCode`, required). Sessions supply the amount
natively. Google Pay is supported on Android only.
