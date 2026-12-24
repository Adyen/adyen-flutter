import 'package:adyen_checkout/adyen_checkout.dart';
import 'package:collection/collection.dart';

/// The instant payment method types, in display order.
const instantPaymentMethodTypes = [
  PaymentMethodTypes.ideal,
  'paypal',
  'klarna',
  PaymentMethodTypes.paybybank,
  PaymentMethodTypes.twint,
];

List<RegularPaymentMethod> resolveInstantPaymentMethods(
  List<RegularPaymentMethod> paymentMethods,
) =>
    orderInstantPaymentMethods(
      paymentMethods,
      typeOf: (paymentMethod) => paymentMethod.type,
    );

/// Returns the [items] whose type is in [instantPaymentMethodTypes], in the order of that list.
///
/// Generic over the item type so that the ordering can be tested without payment method instances, which the
/// public API does not let callers create.
List<T> orderInstantPaymentMethods<T>(
  List<T> items, {
  required String Function(T item) typeOf,
}) =>
    instantPaymentMethodTypes
        .map(
          (type) => items.firstWhereOrNull((item) => typeOf(item) == type),
        )
        .whereType<T>()
        .toList();
