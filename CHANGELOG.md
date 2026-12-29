## Unreleased

### New

- Added `Checkout.startDropIn()` to present Drop-in for a Sessions checkout on Android and iOS.
  Results arrive through `CheckoutCallbacks`: `onComplete` on completion and `onFailure` on failure.
  When the shopper dismisses Drop-in, `onFailure` receives `CheckoutError.cancelledCode`. On Android,
  `CheckoutResult.sessionResult` is null for Drop-in completions.
- Added `CheckoutRedirectActivity` on Android. Declare it with an intent filter for your return URL, and
  it passes redirect returns on to payment components or to Drop-in. Both can now share one return URL
  and one checkout. Existing intent filters keep working. See `doc/RETURN_URL.md`.
- Added `CheckoutConfiguration.theme` (`CheckoutTheme` with `CheckoutColors`). `colors` applies in
  light mode and `darkColors` in dark mode. A null color keeps the native default. When `darkColors`
  is null, the colors you set in `colors` also apply in dark mode.
- Added `CheckoutConfiguration.dropIn` (`DropInConfiguration`) with `hideStoredPaymentMethods` and
  `startWithLastStoredPaymentMethod`.
- Added `CheckoutConfiguration.authentication` (`AuthenticationConfiguration`) with
  `threeDSRequestorAppURL`.
- Added the full billing address mode, `BillingAddressMode.full(supportedCountryCodes:,
  hideForCardBrands:)`. `BillingAddressMode.postalCode` takes `hideForCardBrands`.
- Added `CardConfiguration.showCardScanner`.
- Added Google Pay options: `allowedPaymentMethods` (`GooglePayAllowedPaymentMethods`, with
  `IssuerCountryCodes` and `BillingAddressParameters`), `checkoutOption`, `appearance`
  (`GooglePayButtonAppearance`), and `MerchantInfo.softwareInfo`.
- Added `ApplePayCallbacks.onSelectPaymentMethod`, which is called when the shopper selects a payment
  method in the Apple Pay sheet.
- Added `checkout.isPaymentMethodAvailable(paymentMethod)`.
- Added `CheckoutEncryptor.encryptField` to encrypt one card or bank field. `CheckoutEncryptorField`
  covers the seven fields that both native SDKs support.
- Added typed constants: `PaymentMethodTypes`, `ActionTypes`, `CheckoutResultCode`, `CardBrand`, and
  `CardFundingSource`. Payment methods are typed as `RegularPaymentMethod`, `StoredPaymentMethod`,
  `CardPaymentMethod`, and `StoredCardPaymentMethod`.
- Added `BeforeSubmitResult.proceed(...)` and `BeforeSubmitResult.abort()` factories.
- Added `CheckoutError` constants for the shared native error codes: `invalidClientKeyCode`,
  `invalidLocaleCode`, `invalidCurrencyCodeCode`, `invalidAmountValueCode`,
  `sessionSetupFailureCode`, and `httpErrorCode`.

### Removed

- **Breaking:** `AdyenCheckout.instance` is removed. Use the static members of `Checkout`, such as
  `Checkout.setup`.
- **Breaking:** `encryptBin` is removed, because the native iOS SDK does not expose BIN encryption.
- Removed `CardConfiguration.showSupportedCardBrandLogos`. The option is internal on iOS.
- Removed `ApplePayConfiguration.buttonWidth` and `buttonHeight`. They were deprecated and ignored.
  The native Apple Pay button fills the component width and has a fixed height. Wrap
  `CheckoutPaymentComponent` in a `SizedBox` to control its width.
- Removed `Checkout.id` and `Checkout.callbacks` from the public API.
- Removed `fromJson` and the `data` map from the payment methods. Payment methods have no public
  constructors, and the SDK creates them. `PaymentMethods.fromJson`, `PaymentMethods.toJson`, and
  `StoredPaymentMethod.supportedShopperInteractions` are removed too.
- Removed the payment-method callbacks from `ApplePayConfiguration` (`onSelectShippingMethod`,
  `onSelectShippingContact`, `onChangeCouponCode`, `onAuthorize`) and `CardConfiguration`
  (`onBinChange`, `onBinLookup`). Use `CheckoutCallbacks(applePay: ApplePayCallbacks(...), card:
  CardCallbacks(...))` instead.
