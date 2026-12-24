# Return URL handling

The `returnUrl` belongs in the `/sessions` or `/payments` request sent by your backend. Configure a
unique URL scheme in the host application and pass the same URL to Adyen.

Flutter 2.0 does not generate return URLs. It forwards incoming native returns to the v6 Checkout
flow. The example app forwards iOS URLs from both `AppDelegate` and `SceneDelegate`:

```swift
Checkout.handleReturn(url: url)
```

On Android, the plugin forwards new intents to the active native checkout controller. The host
activity must inherit from `FlutterFragmentActivity` and declare the URL intent filter required by
the selected return URL.

## Drop-in on Android

Drop-in receives redirect returns in its own activity, which is not reachable until you declare it.
Add it to your `AndroidManifest.xml` with an intent filter for a second return URL:

```xml
<activity
    android:name="com.adyen.checkout.dropin.DropInRedirectHandlingActivity"
    android:exported="true">
    <intent-filter>
        <action android:name="android.intent.action.VIEW" />

        <category android:name="android.intent.category.DEFAULT" />
        <category android:name="android.intent.category.BROWSABLE" />

        <data
            android:host="${applicationId}"
            android:path="/dropin"
            android:scheme="adyencheckout" />
    </intent-filter>
</activity>
```

Send this URL, for example `adyencheckout://com.example.app/dropin`, as the `returnUrl` of sessions
you open with `checkout.startDropIn()`. Keep your existing return URL for `CheckoutPaymentComponent`
and action-only flows. If both activities match the same URL, Android shows the shopper a chooser.

If your app sets `android:taskAffinity`, set it to `${applicationId}` on the root activity of the
task that starts Drop-in. Otherwise the return cannot reach Drop-in.

iOS needs no extra setup. Drop-in and components can share one return URL.

There can be only one active checkout flow. Returns received after explicit checkout disposal are
ignored.
