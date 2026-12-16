import 'package:adyen_checkout/adyen_checkout.dart';
import 'package:adyen_checkout_example/config.dart';
import 'package:adyen_checkout_example/repositories/adyen_base_repository.dart';

class AdyenInstantComponentRepository extends AdyenBaseRepository {
  AdyenInstantComponentRepository({
    required super.service,
    required super.settingsNotifier,
  });

  Future<SessionCheckout> createSessionCheckout(
      InstantComponentConfiguration instantComponentConfiguration) async {
    final sessionResponse = await _fetchSession();
    return await AdyenCheckout.session.create(
      sessionId: sessionResponse["id"],
      sessionData: sessionResponse["sessionData"],
      configuration: instantComponentConfiguration,
    );
  }

  Future<Map<String, dynamic>> _fetchSession() async {
    String returnUrl = await determineBaseReturnUrl();
    returnUrl += "/adyenPayment";

    Map<String, dynamic> sessionRequestBody = {
      "merchantAccount": Config.merchantAccount,
      "amount": {
        "currency": settings.currency,
        "value": settings.amountMinorUnits,
      },
      "returnUrl": returnUrl,
      "reference":
          "flutter-session-test_${DateTime.now().millisecondsSinceEpoch}",
      "countryCode": settings.countryCode,
      "shopperLocale": settings.shopperLocale,
      "shopperReference": Config.shopperReference,
      "channel": determineChannel(),
      "authenticationData": {
        "attemptAuthentication": "always",
        "threeDSRequestData": {
          "nativeThreeDS": "preferred",
        },
      },
      "lineItems": [
        {
          "quantity": 1,
          "amountExcludingTax": 331,
          "taxPercentage": 2100,
          "description": "Shoes",
          "id": "Item #1",
          "taxAmount": 69,
          "amountIncludingTax": 400,
          "productUrl": "URL_TO_PURCHASED_ITEM",
          "imageUrl": "URL_TO_PICTURE_OF_PURCHASED_ITEM",
        },
      ],
    };

    return await service.createSession(sessionRequestBody);
  }

  Future<Map<String, dynamic>> fetchPaymentMethods() async {
    return await service.fetchPaymentMethods(<String, dynamic>{
      "merchantAccount": Config.merchantAccount,
      "countryCode": settings.countryCode,
      "channel": determineChannel(),
      "shopperReference": Config.shopperReference,
    });
  }

  Future<PaymentEvent> onSubmit(
    Map<String, dynamic> data, [
    Map<String, dynamic>? extra,
  ]) async {
    String returnUrl = await determineBaseReturnUrl();
    returnUrl += "/adyenPayment";

    Map<String, dynamic> paymentsRequestBody = {
      "merchantAccount": Config.merchantAccount,
      "shopperReference": Config.shopperReference,
      "reference": "flutter-test_${DateTime.now().millisecondsSinceEpoch}",
      "returnUrl": returnUrl,
      "amount": {
        "value": settings.amountMinorUnits,
        "currency": settings.currency,
      },
      "countryCode": settings.countryCode,
      "channel": determineChannel(),
      "recurringProcessingModel": "CardOnFile",
      "shopperInteraction": "Ecommerce",
      "authenticationData": {
        "attemptAuthentication": "always",
        "threeDSRequestData": {
          "nativeThreeDS": "preferred",
        },
      },
      "lineItems": [
        {
          "quantity": 1,
          "amountExcludingTax": 331,
          "taxPercentage": 2100,
          "description": "Shoes",
          "id": "Item #1",
          "taxAmount": 69,
          "amountIncludingTax": 400,
          "productUrl": "URL_TO_PURCHASED_ITEM",
          "imageUrl": "URL_TO_PICTURE_OF_PURCHASED_ITEM",
        },
      ],
    };

    paymentsRequestBody.addAll(data);
    final response = await service.postPayments(paymentsRequestBody);
    return paymentEventHandler.handleResponse(jsonResponse: response);
  }

  Future<PaymentEvent> onAdditionalDetails(
      Map<String, dynamic> additionalDetails) async {
    final response = await service.postPaymentsDetails(additionalDetails);
    return paymentEventHandler.handleResponse(jsonResponse: response);
  }
}
