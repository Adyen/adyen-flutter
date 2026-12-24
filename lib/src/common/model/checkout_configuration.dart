import 'analytics_configuration.dart';
import 'authentication_configuration.dart';
import 'checkout_theme.dart';
import 'drop_in_configuration.dart';
import 'environment.dart';
import 'payment_method_configurations/apple_pay/apple_pay_configuration.dart';
import 'payment_method_configurations/card_configuration.dart';
import 'payment_method_configurations/google_pay/google_pay_configuration.dart';

/// The configuration of a checkout.
///
/// Optional settings that are omitted keep the native defaults.
class CheckoutConfiguration {
  /// The Adyen environment.
  final Environment environment;

  /// The client key of your Adyen account.
  final String clientKey;

  /// The analytics configuration.
  final AnalyticsConfiguration analyticsConfiguration;

  /// Whether native payment components show their own submit button. When false, submit through
  /// `CheckoutController`.
  final bool showSubmitButton;

  /// The theme of the native payment components.
  final CheckoutTheme? theme;

  /// The configuration of card components.
  final CardConfiguration? card;

  /// The configuration of Apple Pay.
  final ApplePayConfiguration? applePay;

  /// The configuration of Google Pay.
  final GooglePayConfiguration? googlePay;

  /// The configuration of Drop-in.
  final DropInConfiguration? dropIn;

  /// The configuration of 3D Secure 2 authentication.
  final AuthenticationConfiguration? authentication;

  const CheckoutConfiguration({
    required this.environment,
    required this.clientKey,
    this.analyticsConfiguration = const AnalyticsConfiguration(),
    this.showSubmitButton = true,
    this.theme,
    this.card,
    this.applePay,
    this.googlePay,
    this.dropIn,
    this.authentication,
  });
}
