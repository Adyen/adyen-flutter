import 'package:adyen_checkout/adyen_checkout.dart';
import 'package:adyen_checkout_example/config.dart';
import 'package:adyen_checkout_example/network/service.dart';
import 'package:adyen_checkout_example/settings/settings_notifier.dart';
import 'package:flutter/foundation.dart';

class SessionCheckoutRepository {
  final Service service;
  final SettingsNotifier settingsNotifier;

  SessionCheckoutRepository({
    required this.service,
    required this.settingsNotifier,
  });

  String get channel =>
      defaultTargetPlatform == TargetPlatform.iOS ? 'iOS' : 'Android';

  String determineReturnUrl({
    TargetPlatform? platform,
    bool isDropIn = false,
  }) {
    if ((platform ?? defaultTargetPlatform) == TargetPlatform.android) {
      return isDropIn ? Config.androidDropInReturnUrl : Config.androidReturnUrl;
    }
    return Config.iosReturnUrl;
  }

  CheckoutConfiguration buildConfiguration() {
    final settings = settingsNotifier.value;
    return CheckoutConfiguration(
      environment: Config.environment,
      clientKey: Config.clientKey,
      card: const CardConfiguration(
        showCardholderName: true,
        showStorePaymentMethod: false,
      ),
      googlePay: GooglePayConfiguration(
        googlePayEnvironment: Config.googlePayEnvironment,
        countryCode: settings.countryCode,
        isEmailRequired: true,
      ),
      applePay: ApplePayConfiguration(
        merchantId: Config.merchantId,
        merchantName: Config.merchantName,
        amount: settings.amount,
        countryCode: settings.countryCode,
        buttonAppearance: const ApplePayButtonAppearance(
          buttonType: ApplePayButtonType.buy,
        ),
      ),
    );
  }

  Future<SessionResponse> createSessionResponse({bool isDropIn = false}) async {
    final settings = settingsNotifier.value;
    final response = await service.createSession({
      'merchantAccount': Config.merchantAccount,
      'amount': settings.amount.toJson(),
      'countryCode': settings.countryCode,
      'shopperLocale': settings.shopperLocale,
      'returnUrl': determineReturnUrl(isDropIn: isDropIn),
      'lineItems': Config.lineItemsFor(settings.amount),
      'reference': 'flutter-session-${DateTime.now().millisecondsSinceEpoch}',
      'channel': channel,
    });
    return SessionResponse.fromJson(response);
  }

  Future<Checkout> setupCheckout({
    required CheckoutCallbacks callbacks,
    bool isDropIn = false,
  }) async {
    final sessionResponse = await createSessionResponse(isDropIn: isDropIn);
    return Checkout.setup(
      sessionResponse: sessionResponse,
      configuration: buildConfiguration(),
      callbacks: callbacks,
    );
  }
}