- Removed the Advanced flow: `Checkout.setupAdvanced`, `AdvancedCheckout`,
  `AdvancedCheckoutCallbacks`, `SubmitResult` and `PaymentComponentData`. The native Android and
  iOS v6 SDKs no longer expose it publicly. Sessions and `Checkout.setupActionOnly` remain.
  The example app's card bottom sheet now uses Sessions.
- Removed `MerchantInfo.merchantId` from the Google Pay configuration. The native Android SDK
  removed it because Google Pay does not use it.
- Removed `CardConfiguration.installmentConfiguration`, `InstallmentConfiguration`,
  `InstallmentOptions`, `DefaultInstallmentOptions` and `CardBasedInstallmentOptions`. The native SDKs
  ignore them for sessions. Set `installmentOptions` in the `/sessions` request instead.

### Changed

- **Breaking:** the entry point is the static `Checkout` class. `Checkout.setup` returns a `Checkout`
  (it was `SessionCheckout`). `SessionCheckoutCallbacks` is now `CheckoutCallbacks`,
  `SessionCheckoutResult` is now `CheckoutResult`, and the `CheckoutFlow` base class is removed.
  `Checkout.setLogLevel(CheckoutLogLevel)` replaces `enableConsoleLogging`.
- **Breaking:** `Checkout.setupActionOnly(configuration:, callbacks:)` returns an `ActionOnlyCheckout`.
  Call `handle(action)`. Results and errors arrive through `ActionOnlyCheckoutCallbacks`, not a
  returned future.
- **Breaking:** `checkout.paymentMethods` is a `PaymentMethods` object with `regular` and `stored`
  lists. It replaces the `paymentMethods` and `storedPaymentMethods` lists.
- **Breaking:** `PaymentMethod` is abstract, with `id`, `type`, and `name`. `type` stays a `String`,
  and `PaymentMethodTypes` lists the known values.
- **Breaking:** `resultCode` is a `CheckoutResultCode`, not a `String`, on `CheckoutResult` and
  `AdvancedCheckoutResult`. `CheckoutResult` has `sessionId` and a nullable `sessionResult`, and
  `sessionData` is removed.
- **Breaking:** `cardConfiguration`, `googlePayConfiguration`, and `applePayConfiguration` are renamed
  to `card`, `googlePay`, and `applePay`.
- **Breaking:** `FieldVisibility` is renamed `CheckoutFieldVisibility`. `AnalyticsConfiguration(enabled:)`
  is renamed `AnalyticsConfiguration(isEnabled:)`.
- **Breaking:** `BillingAddressMode` is a sealed class with factories. Replace `BillingAddressMode.none`
  with `BillingAddressMode.none()`, and use `BillingAddressMode.postalCode()` or
  `BillingAddressMode.full()` for the other modes.
- **Breaking:** `CardConfiguration.supportedCardBrands` is a `List<CardBrand>?`, not a `List<String>?`.
- **Breaking:** `UnencryptedCard` is replaced by `CheckoutCard` (`cardNumber` is now `number`, and
  `cvc` is now `securityCode`). `EncryptedCard` is now `CheckoutEncryptedCard`. Use
  `CheckoutEncryptor.encryptCard` instead of `Checkout.encryptCard`.
- **Breaking:** the card validators are static classes: `CardNumberValidator.isValid`,
  `CardExpiryDateValidator.isValid`, and `CardSecurityCodeValidator.isValid`. The last one takes a
  `CardBrand?`.
- **Breaking:** `CheckoutError.cancellationCode` is renamed `cancelledCode`.
- **Breaking:** Google Pay: `emailRequired`, `existingPaymentMethodRequired`, and
  `shippingAddressRequired` are renamed `isEmailRequired`, `isExistingPaymentMethodRequired`, and
  `isShippingAddressRequired`. `GooglePayConfiguration.countryCode` is required.
- **Breaking:** Apple Pay: `buttonStyle: ApplePayButtonStyle(theme, type, cornerRadius)` is replaced by
  `buttonAppearance: ApplePayButtonAppearance(buttonType, buttonStyle, cornerRadius)`. The former
  `ApplePayButtonTheme` is now `ApplePayButtonStyle`.
- Card encryption on both platforms uses `CheckoutEncryptor`, which does not validate the card before
  encrypting. Encryption failures throw `CheckoutEncryptorError` instead of `CheckoutError`.
- **Breaking (iOS):** the plugin is integrated with Swift Package Manager only. CocoaPods is no
  longer supported; the podspec, the example `Podfile` and the CocoaPods CI steps are removed.
  Use `adyen_checkout` 1.15.0 as the last version for CocoaPods.
