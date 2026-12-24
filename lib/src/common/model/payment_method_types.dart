/// Payment method types (`txVariant`) that both the Android and iOS SDKs declare publicly, plus
/// Google Pay (Android only) and Apple Pay (iOS only).
///
/// Use these with [PaymentMethod.type]. The type is open: values from the backend that are not
/// listed here are still delivered with their original string.
abstract final class PaymentMethodTypes {
  static const String ach = 'ach';
  static const String applepay = 'applepay';
  static const String bcmc = 'bcmc';
  static const String blik = 'blik';
  static const String boletobancario = 'boletobancario';
  static const String boletobancarioItau = 'boletobancario_itau';
  static const String boletobancarioSantander = 'boletobancario_santander';
  static const String cashapp = 'cashapp';
  static const String directdebitGB = 'directdebit_GB';
  static const String dotpay = 'dotpay';
  static const String duitnow = 'duitnow';
  static const String econtextAtm = 'econtext_atm';
  static const String econtextOnline = 'econtext_online';
  static const String econtextSevenEleven = 'econtext_seven_eleven';
  static const String econtextStores = 'econtext_stores';
  static const String entercash = 'entercash';
  static const String eps = 'eps';
  static const String giftcard = 'giftcard';
  static const String googlepay = 'googlepay';
  static const String ideal = 'ideal';
  static const String mbway = 'mbway';
  static const String mealVoucherFRGroupeup = 'mealVoucher_FR_groupeup';
  static const String mealVoucherFRNatixis = 'mealVoucher_FR_natixis';
  static const String mealVoucherFRSodexo = 'mealVoucher_FR_sodexo';
  static const String molpayEbankingTH = 'molpay_ebanking_TH';
  static const String molpayEbankingVN = 'molpay_ebanking_VN';
  static const String molpayEbankingFpxMY = 'molpay_ebanking_fpx_MY';
  static const String multibanco = 'multibanco';
  static const String onlineBankingCZ = 'onlineBanking_CZ';
  static const String onlineBankingPL = 'onlineBanking_PL';
  static const String onlineBankingSK = 'onlineBanking_SK';
  static const String openbankingUK = 'openbanking_UK';
  static const String paybybank = 'paybybank';
  static const String paybybankAISDD = 'paybybank_AIS_DD';
  static const String paynow = 'paynow';
  static const String paypal = 'paypal';
  static const String payto = 'payto';
  static const String paywithgoogle = 'paywithgoogle';
  static const String pix = 'pix';
  static const String primeiropayBoleto = 'primeiropay_boleto';
  static const String promptpay = 'promptpay';
  static const String scheme = 'scheme';
  static const String sepadirectdebit = 'sepadirectdebit';
  static const String twint = 'twint';
  static const String upi = 'upi';
  static const String upiCollect = 'upi_collect';
  static const String upiIntent = 'upi_intent';
  static const String upiQr = 'upi_qr';
  static const String wechatpaySDK = 'wechatpaySDK';
}
