/// The billing address settings of Google Pay.
class BillingAddressParameters {
  /// The format of the billing address, such as `FULL` or `MIN`.
  final String? format;

  /// Whether the billing phone number is required. Defaults to false.
  final bool isPhoneNumberRequired;

  const BillingAddressParameters({
    this.format,
    this.isPhoneNumberRequired = false,
  });

  @override
  String toString() => 'BillingAddressParameters('
      'format: $format, '
      'isPhoneNumberRequired: $isPhoneNumberRequired)';
}
