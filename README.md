![Flutter](https://github.com/Adyen/adyen-flutter/assets/13377878/66a9fab8-dba0-426f-acd4-ab0bfd469d20)

# Adyen Flutter

[![Pub Package](https://img.shields.io/pub/v/adyen_checkout.svg)](https://pub.dev/packages/adyen_checkout)
[![Adyen iOS](https://img.shields.io/badge/ios-v5.28.0-brightgreen.svg)](https://github.com/Adyen/adyen-ios/releases/tag/5.28.0)
[![Adyen Android](https://img.shields.io/badge/android-v5.23.0-brightgreen.svg)](https://github.com/Adyen/adyen-android/releases/tag/5.23.0)

The Adyen Flutter package provides you with the building blocks to create a checkout experience for
your shoppers, allowing them to pay using the payment method of their choice. This is
an [overview](https://docs.adyen.com/payment-methods/) of the payment methods that you can add to
your online payments integration.

You can integrate with the following:

* **Drop-in**: an out-of-the-box Flutter wrapper for native iOS and Android Drop-in that includes
  all available payment methods for your shoppers to choose.
* **Components**: Flutter widgets for native iOS and Android Adyen Components. You use one Component
  for each payment method. We currently offer the following Components:
    - Card Component: allows shoppers to pay with card. Stored cards are also supported.
    - BLIK Component: renders native BLIK code input for shoppers in Poland.
    - Google Pay Component: renders a Google Pay button.
    - Apple Pay Component: renders an Apple Pay button.
    - Instant Component: supports payment methods that do not require additional input fields, like
      PayPal, Klarna and many more.
* **API only**: Build your own UI for the card payment form, collect the shopper's card details, and
  then use the package to validate and encrypt the card data in your app.

|                                                                iOS                                                                 |                                                              Android                                                               |
|:----------------------------------------------------------------------------------------------------------------------------------:|:----------------------------------------------------------------------------------------------------------------------------------:|
| <img align="top" src="https://github.com/Adyen/adyen-flutter/assets/13377878/4a1d623b-5f82-49f1-b18d-84a7b2c06d63" height="600" /> | <img align="top" src="https://github.com/Adyen/adyen-flutter/assets/13377878/0bce3d67-8d33-4ecc-a6e2-6e409d1ac876" height="600" /> |

## Contributing

Follow our [guidelines](https://github.com/Adyen/.github/blob/main/CONTRIBUTING.md) to provide
feedback and contribute the following to this repository:

* New features and functionality
* Bug fixes and resolved issues
* General improvements

We merge each pull request into the `main` branch. We aim to keep it in good shape so that we can
release a new version when we need to.

## Before you begin

1. [Get an Adyen test account](https://www.adyen.com/signup).
2. [Get your Client key](https://docs.adyen.com/development-resources/client-side-authentication#get-your-client-key).
   Required for Drop-in/Components to communicate with the Adyen API.
3. [Get your API key](https://docs.adyen.com/development-resources/how-to-get-the-api-key). Required
   to make requests from your server to the Adyen API.
4. [Set up your webhooks](https://docs.adyen.com/development-resources/webhooks/) to get the payment
   outcome.

## Requirements:

* [Checkout API v71](https://docs.adyen.com/api-explorer/Checkout/71/overview) or later.
* Get familiar with defining the right [returnUrl](/doc/RETURN_URL.md).

#### Android

* [Android 6.0](https://www.android.com/versions/marshmallow-6-0/) (API 23) or later.
* Android `compileSdk` 36 or later.
* [Kotlin 2.3.21](https://kotlinlang.org/docs/releases.html) or later.
* For Kotlin DSL builds, migrate legacy `android.kotlinOptions` to
  [`kotlin.compilerOptions`](https://kotlinlang.org/docs/gradle-compiler-options.html).
* [AGP 9.4.1](https://developer.android.com/build/releases/gradle-plugin) or later with Gradle
  9.6.0 or later. Older versions can bundle an R8 version that breaks native 3D
  Secure 2 payments in release builds with optimization enabled.
* AGP 9 is supported with built-in Kotlin disabled (requires Flutter 3.44 or later). Built-in Kotlin
  is not supported yet. Make sure your `android/gradle.properties` contains the following flags.
  Flutter adds them automatically when creating or migrating a project. See
  the [example app](example/android/gradle.properties).
  ```properties
  android.builtInKotlin=false
  android.newDsl=false
  ```
* With AGP 8, pin R8 9.4.18 or later to support native 3D Secure 2
  payments in release builds with optimization enabled. Add the following to your
  `android/settings.gradle`, after the `pluginManagement` block:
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
* Requires the usage of a `FlutterFragmentActivity` instead of the default `FlutterActivity` in the
  MainActivity of
  your [native Android](https://github.com/Adyen/adyen-flutter/blob/main/example/android/app/src/main/kotlin/com/adyen/checkout/flutter/example/MainActivity.kt)
  layer.
* Standalone Components require the Android `NormalTheme` to inherit from a
  `Theme.MaterialComponents` theme. See [Android UI customization](doc/CUSTOMIZATION.md#android)
  and the example [day](https://github.com/Adyen/adyen-flutter/blob/main/example/android/app/src/main/res/values/styles.xml#L15-L23)
  and [night](https://github.com/Adyen/adyen-flutter/blob/main/example/android/app/src/main/res/values-night/styles.xml#L15-L17)
  theme configurations.

**Optional: Improve Android Component UX**

On Flutter 3.44 or later, you can make interactions with Android Components smoother by enabling
[Hybrid Composition++ (HCPP)](https://docs.flutter.dev/platform-integration/android/platform-views).
Add the following inside `<application>` in `android/app/src/main/AndroidManifest.xml`:

```xml
<meta-data
    android:name="io.flutter.embedding.android.EnableHcpp"
    android:value="true" />
```

Flutter uses HCPP on supported Android 14 (API 34) or later devices running Impeller with
Vulkan. Other devices keep the existing rendering path. This setting applies to all Android
platform views in your app, so test them before release.

#### iOS

* [iOS 13](https://support.apple.com/en-us/118392) or later.
* Swift Package Manager only, CocoaPods is no longer supported.
  Use [adyen_checkout 1.15.0](https://pub.dev/packages/adyen_checkout/versions/1.15.0) as the last version for CocoaPods.
* Add the return URL handler to your AppDelegate in
  your [native iOS](https://github.com/Adyen/adyen-flutter/blob/main/example/ios/Runner/AppDelegate.swift#L19)
  layer.
* Add a
  custom [URL scheme](https://developer.apple.com/documentation/xcode/defining-a-custom-url-scheme-for-your-app)
  that matches the returnUrl you use.

> [!IMPORTANT]
> For the standalone Component integration, we recommend using Flutter v3.29.2 or higher. Due
> to [this](https://github.com/flutter/flutter/issues/160854)
> Flutter issue, some Android 10 devices might experience a degraded performance when using a lower
> Flutter version.

## Integration

Depending on the [server-side flow](https://docs.adyen.com/online-payments/build-your-integration/)
you use, please follow the corresponding integration guide in our documentation.

### Sessions flow

* [Drop-in integration guide with Sessions flow](https://docs.adyen.com/online-payments/build-your-integration/sessions-flow/?platform=Flutter&integration=Drop-in)
* [Components integration guide with Sessions flow](https://docs.adyen.com/online-payments/build-your-integration/sessions-flow/?platform=Flutter&integration=Components)

### Advanced flow

* [Drop-in integration guide with Advanced flow](https://docs.adyen.com/online-payments/build-your-integration/advanced-flow/?platform=Flutter&integration=Drop-in)
* [Components integration guide with Advanced flow](https://docs.adyen.com/online-payments/build-your-integration/advanced-flow/?platform=Flutter&integration=Components)

### API only

* [API only integration guide](https://docs.adyen.com/payment-methods/cards/custom-card-integration/?tab=flutter_5)

## Customization & Localization

You can customize the styling of the user interface and change the wording if required. Follow the
guides for each platform:

* [UI customization](/doc/CUSTOMIZATION.md)
* [Custom pay button](/doc/CUSTOM_PAY_BUTTON.md)
* [Localization](/doc/LOCALIZATION.md)

## Support

If you have a feature request, or spotted a bug or a technical problem, feel free to create a GitHub
issue. For other questions, please contact our Support Team
via [Customer Area](https://ca-live.adyen.com/ca/ca/contactUs/support.shtml) or via email:
support@adyen.com

## See also

* [Adyen Checkout API](https://docs.adyen.com/api-explorer/Checkout/latest/overview)
* [Adyen online payments documentation](https://docs.adyen.com/online-payments/)

## License

MIT license. For more information, see the LICENSE file.
