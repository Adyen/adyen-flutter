# Return URL handling

The `returnUrl` belongs in the `/sessions` or `/payments` request sent by your backend. Configure a
unique URL scheme in the host application and pass the same URL to Adyen.

Flutter 2.0 does not generate return URLs. It forwards incoming native returns to the v6 Checkout
flow. The example app forwards iOS URLs from both `AppDelegate` and `SceneDelegate`:

```swift
Checkout.handleReturn(url: url)
```

Drop-in and components can share one return URL on iOS.

## Android

The host activity must inherit from `FlutterFragmentActivity`.

Declare `CheckoutRedirectActivity` in your `AndroidManifest.xml` with an intent filter for your return
URL:

```xml
<activity
    android:name="com.adyen.checkout.flutter.CheckoutRedirectActivity"
    android:exported="true">
    <intent-filter>
        <action android:name="android.intent.action.VIEW" />

        <category android:name="android.intent.category.DEFAULT" />
        <category android:name="android.intent.category.BROWSABLE" />

        <data
            android:host="${applicationId}"
            android:path="/adyenPayment"
            android:scheme="adyencheckout" />
    </intent-filter>
</activity>
```

Send this URL, for example `adyencheckout://com.example.app/adyenPayment`, as the `returnUrl`. It works
for `CheckoutPaymentComponent`, action-only flows, and Drop-in, also when one checkout uses both
components and Drop-in. The activity passes the return on to Drop-in while Drop-in is open, and otherwise
to your host activity. It also closes the browser tab. Flutter deep linking does not see the return URL,
so it does not open the URL as a route in your app.

Do not add an intent filter for the same URL to another activity. Android otherwise shows the shopper a
chooser.

If your app sets `android:taskAffinity`, set it to `${applicationId}` on the root activity of the task
that shows the checkout. Otherwise the return cannot reach it.

With verbose logging, Drop-in reports that `DropInRedirectHandlingActivity` is not exported. You can
ignore this message when you use `CheckoutRedirectActivity`.

### Separate return URLs

Apps that already use an intent filter on the host activity for components, and one on
`com.adyen.checkout.dropin.DropInRedirectHandlingActivity` for Drop-in, keep working. Each of them needs
its own return URL. A checkout has only one return URL, so this setup does not support redirects from
both components and Drop-in in the same checkout. Flutter deep linking also sees the return URL of the
host activity, and can open it as a route.

There can be only one active checkout flow. Returns received after explicit checkout disposal are
ignored.