- **Breaking:** the minimum supported Flutter version is raised from 3.24.0 to 3.27.0, and the
  minimum Dart SDK from 3.5.0 to 3.6.0 (the Dart version bundled with Flutter 3.27).
- On Android: Kotlin is raised from 2.1.0 to 2.3.21. If your app uses the Kotlin DSL, replace
  `android.kotlinOptions` with `kotlin.compilerOptions` in your build file.
- Direct/no-input payment methods (iDEAL, PayPal, Klarna, Pay by Bank, TWINT, stored methods) now
  rely on the submit button rendered inside the native component on Android and iOS.
  `CheckoutPaymentComponent` no longer requires a `CheckoutController` for these methods and no
  longer collapses them to zero height. A `CheckoutController` is only required when
  `CheckoutConfiguration.showSubmitButton` is `false` (merchant-provided submit button).
- `CheckoutPaymentComponent` now starts non-input payment methods at a button-sized viewport
  height instead of the generic tall placeholder, removing the visible viewport jump for
  instant payment methods. Unknown interactive methods grow from the small default rather
  than collapsing from a large one.
- Updated the native Android and iOS SDKs from `6.0.0-alpha.1` to
  [`6.0.0-alpha.2` (Android)](https://github.com/Adyen/adyen-android/releases/tag/6.0.0-alpha.2) and
  [`6.0.0-alpha.2` (iOS)](https://github.com/Adyen/adyen-ios/releases/tag/6.0.0-alpha.2).
- **Breaking (Android):** the minimum supported Android version is raised to 7.0 (API level 24).
- On iOS: the card number field shows a card scanner button by default. Add
  `NSCameraUsageDescription` to your app's `Info.plist`; iOS terminates the app if the scanner opens
  without it.
- `CheckoutConfiguration.amount` and `CheckoutConfiguration.countryCode` are removed. The amount was
  ignored on Android (the native SDK removed it) and only used for Apple Pay on iOS. They now live
  on the payment methods that need them: `ApplePayConfiguration.amount`/`countryCode` and
  `GooglePayConfiguration.countryCode` (all required).
- `CheckoutPaymentComponent` now recreates the native component when the payment method,
  checkout or controller passed to it changes.
- Apple Pay on iOS now renders the native SDK's Apple Pay button inline, like every other payment
  method. `ApplePayButtonAppearance` is applied to that button.

### Improved

- On Android: You can now use Hybrid Composition++ (HCPP) for smoother interactions with the native
  components. This is optional and requires Flutter 3.44 or later. See the [README](README.md).

### Fixed

- On iOS: `ApplePayContact.addressLines` in the Apple Pay callbacks now has one entry for each street
  line. Previously, a street with several lines arrived as one entry.
- On iOS: Apple Pay shipping method amounts are now correct for currencies that do not have two
  decimals, such as JPY and KWD.
- `CardConfiguration.socialSecurityNumberVisibility` was ignored on iOS. It is applied now.
- A session completion without a session result was reported as a failure. It is delivered to
  `onComplete` with `CheckoutResult.sessionResult` set to null.
- Card `onBinChange` and `onBinLookup` callbacks are now delivered on Android (the events were
  previously dropped on the Dart side) and are implemented on iOS.
- Tapping Apple Pay on iOS no longer opens an intermediate screen with a second Apple Pay button.
- `ApplePayButtonStyle.automatic` is now honoured on iOS.
- The native payment component is now released together with its widget on Android.
- The component height now follows native content changes, such as card validation errors.

## 2.0.0-alpha.1

### New

- Added public v6-aligned Sessions, Advanced, and one-shot action Checkout APIs.
- Added typed payment-method, action, callback payload, result, and error models.
- Added the generic `CheckoutPaymentComponent` and optional `CheckoutController`.
- Added direct-method coverage for iDEAL, PayPal, Klarna, Pay by Bank, and TWINT through the generic component/controller API.
- Added public card, Google Pay, and Apple Pay configuration subsets supported by native alpha.1 APIs.

### Changed

- Migrated Android and iOS dependencies to `6.0.0-alpha.1` and Swift Package Manager on iOS.
- Card validation now returns `bool`; expiry validation requires `MM` and `YY`.
- Completion and failure callbacks are owned by the checkout flow, not individual components.
- Fixed the Android example return URL host to match its application ID.
- Browser cancellation failures are now visible in the single-component example screens.

### Removed

- Drop-in, the separate v1 Instant API, partial-payment/order, and legacy action-component APIs.
- `Checkout.getReturnUrl()` and all generated Pigeon types from the public barrel.

## 1.16.0

### Breaking changes

- On iOS: You must use Swift Package Manager to add the package to your app. Do not use CocoaPods,
  because it is no longer supported.
- You must use the following versions or later:
  - Flutter: 3.27.0. Previously, the earliest supported version was 3.16.0.
  - Dart SDK: 3.6.0, which is the version bundled with Flutter 3.27. Previously, the earliest
    supported version was 3.2.0.

### New

- For payment methods with a disclaimer that the `/paymentMethods` response returns:
  - With Drop-in: The payment method list now shows the disclaimer.
  - With Components: You can now show the disclaimer in your own payment method list.

### Improved

- For Android with the Sessions flow: When the configuration is not valid, for example because of a
  client key that is not valid, `AdyenCheckout.session.create` now completes with a
  `PlatformException` that you can catch.
- For the Google Pay Component on Android with the Advanced flow: When the shopper selects the
  Google Pay button, the Component now uses the latest `GooglePayComponentConfiguration`.
  Previously, it kept the configuration from initialization.

### Changed

- Dependency versions:

  | Dependency | Version |
  |------------|---------|
  | [Android Drop-in/Components](https://docs.adyen.com/online-payments/release-notes/?title%5B0%5D=Android+Components%2FDrop-in&version%5B0%5D=5.23.0) | 5.22.0 -> **5.23.0** |
  | [iOS Drop-in/Components](https://docs.adyen.com/online-payments/release-notes/?title%5B0%5D=iOS+Components%2FDrop-in&version%5B0%5D=5.28.0) | 5.27.0 -> **5.28.0** |

## 1.15.1

### Changed

- On Android: Release builds now fail when the app uses Adyen 3DS2 SDK 2.2.28 with an R8 version
  older than 9.4.18, because this combination breaks 3D Secure 2 payments in optimized builds.
  Upgrade to AGP 9.4.1 or later, or pin R8 9.4.18 or later with AGP 8. To log a warning
  instead of failing the build, add `adyen.failOnAffectedR8=false` to `android/gradle.properties`.
  To skip the check, add `adyen.skipR8Check=true`.

## 1.15.0

### Improved

- On Android: Android Gradle Plugin (AGP) 9 is supported with built-in Kotlin disabled (requires
  Flutter 3.44 or later).
  See the [README](https://github.com/Adyen/adyen-flutter/blob/main/README.md#android) for the
  required `gradle.properties` flags.

### Changed

- On Android: Kotlin 2.3.21 matches the version
  that [Android Drop-in/Components v5.22.0](https://docs.adyen.com/online-payments/release-notes/?title%5B0%5D=Android+Components%2FDrop-in&version%5B0%5D=5.22.0)
  uses. Android Gradle Plugin (AGP) 8.13.2 includes the versions of D8 and R8 that can process Kotlin
  2.3 class files. If your app uses the Kotlin DSL, you must also replace `android.kotlinOptions`
  with `kotlin.compilerOptions` in your build file.

- Dependency versions:
  | Name | Version |
  |---------------------------------------------------------------------------------------------------------------------------------------------------------------------------|---------|
  | [Android Drop-in/Components](https://docs.adyen.com/online-payments/release-notes/?title%5B0%5D=Android+Components%2FDrop-in&version%5B0%5D=5.22.0) | 5.20.0 -> **5.22.0** |
  | [iOS Drop-in/Components](https://docs.adyen.com/online-payments/release-notes/?title%5B0%5D=iOS+Components%2FDrop-in&version%5B0%5D=5.27.0) | 5.26.0 -> **5.27.0** |
  | [Kotlin](https://github.com/JetBrains/kotlin/releases/tag/v2.3.21) | 2.0.20 -> **2.3.21** |
  | [Android Gradle Plugin](https://developer.android.com/build/releases/gradle-plugin) | **8.13.2** |
  | [Gradle](https://docs.gradle.org/current/userguide/compatibility.html) | **8.13** |

## 1.14.0

### Fixed

- For the Apple Pay Component on iOS with the Advanced flow: `onSubmit` and `onPaymentResult` now
  always use the current `AdvancedCheckout` instance set on the Component. Previously, after
  rerendering the Component, it could still refer to an earlier `AdvancedCheckout` instance.

### Improved

- On iOS: Improved
  the [layout of Drop-in and Components for iPhone Duo](https://github.com/Adyen/adyen-ios/pull/2752).

### Changed

- Dependency versions:
  | Name | Version |
  |---------------------------------------------------------------------------------------------------------------------------------------------------------------------------|---------|
  | [iOS Drop-in/Components](https://docs.adyen.com/online-payments/release-notes/?title%5B0%5D=iOS+Components%2FDrop-in&version%5B0%5D=5.26.0) | 5.25.1 -> **5.26.0** |

## 1.13.0

### Improved

- On iOS: For improved accessibility, Drop-in now appears in a dedicated window on top of your app
  content instead of using `FlutterViewController`. The behavior of appearing on top of your app
  remains unchanged. For shoppers that use Full Keyboard Access, the focus now stays inside the
  native payment interface.

- **(Internal change)** For Drop-in on iOS: The internal delegates are now simpler to maintain:
  - Stored payment method deletion uses a single delegate instead of duplicated delegates.
  - The delegate implementations are in separate files.

### Changed

- On Android: The default `AdyenCheckout` theme now inherits directly from the `Adyen` theme,
  instead of from the generic `AppTheme` style. Android merges resources from every dependency, so
  an `AppTheme` style from an unrelated dependency could replace the Adyen theme and stop the
  payment form from rendering. If you customize Drop-in through `AppTheme`, you
  must [move those attributes to an
  `AdyenCheckout` style in your app resources](https://github.com/Adyen/adyen-flutter/blob/main/doc/CUSTOMIZATION.md).

## 1.12.0

### Improved

- For Card Component on Android: the configured `countryCode` is now applied as the
  default country for full-address forms.
- For Apple Pay and Google Pay Components: reduced unnecessary re-rendering on widget rebuilds by
  caching the availability result.

### Changed

- iOS: [The minimum version](https://docs.adyen.com/online-payments/upgrade-your-integration#ios)
  has increased 12.0 to **13.0**. This aligns with Flutter's own minimum iOS requirement.
- Android: [The minimum  API level (
  `minSdkVersion`)](https://docs.adyen.com/online-payments/upgrade-your-integration#android) has
  increased from 21 to **23**. This aligns with the latest [
  `pay` package](https://pub.dev/packages/pay) requirements.
- Dependency versions:
  | Name | Version |
  |---------------------------------------------------------------------------------------------------------------------------------------------------------------------------|---------|
  | [pay](https://pub.dev/packages/pay) | 3.2.1 -> **3.3.0** |
  | [Android Drop-in/Components](https://docs.adyen.com/online-payments/release-notes/?title%5B0%5D=Android+Components%2FDrop-in&version%5B0%5D=5.20.0) | 5.19.0 -> **5.20.0** |

## 1.11.0

### New

- Apple Pay Component on iOS now supports coupon code configuration, dynamic
  sheet updates for shipping contact, shipping method and coupon code changes as well as
  authorization validation.

### Changed

- For Google Pay: moved from the deprecated `onActivityResult` flow to the internal flow, so the
  plugin no longer needs the `onActivityResult` listener on the host activity.
- iOS example app: Now using a `UISceneDelegate` for returnUrl handling.
- Dependency versions:
  | Name | Version |
  |---------------------------------------------------------------------------------------------------------------------------------------------------------------------------|---------|
  | [Android Drop-in/Components](https://docs.adyen.com/online-payments/release-notes/?title%5B0%5D=Android+Components%2FDrop-in&version%5B0%5D=5.19.0) | 5.18.0 -> **5.19.0** |
  | [iOS Drop-in/Components](https://docs.adyen.com/online-payments/release-notes/?title%5B0%5D=iOS+Components%2FDrop-in&version%5B0%5D=5.25.1) | 5.25.0 -> **5.25.1** |

## 1.10.0

### New

- For Drop-in: you can now hide previously stored payment methods from the payment method list. Set
  `showStoredPaymentMethods` to **false** in `StoredPaymentMethodConfiguration`. The default is 
  **true**.
- For standalone action handling: `ActionComponentConfiguration` now supports
  `ThreeDS2Configuration`, so you can set the `requestorAppURL` and customize the 3D Secure 2 UI.

### Changed

- Dependency versions:
  | Name | Version |
  |---------------------------------------------------------------------------------------------------------------------------------------------------------------------------|---------|
  | [Android Drop-in/Components](https://docs.adyen.com/online-payments/release-notes/?title%5B0%5D=Android+Components%2FDrop-in&version%5B0%5D=5.18.0) | 5.17.0 -> **5.18.0** |
  | [iOS Drop-in/Components](https://docs.adyen.com/online-payments/release-notes/?title%5B0%5D=iOS+Components%2FDrop-in&version%5B0%5D=5.24.0) | 5.23.1 -> **5.24.0** |

## 1.9.0

### New

- For the 3D Secure 2: you can now customize the user interface using `Adyen3DSTheme`. This includes
  support for `fromThemeData()`, which enables you use the styling from your application's existing
  theme.
- Supported payment method: BLIK. Payment
  method [type](https://docs.adyen.com/payment-methods/payment-method-types): **blik**. The shopper
  pays using a 6-digit code generated in their banking app.
- For card payments: you can now offer shoppers the option to pay in installments.
  - Sessions flow: use the [
    `installmentOptions`](https://docs.adyen.com/api-explorer/Checkout/latest/post/sessions#request-installmentOptions)
    parameter.
  - Advanced flow: use the new [
    `installmentConfiguration`](https://github.com/Adyen/adyen-flutter/blob/c49cf217c3270ff56d034dc16970a25e6993c098/example/lib/repositories/adyen_card_component_repository.dart#L39)
    property.

### Improved

- The internal component architecture now uses a shared layer. This improves maintainability and
  makes it easier to extend components that are based
  on [platform views](https://github.com/flutter/flutter/tree/master/examples/platform_view).
- For the Card Component: the implementation is now simplified and complies with the updated
  component architecture.

### Changed

- Dependency versions:
  | Name | Version |
  |---------------------------------------------------------------------------------------------------------------------------------------------------------------------------|---------|
  | [Android Drop-in/Components](https://docs.adyen.com/online-payments/release-notes/?title%5B0%5D=Android+Components%2FDrop-in&version%5B0%5D=5.17.0) | 5.16.0 -> **5.17.0** |
  | [iOS Drop-in/Components](https://docs.adyen.com/online-payments/release-notes/?title%5B0%5D=iOS+Components%2FDrop-in&version%5B0%5D=5.23.1) | 5.22.2 -> **5.23.1** |

## 1.8.1

### Fixed

- **HUF Currency Formatting:** Fixed an issue where Hungarian Forint (HUF) amounts were incorrectly
  formatted on iOS 26.4 Beta. The iOS beta changed the minor digits for HUF from 2 to 0 in this
  beta, which conflicted with the Adyen backend expectation of 2 decimal places. The SDK now
  explicitly overrides HUF to use 2 minor units, ensuring consistent amount formatting across all
  iOS versions.

### Changed

- Dependency versions:
  | Name | Version |
  |---------------------------------------------------------------------------------------------------------------------------------------------------------------------------|---------|
  | [iOS Drop-in/Components](https://docs.adyen.com/online-payments/release-notes/?title%5B0%5D=iOS+Components%2FDrop-in#releaseNote=2026-02-23-ios-componentsdrop-in-5.22.2) |  5.22.2 |

## 1.8.0

### New

- TWINT is now supported in Drop-in and as a redirect instant component. Payment
  method [type](https://docs.adyen.com/payment-methods/payment-method-types): **twint**.
- For card payments with Drop-in and Component, you can now configure a `requestorAppURL` in your
  `ThreeDS2Configuration`.
- The `data` object in the onSubmit callback now includes an `sdkData` parameter. For Advanced flow,
  we recommend that you include this parameter in your /payments request.`

## Improved

- For Drop-in on iOS, the payment amount you specified in your `/sessions` request is used to show
  the amount at checkout.
- Updated Gradle and AGP to v8.13.

### Changed

- Dependency versions:
  | Name | Version |
  |---------------------------------------------------------------------------------------------------------------------------------------------------------------------------|---------|
  | [iOS Drop-in/Components](https://docs.adyen.com/online-payments/release-notes/?title%5B0%5D=iOS+Components%2FDrop-in#releaseNote=2025-12-18-ios-componentsdrop-in-5.22.1) |  5.22.1 |
  | [Android Drop-in/Components](https://docs.adyen.com/online-payments/release-notes/#releaseNote=2025-12-19-android-componentsdrop-in-5.16.0)                               |  5.16.0 |
  | [Android Gradle Plugin](https://developer.android.com/build/releases/gradle-plugin)                                                                                       |  8.13.2 |

## 1.7.0

### New

- Pay by Bank is now supported as an Instant Component. Payment
  method [type](https://docs.adyen.com/payment-methods/payment-method-types): **paybybank**.
- Support for Swift Package Manager (SPM).  
  When migrating an existing project to Swift Package Manager (SPM), you must manually import
  modules in your `AppDelegate.swift`:
    * `import AdyenActions`
    * If you apply custom styling to Drop-in, you must also include `import AdyenDropIn`.

### Improved

- For Apple Pay Component: the instantiation of the widget is now more efficient.
- For the Instant Component: streamlined the implementation for Android by removing redundant code.
- For Components in general: the communication of platformView height now includes a type
  specification.

### Changed

- Dependency versions:
  | Name | Version |
  |---------------------------------------------------------------------------------------------------------------------------------------------------------------------------|---------|
  | [iOS Drop-in/Components](https://docs.adyen.com/online-payments/release-notes/?title%5B0%5D=iOS+Components%2FDrop-in#releaseNote=2025-11-04-ios-componentsdrop-in-5.21.0) |  5.21.0 |

## 1.6.0

### Improved

- Improved initialization of Google Pay Component.
- For the Apple Pay Component:
    - Now uses PassKit for its availability check instead of a temporary native Adyen Apple Pay
      Component.
    - Billing contact fields are now correctly mapped.
- On iOS with the Advanced flow: when an error occurs during a card payment, the loading spinner now
  stops automatically.

### Changed

- Dependency versions:
  | Name                                                                                                                                                                      | Version |
  |---------------------------------------------------------------------------------------------------------------------------------------------------------------------------|---------|
  | [Android Drop-in/Components](https://docs.adyen.com/online-payments/release-notes/#releaseNote=2025-08-19-android-componentsdrop-in-5.14.0)                               | 5.14.0  |
  | [iOS Drop-in/Components](https://docs.adyen.com/online-payments/release-notes/?title%5B0%5D=iOS+Components%2FDrop-in#releaseNote=2025-08-27-ios-componentsdrop-in-5.20.0) | 5.20.0  |

## 1.5.1

### New

- Android Components/Drop-in
  version: [5.13.0](https://docs.adyen.com/online-payments/release-notes/#releaseNote=2025-07-03-android-componentsdrop-in-5.13.0).

### Fixed

- For card payments on Android, the expiry date field now works correctly when the shopper leaves
  the app, and resumes it from the background. This fixes the known issue in v1.5.0.

## 1.5.0

### New

- Android Components/Drop-in
  version: [5.12.0](https://docs.adyen.com/online-payments/release-notes/#releaseNote=2025-06-06-android-componentsdrop-in-5.12.0).
- iOS Components/Drop-in
  version: [5.19.1](https://docs.adyen.com/online-payments/release-notes/?title%5B0%5D=iOS+Components%2FDrop-in#releaseNote=2025-06-06-ios-componentsdrop-in-5.19.0)

### Improved

- Improved how the Apple pay bottom sheet closes when dismissing Drop-in.
- When the shopper enters the details for a co-badged card, the available brand options are now
  shown in a separate section in the payment form.

### Warning

For Android: We've identified an issue where the expiry date input field for card payment in Drop-in
and Component functions incorrectly when the app is resumed from the background. This has been
fixed in v1.5.1.

## 1.4.0

### New

- For Sessions and Advanced flows, added methods to dismiss Drop-in.
- For the card component and cards within Drop-in, added support for BIN lookup callbacks that will
  be called when the shopper enters their card details.
- Added a custom card Flutter widget to the example app using CSE and card validators.
- Android Components/Drop-in
  version: [5.10.0](https://docs.adyen.com/online-payments/release-notes/?title%5B0%5D=Android+Components%2FDrop-in#releaseNote=2025-04-07-android-componentsdrop-in-5.10.0).
- iOS Components/Drop-in
  version: [5.17.0](https://docs.adyen.com/online-payments/release-notes/?title%5B0%5D=iOS+Components%2FDrop-in#releaseNote=2025-04-08-ios-componentsdrop-in-5.17.0)

### Changed

- Minimum SDK version:
  Flutter [3.16.0](https://docs.flutter.dev/release/release-notes/release-notes-3.16.0)
  /Dart 3.2

### Improved

- For native 3D Secure 2, when a shopper cancels the payment during the payment flow, the
  `onAdditionalDetails` callback is now triggered. The payment flow no longer ends with
  CANCELLED_BY_USER. The `onAdditionalDetails` returns the details of the cancelled transaction.

## 1.3.0

### New

- For custom card with API only integration: added validators for the following.
    - Card number.
    - Card expiry date.
    - Card security code.

- iOS Components/Drop-in
  version: [5.15.0](https://docs.adyen.com/online-payments/release-notes/?title%5B0%5D=iOS+Components%2FDrop-in#releaseNote=2025-01-07-ios-componentsdrop-in-5.15.0).

### Improved

- For card component, on Android 8 (API level 26) or earlier, the pay button no longer has
  ripple animations to prevent an animation crash.

## 1.2.0

### New

- iDEAL is now available through the Instant Component.
- For Google Pay Component on Advanced flow, added loading bottom sheet.
- The `paymentSessionFinished` payment result now contains `sessionResult`.
- You can now also make partial payments in Drop-in if your integration uses the Advanced flow.
- iOS Components/Drop-in
  version: [5.14.0](https://docs.adyen.com/online-payments/release-notes/?title%5B0%5D=iOS+Components%2FDrop-in#releaseNote=2024-12-03-ios-componentsdrop-in-5.14.0).
- Android Components/Drop-in
  version: [5.8.0](https://docs.adyen.com/online-payments/release-notes/?title%5B0%5D=Android+Components%2FDrop-in#releaseNote=2024-12-06-android-componentsdrop-in-5.8.0).
  Gradle v8 is now mandatory.

### Improved

- For card component, improved the dynamic viewport.

### Removed

- Removed the alert message that appeared when deleting a stored payment method fails.

## 1.1.0

* Added support for renaming payment methods in Drop-in.
* 3DS2 cancellations are now resolved as a PaymentCancelledByUser payment result.
* Improved configuration parsing for Google Pay component.
* Improved instantiation of Apple Pay component.

## 1.0.2

* Improved card component for large font and display sizes.
* Improved component bottom sheet behavior on Android.
* Migrated Android example to use Flutter Gradle plugins through the Plugin DSL.
* Updated iOS SDK to v5.11.0.

## 1.0.1

* Fixed resolving of view references for Android when using Flutter with Gradle's Plugin DSL.
* Excluded default androidx.lifecycle dependencies of the Android SDK to enable AGP 7 compatibility.
* Updated project readme.

## 1.0.0

* ⚠ **Breaking Change**: Cash app pay configuration now uses named parameters.
* ⚠ **Breaking Change**: Styling for iOS is now simplified by exposing AdyenAppearance for setting
  the style directly.
* Added standalone action handling for the API only integration flow.
* Improved rendering of components.
* The amount inside the different payment method configurations is now optional. Only for Apple Pay
  in combination with the advanced flow, the amount is still required.
* Added support for the iDEAL redirect flow.
* Updated iOS SDK to v5.9.0.
* Updated Android SDK to v5.6.0 and moved to Gradle v8.

## 0.1.0

* ⚠ **Breaking Change**: Changed ResultCode into an enum. Please adjust your usage of the
  PaymentResult (PaymentSessionFinished or PaymentAdvancedFinished).
* ⚠ **Breaking Change**: Changed the payment methods type from String to Map<String, dynamic> to
  support JSON data directly.
* ⚠ **Breaking Change**: Updated AdvancedCheckout class and removed deprecated implementation.
* Updated iOS SDK to v5.8.0.
* Updated Android SDK to v5.4.0.
* Added support for customizing Drop-in and Card Component.
* Added option to adjust Drop-in preselected payment method title.
* Added support for Instant Component.
* Added support for Client-Side Encryption (CSE).

## 0.0.3

* ⚠ Introduced the AdvancedCheckoutPreview as a replacement for the AdvancedCheckout. Please
  consider using it as we plan to replace the deprecated AdvancedCheckout in the first beta
  release.
* Added Google Pay Component.
* Added Apple Pay Component.
* Added support for optional configuration for Apple Pay and Google Pay (Drop-in and Components).
* Updated minimum supported SDK version to Flutter 3.10.6/Dart 3.0.6.

## 0.0.2

* Improved error handling by dismissing Drop-in in case an Apple Pay transaction fails.
* Updated iOS SDK to v5.6.0.
* Updated Android SDK to v5.2.0.
* Updated API integration of example app to v71.

## 0.0.1

* Initial alpha release containing following features:
    * Drop-in with session flow and advanced flow.
    * Card-component with session flow and advanced flow. 
