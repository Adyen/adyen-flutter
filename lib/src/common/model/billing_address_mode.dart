import 'card_brand.dart';

/// Controls which billing address fields a card component collects.
///
/// Use [BillingAddressMode.none], the default, to collect no billing address.
sealed class BillingAddressMode {
  const BillingAddressMode();

  /// Collects no billing address. This is the default.
  const factory BillingAddressMode.none() = BillingAddressModeNone;

  /// Collects only a postal code. [hideForCardBrands] lists the card brands for which the billing address is hidden.
  const factory BillingAddressMode.postalCode({
    Set<CardBrand> hideForCardBrands,
  }) = BillingAddressModePostalCode;

  /// Collects a full billing address.
  ///
  /// [supportedCountryCodes] limits the countries that the shopper can choose, as ISO 3166-1 alpha-2 codes. Codes are
  /// trimmed and uppercased. An empty set keeps the native default. [hideForCardBrands] lists the card brands for which the billing address is hidden.
  const factory BillingAddressMode.full({
    Set<String> supportedCountryCodes,
    Set<CardBrand> hideForCardBrands,
  }) = BillingAddressModeFull;
}

/// The [BillingAddressMode.none] mode.
final class BillingAddressModeNone extends BillingAddressMode {
  const BillingAddressModeNone();
}

/// The [BillingAddressMode.postalCode] mode.
final class BillingAddressModePostalCode extends BillingAddressMode {
  /// The card brands for which the billing address is hidden.
  final Set<CardBrand> hideForCardBrands;

  const BillingAddressModePostalCode({this.hideForCardBrands = const {}});
}

/// The [BillingAddressMode.full] mode.
final class BillingAddressModeFull extends BillingAddressMode {
  /// The countries that the shopper can choose, as ISO 3166-1 alpha-2 codes. Codes are trimmed and uppercased.
  final Set<String> supportedCountryCodes;

  /// The card brands for which the billing address is hidden.
  final Set<CardBrand> hideForCardBrands;

  const BillingAddressModeFull({
    this.supportedCountryCodes = const {},
    this.hideForCardBrands = const {},
  });
}
