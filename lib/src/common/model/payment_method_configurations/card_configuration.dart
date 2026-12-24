import '../billing_address_mode.dart';
import '../card_brand.dart';
import '../checkout_field_visibility.dart';

/// The configuration of card components.
class CardConfiguration {
  /// Which billing address fields the card component collects. Defaults to [BillingAddressMode.none].
  final BillingAddressMode billingAddressMode;

  /// Whether the Korean authentication field is shown.
  final CheckoutFieldVisibility koreanAuthenticationVisibility;

  /// Whether the cardholder name field is shown.
  final bool showCardholderName;

  /// Whether the security code field is shown.
  final bool showSecurityCode;

  /// Whether the security code field is shown for stored cards.
  final bool showSecurityCodeForStoredCard;

  /// Whether the option to store the payment method is shown.
  final bool showStorePaymentMethod;

  /// Whether the card scanner is shown.
  final bool showCardScanner;

  /// Whether the social security number field is shown.
  final CheckoutFieldVisibility socialSecurityNumberVisibility;

  /// The card brands that the component accepts. Null keeps the native default.
  final List<CardBrand>? supportedCardBrands;

  const CardConfiguration({
    this.billingAddressMode = const BillingAddressMode.none(),
    this.koreanAuthenticationVisibility = CheckoutFieldVisibility.auto,
    this.showCardholderName = false,
    this.showSecurityCode = true,
    this.showSecurityCodeForStoredCard = true,
    this.showStorePaymentMethod = true,
    this.showCardScanner = true,
    this.socialSecurityNumberVisibility = CheckoutFieldVisibility.auto,
    this.supportedCardBrands,
  });

  @override
  String toString() => 'CardConfiguration('
      'billingAddressMode: $billingAddressMode, '
      'koreanAuthenticationVisibility: $koreanAuthenticationVisibility, '
      'showCardholderName: $showCardholderName, '
      'showSecurityCode: $showSecurityCode, '
      'showSecurityCodeForStoredCard: $showSecurityCodeForStoredCard, '
      'showStorePaymentMethod: $showStorePaymentMethod, '
      'showCardScanner: $showCardScanner, '
      'socialSecurityNumberVisibility: $socialSecurityNumberVisibility, '
      'supportedCardBrands: $supportedCardBrands)';
}
