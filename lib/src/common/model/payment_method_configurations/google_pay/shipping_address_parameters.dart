class ShippingAddressParameters {
  /// The ISO 3166-1 alpha-2 country codes that the shipping address can use. Codes are trimmed and uppercased.
  final List<String>? allowedCountryCodes;
  final bool isPhoneNumberRequired;

  const ShippingAddressParameters({
    this.allowedCountryCodes,
    this.isPhoneNumberRequired = false,
  });

  @override
  String toString() => 'ShippingAddressParameters('
      'allowedCountryCodes: $allowedCountryCodes, '
      'isPhoneNumberRequired: $isPhoneNumberRequired)';
}
