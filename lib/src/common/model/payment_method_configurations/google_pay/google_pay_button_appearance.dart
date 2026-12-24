import 'google_pay_button_theme.dart';
import 'google_pay_button_type.dart';

/// The appearance of the Google Pay button.
class GooglePayButtonAppearance {
  /// The theme of the button. Null keeps the native default.
  final GooglePayButtonTheme? theme;

  /// The label of the button. Null keeps the native default.
  final GooglePayButtonType? type;

  /// The corner radius of the button in dp.
  final int? cornerRadius;

  const GooglePayButtonAppearance({
    this.theme,
    this.type,
    this.cornerRadius,
  });

  @override
  String toString() => 'GooglePayButtonAppearance('
      'theme: $theme, '
      'type: $type, '
      'cornerRadius: $cornerRadius)';
}
