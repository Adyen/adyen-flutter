import 'billing_address_parameters.dart';
import 'issuer_country_codes.dart';

/// The payment methods that Google Pay accepts.
class GooglePayAllowedPaymentMethods {
  /// The card settings. Null keeps the native default.
  final GooglePayAllowedCard? card;

  const GooglePayAllowedPaymentMethods({this.card});

  @override
  String toString() => 'GooglePayAllowedPaymentMethods(card: $card)';
}

/// The card settings of Google Pay. Null values keep the native defaults.
class GooglePayAllowedCard {
  /// The authentication methods, such as `AllowedAuthMethods.panOnly`.
  final List<String>? allowedAuthMethods;

  /// The card networks, such as `AllowedCardNetworks.visa`.
  final List<String>? allowedCardNetworks;

  /// Whether prepaid cards are accepted.
  final bool? allowPrepaidCards;

  /// Whether credit cards are accepted.
  final bool? allowCreditCards;

  /// Restricts the cards by their issuer country.
  final IssuerCountryCodes? issuerCountryCodes;

  /// Whether assurance details are required.
  final bool? assuranceDetailsRequired;

  /// Whether the billing address is required.
  final bool? billingAddressRequired;

  /// The billing address settings.
  final BillingAddressParameters? billingAddressParameters;

  const GooglePayAllowedCard({
    this.allowedAuthMethods,
    this.allowedCardNetworks,
    this.allowPrepaidCards,
    this.allowCreditCards,
    this.issuerCountryCodes,
    this.assuranceDetailsRequired,
    this.billingAddressRequired,
    this.billingAddressParameters,
  });

  @override
  String toString() => 'GooglePayAllowedCard('
      'allowedAuthMethods: $allowedAuthMethods, '
      'allowedCardNetworks: $allowedCardNetworks, '
      'allowPrepaidCards: $allowPrepaidCards, '
      'allowCreditCards: $allowCreditCards, '
      'issuerCountryCodes: $issuerCountryCodes, '
      'assuranceDetailsRequired: $assuranceDetailsRequired, '
      'billingAddressRequired: $billingAddressRequired, '
      'billingAddressParameters: $billingAddressParameters)';
}
