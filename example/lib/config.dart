import 'package:adyen_checkout/adyen_checkout.dart';

class Config {
  /*
  Your `CLIENT_KEY` and `X_API_KEY` are sensitive credentials that must be secure.

  Do not provide them in your live environment through constants, because this is not secure. Instead, provide them dynamically from your server-side.

  For testing the example app, create a `secrets.json` file that contains the following properties:
  {
    "CLIENT_KEY" : "YOUR_CLIENT_KEY",
    "X_API_KEY" : "YOUR X_API_KEY"
    "APPLE_PAY_MERCHANT_ID_KEY": "YOUR_APPLE_PAY_MERCHANT_ID_KEY"
  }
  */
  static const String clientKey = String.fromEnvironment('CLIENT_KEY');
  static const String xApiKey = String.fromEnvironment('X_API_KEY');
  static const String merchantId =
      String.fromEnvironment('APPLE_PAY_MERCHANT_ID_KEY');
  static const String publicKey = String.fromEnvironment('PUBLIC_KEY');

  //Environment constants
  static const String merchantAccount = "FlutterTEST";
  static const String merchantName = "Test Merchant";
  static const String countryCode = "NL";
  static const String shopperLocale = "en-US";
  static const String shopperReference = "Test reference";
  static const Environment environment = Environment.test;
  static const String baseUrl = "checkout-test.adyen.com";
  static const String apiVersion = "v72";
  static const String androidReturnUrl =
      "adyencheckout://com.adyen.adyen_checkout_example/adyenPayment";
  // Drop-in handles returns in its own activity, so it needs a URL that differs
  // from androidReturnUrl. See the intent filters in AndroidManifest.xml.
  static const String androidDropInReturnUrl =
      "adyencheckout://com.adyen.adyen_checkout_example/dropin";
  static const String iosReturnUrl =
      "com.mydomain.adyencheckout://adyenPayment";
  static const GooglePayEnvironment googlePayEnvironment =
      GooglePayEnvironment.test;

  //Example data
  static const Amount amount = Amount(currency: "EUR", value: 11295);
  static List<Map<String, dynamic>> get lineItems => lineItemsFor(amount);

  static List<Map<String, dynamic>> lineItemsFor(Amount amount) => [
        {
          "quantity": 1,
          "amountExcludingTax": amount.value,
          "taxPercentage": 0,
          "description": "Shoes",
          "id": "Item #1",
          "taxAmount": 0,
          "amountIncludingTax": amount.value,
          "productUrl": "https://example.com/products/shoes",
          "imageUrl": "https://example.com/products/shoes.jpg",
        },
      ];
}
