import '../../google_pay_environment.dart';
import '../../total_price_status.dart';
import 'google_pay_allowed_payment_methods.dart';
import 'google_pay_button_appearance.dart';
import 'merchant_info.dart';
import 'shipping_address_parameters.dart';

/// The configuration of Google Pay.
///
/// Optional settings that are omitted keep the native defaults.
class GooglePayConfiguration {
  final GooglePayEnvironment googlePayEnvironment;

  /// The country code of the account, as ISO 3166-1 alpha-2. It is trimmed and uppercased.
  final String countryCode;
  final String? merchantAccount;
  final MerchantInfo? merchantInfo;
  final TotalPriceStatus? totalPriceStatus;

  /// Whether the shopper's email address is required.
  final bool? isEmailRequired;

  /// Whether an existing payment method is required.
  final bool? isExistingPaymentMethodRequired;

  /// Whether the shipping address is required.
  final bool? isShippingAddressRequired;
  final ShippingAddressParameters? shippingAddressParameters;

  /// The payment methods that Google Pay accepts.
  final GooglePayAllowedPaymentMethods? allowedPaymentMethods;

  /// The checkout option, such as `COMPLETE_IMMEDIATE_PURCHASE`.
  final String? checkoutOption;

  /// The appearance of the Google Pay button.
  final GooglePayButtonAppearance? appearance;

  const GooglePayConfiguration({
    required this.googlePayEnvironment,
    required this.countryCode,
    this.merchantAccount,
    this.merchantInfo,
    this.totalPriceStatus,
    this.isEmailRequired,
    this.isExistingPaymentMethodRequired,
    this.isShippingAddressRequired,
    this.shippingAddressParameters,
    this.allowedPaymentMethods,
    this.checkoutOption,
    this.appearance,
  });

  @override
  String toString() => 'GooglePayConfiguration('
      'googlePayEnvironment: $googlePayEnvironment, '
      'countryCode: $countryCode, '
      'merchantAccount: $merchantAccount, '
      'merchantInfo: $merchantInfo, '
      'totalPriceStatus: $totalPriceStatus, '
      'isEmailRequired: $isEmailRequired, '
      'isExistingPaymentMethodRequired: $isExistingPaymentMethodRequired, '
      'isShippingAddressRequired: $isShippingAddressRequired, '
      'shippingAddressParameters: $shippingAddressParameters, '
      'allowedPaymentMethods: $allowedPaymentMethods, '
      'checkoutOption: $checkoutOption, '
      'appearance: $appearance)';
}
