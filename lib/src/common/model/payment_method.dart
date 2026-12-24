import 'card_brand.dart';
import 'card_funding_source.dart';

/// A payment method of a checkout.
///
/// [id] identifies the payment method within the checkout. Pass the payment method to
/// `Checkout.isPaymentMethodAvailable` and to `CheckoutPaymentComponent`. [type] is open: see `PaymentMethodTypes`.
abstract base class PaymentMethod {
  /// The identifier of the payment method within the checkout.
  final String id;

  /// The payment method type, for example `scheme`.
  final String type;

  /// The display name of the payment method.
  final String name;

  const PaymentMethod._({
    required this.id,
    required this.type,
    required this.name,
  });
}

/// A payment method that the shopper can choose for a new payment.
abstract base class RegularPaymentMethod extends PaymentMethod {
  const RegularPaymentMethod._({
    required super.id,
    required super.type,
    required super.name,
  }) : super._();
}

/// A payment method that the shopper saved earlier. Its [id] is the identifier from the Adyen API.
abstract base class StoredPaymentMethod extends PaymentMethod {
  const StoredPaymentMethod._({
    required super.id,
    required super.type,
    required super.name,
  }) : super._();
}

/// A card payment method. The shopper can pay with any of the [brands].
final class CardPaymentMethod extends RegularPaymentMethod {
  /// The card brands that this payment method accepts.
  final List<CardBrand> brands;

  /// The funding source of the cards, or null when the native SDK does not provide one.
  final CardFundingSource? fundingSource;

  CardPaymentMethod._({
    required super.id,
    required super.type,
    required super.name,
    required List<CardBrand> brands,
    required this.fundingSource,
  })  : brands = List<CardBrand>.unmodifiable(brands),
        super._();
}

/// A stored card of the shopper.
final class StoredCardPaymentMethod extends StoredPaymentMethod {
  /// The brand of the stored card.
  final CardBrand brand;

  /// The last four digits of the card number.
  final String lastFour;

  /// The two-digit expiry month of the card.
  final String expiryMonth;

  /// The two-digit expiry year of the card.
  final String expiryYear;

  StoredCardPaymentMethod._({
    required super.id,
    required super.type,
    required super.name,
    required this.brand,
    required this.lastFour,
    required this.expiryMonth,
    required this.expiryYear,
  }) : super._();
}

/// A regular payment method without a dedicated class.
final class _GenericRegularPaymentMethod extends RegularPaymentMethod {
  const _GenericRegularPaymentMethod({
    required super.id,
    required super.type,
    required super.name,
  }) : super._();
}

/// A stored payment method without a dedicated class.
final class _GenericStoredPaymentMethod extends StoredPaymentMethod {
  const _GenericStoredPaymentMethod({
    required super.id,
    required super.type,
    required super.name,
  }) : super._();
}

/// The payment methods of a checkout, split into regular and stored payment methods.
///
/// Both lists are unmodifiable.
final class PaymentMethods {
  /// The payment methods that the shopper can choose for a new payment, in the order of the Adyen API.
  final List<RegularPaymentMethod> regular;

  /// The payment methods that the shopper saved earlier.
  final List<StoredPaymentMethod> stored;

  PaymentMethods._({
    required this.regular,
    required this.stored,
  });
}

// Factories for the SDK's own mapping. They are not exported from the package barrel.

PaymentMethods createPaymentMethods({
  required List<RegularPaymentMethod> regular,
  required List<StoredPaymentMethod> stored,
}) =>
    PaymentMethods._(
      regular: List<RegularPaymentMethod>.unmodifiable(regular),
      stored: List<StoredPaymentMethod>.unmodifiable(stored),
    );

RegularPaymentMethod createRegularPaymentMethod({
  required String id,
  required String type,
  required String name,
}) =>
    _GenericRegularPaymentMethod(id: id, type: type, name: name);

CardPaymentMethod createCardPaymentMethod({
  required String id,
  required String type,
  required String name,
  required List<CardBrand> brands,
  required CardFundingSource? fundingSource,
}) =>
    CardPaymentMethod._(
      id: id,
      type: type,
      name: name,
      brands: brands,
      fundingSource: fundingSource,
    );

StoredPaymentMethod createStoredPaymentMethod({
  required String id,
  required String type,
  required String name,
}) =>
    _GenericStoredPaymentMethod(id: id, type: type, name: name);

StoredCardPaymentMethod createStoredCardPaymentMethod({
  required String id,
  required String type,
  required String name,
  required CardBrand brand,
  required String lastFour,
  required String expiryMonth,
  required String expiryYear,
}) =>
    StoredCardPaymentMethod._(
      id: id,
      type: type,
      name: name,
      brand: brand,
      lastFour: lastFour,
      expiryMonth: expiryMonth,
      expiryYear: expiryYear,
    );
