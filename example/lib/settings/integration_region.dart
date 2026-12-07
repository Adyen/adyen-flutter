enum IntegrationRegion {
  au("AU", "AUD", "Australia"),
  at("AT", "EUR", "Austria"),
  be("BE", "EUR", "Belgium"),
  br("BR", "BRL", "Brazil"),
  ca("CA", "CAD", "Canada"),
  cn("CN", "CNY", "China"),
  cz("CZ", "CZK", "Czech Republic"),
  dk("DK", "DKK", "Denmark"),
  fi("FI", "EUR", "Finland"),
  fr("FR", "EUR", "France"),
  de("DE", "EUR", "Germany"),
  gr("GR", "EUR", "Greece"),
  hk("HK", "HKD", "Hong Kong"),
  india("IN", "INR", "India"),
  id("ID", "IDR", "Indonesia"),
  it("IT", "EUR", "Italy"),
  jp("JP", "JPY", "Japan"),
  ke("KE", "KES", "Kenya"),
  my("MY", "MYR", "Malaysia"),
  mx("MX", "MXN", "Mexico"),
  nl("NL", "EUR", "Netherlands"),
  no("NO", "NOK", "Norway"),
  nz("NZ", "NZD", "New Zealand"),
  ph("PH", "PHP", "Philippines"),
  pl("PL", "PLN", "Poland"),
  pt("PT", "EUR", "Portugal"),
  ru("RU", "RUB", "Russia"),
  sg("SG", "SGD", "Singapore"),
  kr("KR", "KRW", "South Korea"),
  es("ES", "EUR", "Spain"),
  se("SE", "SEK", "Sweden"),
  ch("CH", "CHF", "Switzerland"),
  th("TH", "THB", "Thailand"),
  ae("AE", "AED", "United Arab Emirates"),
  gb("GB", "GBP", "United Kingdom"),
  us("US", "USD", "United States"),
  vn("VN", "VND", "Vietnam"),
  za("ZA", "ZAR", "South Africa");

  const IntegrationRegion(this.countryCode, this.currency, this.countryName);

  final String countryCode;
  final String currency;
  final String countryName;

  String get label => "$countryName ($countryCode) - $currency";

  static IntegrationRegion fromCodes({
    required String countryCode,
    required String currency,
    IntegrationRegion fallback = IntegrationRegion.nl,
  }) {
    for (final region in values) {
      if (region.countryCode == countryCode && region.currency == currency) {
        return region;
      }
    }
    return fallback;
  }
}
