import 'apple_pay_button_style.dart';
import 'apple_pay_button_type.dart';

/// The appearance of the Apple Pay button.
class ApplePayButtonAppearance {
  /// The label of the button.
  final ApplePayButtonType buttonType;

  /// The style of the button.
  final ApplePayButtonStyle buttonStyle;

  /// The corner radius of the button in points. Null keeps the native default.
  final double? cornerRadius;

  const ApplePayButtonAppearance({
    this.buttonType = ApplePayButtonType.plain,
    this.buttonStyle = ApplePayButtonStyle.automatic,
    this.cornerRadius,
  });

  @override
  String toString() => 'ApplePayButtonAppearance('
      'buttonType: $buttonType, '
      'buttonStyle: $buttonStyle, '
      'cornerRadius: $cornerRadius)';
}
