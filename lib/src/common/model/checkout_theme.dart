import 'dart:ui' show Color;

/// The colors of the native payment components.
///
/// A null color keeps the native default.
class CheckoutColors {
  /// The background color of the component.
  final Color? background;

  /// The color of containers, such as cards and sheets.
  final Color? container;

  /// The outline color of containers.
  final Color? containerOutline;

  /// The color of primary buttons.
  final Color? primary;

  /// The color of text on primary buttons.
  final Color? textOnPrimary;

  /// The highlight color, for example of a selected option.
  final Color? highlight;

  /// The color of destructive actions and errors.
  final Color? destructive;

  /// The color of text on destructive actions.
  final Color? textOnDestructive;

  /// The color of disabled controls.
  final Color? disabled;

  /// The color of text on disabled controls.
  final Color? textOnDisabled;

  /// The color of separators.
  final Color? separator;

  /// The color of primary text.
  final Color? text;

  /// The color of secondary text.
  final Color? textSecondary;

  const CheckoutColors({
    this.background,
    this.container,
    this.containerOutline,
    this.primary,
    this.textOnPrimary,
    this.highlight,
    this.destructive,
    this.textOnDestructive,
    this.disabled,
    this.textOnDisabled,
    this.separator,
    this.text,
    this.textSecondary,
  });
}

/// The theme of the native payment components.
///
/// [colors] apply in light mode. When [darkColors] is null, only the colors that are set in [colors] also apply in
/// dark mode. A color that is not set keeps the native default, which is always the light palette on Android and
/// follows dark mode on iOS. When [darkColors] is set, it applies in dark mode, and the colors it does not set keep
/// the native default.
class CheckoutTheme {
  /// The colors used in light mode.
  final CheckoutColors colors;

  /// The colors used in dark mode. When null, only the colors set in [colors] are used in dark mode.
  final CheckoutColors? darkColors;

  const CheckoutTheme({
    this.colors = const CheckoutColors(),
    this.darkColors,
  });
}
