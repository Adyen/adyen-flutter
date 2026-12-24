/// The funding source of a card, such as credit or debit.
///
/// The type is open: values that are not listed here are still delivered with their original string.
final class CardFundingSource {
  /// The raw funding source, as returned by the Adyen API.
  final String value;

  const CardFundingSource(this.value);

  /// A credit card.
  static const CardFundingSource credit = CardFundingSource('credit');

  /// A debit card.
  static const CardFundingSource debit = CardFundingSource('debit');

  @override
  bool operator ==(Object other) =>
      other is CardFundingSource && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => 'CardFundingSource($value)';
}
