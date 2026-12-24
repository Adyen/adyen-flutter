# UI customization

Set the colors of the native payment components with `CheckoutTheme` on `CheckoutConfiguration.theme`.
Colors that you do not set keep the native v6 defaults.

## Theme colors

`CheckoutTheme` has two color sets:

- `colors` (`CheckoutColors`) applies in light mode.
- `darkColors` (`CheckoutColors?`) applies in dark mode.

Every field of `CheckoutColors` is optional. A null field keeps the native default for that color.
When `darkColors` is null, the colors you set in `colors` also apply in dark mode. Colors you do not
set keep the native default: the light palette on Android, and light or dark to match the device on
iOS.

```dart
const theme = CheckoutTheme(
  colors: CheckoutColors(
    background: Color(0xFFFFFFFF),
    primary: Color(0xFF00112C),
    textOnPrimary: Color(0xFFFFFFFF),
  ),
  darkColors: CheckoutColors(
    background: Color(0xFF121212),
    primary: Color(0xFF8AB4F8),
    textOnPrimary: Color(0xFF121212),
  ),
);

final configuration = CheckoutConfiguration(
  environment: Environment.test,
  clientKey: clientKey,
  theme: theme,
);
```

| Field | Used for |
|-------|----------|
| `background` | The background of the component |
| `container` | Containers, such as cards and sheets |
| `containerOutline` | The outline of containers |
| `primary` | Primary buttons |
| `textOnPrimary` | Text on primary buttons |
| `highlight` | Highlights, such as a selected option |
| `destructive` | Destructive actions and errors |
| `textOnDestructive` | Text on destructive actions |
| `disabled` | Disabled controls |
| `textOnDisabled` | Text on disabled controls |
| `separator` | Separators |
| `text` | Primary text |
| `textSecondary` | Secondary text |

## Android

The generic native payment component is rendered inside a Flutter platform view. Use a
`FlutterFragmentActivity` host and keep the Flutter `NormalTheme` compatible with the native Checkout
UI:

```xml
<style name="NormalTheme" parent="Theme.MaterialComponents.DayNight.NoActionBar">
    <item name="android:windowBackground">?android:colorBackground</item>
</style>
```

Payment-method field options are configured through the Dart models, such as `CardConfiguration`.

## iOS

The theme colors apply to the native payment components. Configure the payment components through
the Dart configuration models. No CocoaPods integration is required; the plugin uses Swift Package
Manager.
