/// A card brand, identified by its `txVariant`, such as `mc` or `visa`.
///
/// Use the constants for the brands that both the Android and iOS SDKs declare. Create a
/// [CardBrand] from any other `txVariant` to refer to a brand without a constant.
final class CardBrand {
  /// The `txVariant` of the card brand as used by the Adyen API.
  final String txVariant;

  const CardBrand(this.txVariant);

  static const CardBrand americanExpress = CardBrand('amex');
  static const CardBrand argencard = CardBrand('argencard');
  static const CardBrand bcmc = CardBrand('bcmc');
  static const CardBrand bijenkorfCard = CardBrand('bijcard');
  static const CardBrand cabal = CardBrand('cabal');
  static const CardBrand carteBancaire = CardBrand('cartebancaire');
  static const CardBrand chinaUnionPay = CardBrand('cup');
  static const CardBrand codensa = CardBrand('codensa');
  static const CardBrand dankort = CardBrand('dankort');
  static const CardBrand diners = CardBrand('diners');
  static const CardBrand discover = CardBrand('discover');
  static const CardBrand elo = CardBrand('elo');
  static const CardBrand forbrugsforeningen = CardBrand('forbrugsforeningen');
  static const CardBrand hiper = CardBrand('hiper');
  static const CardBrand hipercard = CardBrand('hipercard');
  static const CardBrand jcb = CardBrand('jcb');
  static const CardBrand karenMillen = CardBrand('karenmillen');
  static const CardBrand laser = CardBrand('laser');
  static const CardBrand maestro = CardBrand('maestro');
  static const CardBrand maestroUk = CardBrand('maestrouk');
  static const CardBrand mastercard = CardBrand('mc');
  static const CardBrand mcAlphaBankBonus = CardBrand('mcalphabankbonus');
  static const CardBrand mir = CardBrand('mir');
  static const CardBrand naranja = CardBrand('naranja');
  static const CardBrand oasis = CardBrand('oasis');
  static const CardBrand shopping = CardBrand('shopping');
  static const CardBrand solo = CardBrand('solo');
  static const CardBrand troy = CardBrand('troy');
  static const CardBrand uatp = CardBrand('uatp');
  static const CardBrand visa = CardBrand('visa');
  static const CardBrand visaAlphaBankBonus = CardBrand('visaalphabankbonus');
  static const CardBrand visaDankort = CardBrand('visadankort');
  static const CardBrand warehouse = CardBrand('warehouse');

  @override
  bool operator ==(Object other) =>
      other is CardBrand && other.txVariant == txVariant;

  @override
  int get hashCode => txVariant.hashCode;

  @override
  String toString() => 'CardBrand($txVariant)';
}
