import 'package:adyen_checkout/adyen_checkout.dart';
import 'package:adyen_checkout_example/config.dart';
import 'package:adyen_checkout_example/settings/integration_region.dart';
import 'package:adyen_checkout_example/settings/shopper_locale.dart';
import 'package:flutter/foundation.dart';

class Settings {
  const Settings({
    required this.amountMinorUnits,
    required this.region,
    required this.shopperLocale,
  });

  factory Settings.defaults() {
    final region = IntegrationRegion.fromCodes(
      countryCode: Config.countryCode,
      currency: Config.amount.currency,
    );
    if (region.countryCode != Config.countryCode ||
        region.currency != Config.amount.currency) {
      debugPrint(
        "Config country/currency ${Config.countryCode}/${Config.amount.currency} "
        "is not a supported combination. Falling back to "
        "${region.countryCode}/${region.currency}.",
      );
    }
    return Settings(
      amountMinorUnits: Config.amount.value,
      region: region,
      shopperLocale: Config.shopperLocale,
    );
  }

  final int amountMinorUnits;
  final IntegrationRegion region;
  final String shopperLocale;

  String get sdkShopperLocale => ShopperLocale.sdkTagFor(shopperLocale);

  String get countryCode => region.countryCode;

  String get currency => region.currency;

  Amount get amount => Amount(value: amountMinorUnits, currency: currency);

  Settings copyWith({
    int? amountMinorUnits,
    IntegrationRegion? region,
    String? shopperLocale,
  }) =>
      Settings(
        amountMinorUnits: amountMinorUnits ?? this.amountMinorUnits,
        region: region ?? this.region,
        shopperLocale: shopperLocale ?? this.shopperLocale,
      );

  @override
  bool operator ==(Object other) =>
      other is Settings &&
      other.amountMinorUnits == amountMinorUnits &&
      other.region == region &&
      other.shopperLocale == shopperLocale;

  @override
  int get hashCode => Object.hash(amountMinorUnits, region, shopperLocale);
}
