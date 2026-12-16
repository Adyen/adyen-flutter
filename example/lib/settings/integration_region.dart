// ignore_for_file: constant_identifier_names

enum IntegrationRegion {
  AU("AUD", "Australia"),
  AT("EUR", "Austria"),
  BE("EUR", "Belgium"),
  BR("BRL", "Brazil"),
  CA("CAD", "Canada"),
  CN("CNY", "China"),
  CZ("CZK", "Czech Republic"),
  DK("DKK", "Denmark"),
  FI("EUR", "Finland"),
  FR("EUR", "France"),
  DE("EUR", "Germany"),
  GR("EUR", "Greece"),
  HK("HKD", "Hong Kong"),
  IN("INR", "India"),
  ID("IDR", "Indonesia"),
  IT("EUR", "Italy"),
  JP("JPY", "Japan"),
  KE("KES", "Kenya"),
  MY("MYR", "Malaysia"),
  MX("MXN", "Mexico"),
  NL("EUR", "Netherlands"),
  NO("NOK", "Norway"),
  NZ("NZD", "New Zealand"),
  PH("PHP", "Philippines"),
  PL("PLN", "Poland"),
  PT("EUR", "Portugal"),
  RU("RUB", "Russia"),
  SG("SGD", "Singapore"),
  KR("KRW", "South Korea"),
  ES("EUR", "Spain"),
  SE("SEK", "Sweden"),
  CH("CHF", "Switzerland"),
  TH("THB", "Thailand"),
  AE("AED", "United Arab Emirates"),
  GB("GBP", "United Kingdom"),
  US("USD", "United States"),
  VN("VND", "Vietnam"),
  ZA("ZAR", "South Africa");

  const IntegrationRegion(this.currency, this.countryName);

  final String currency;
  final String countryName;

  String get countryCode => name;

  String get label => "$countryName ($countryCode) - $currency";

  static IntegrationRegion fromCodes({
    required String countryCode,
    required String currency,
    IntegrationRegion fallback = IntegrationRegion.NL,
  }) {
    for (final region in values) {
      if (region.countryCode == countryCode && region.currency == currency) {
        return region;
      }
    }
    return fallback;
  }
}
