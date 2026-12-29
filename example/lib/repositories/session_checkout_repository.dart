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

  String determineReturnUrl({TargetPlatform? platform}) {
    if ((platform ?? defaultTargetPlatform) == TargetPlatform.android) {
      return Config.androidReturnUrl;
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

  Future<SessionResponse> createSessionResponse() async {
    final settings = settingsNotifier.value;
    final response = await service.createSession({
      'merchantAccount': Config.merchantAccount,
      'amount': settings.amount.toJson(),
      'countryCode': settings.countryCode,
      'shopperLocale': settings.shopperLocale,
      'returnUrl': determineReturnUrl(),
      'lineItems': Config.lineItemsFor(settings.amount),
      'reference': 'flutter-session-${DateTime.now().millisecondsSinceEpoch}',
      'channel': channel,
      // Uncomment to force 3DS through the web redirect instead of native 3DS2.
      // 'authenticationData': {
      //   'attemptAuthentication': 'always',
      //   'threeDSRequestData': {'nativeThreeDS': 'disabled'},
      // },
    });
    return SessionResponse.fromJson(response);
  }

  Future<Checkout> setupCheckout({
    required CheckoutCallbacks callbacks,
  }) async {
    final sessionResponse = await createSessionResponse();
    return Checkout.setup(
      sessionResponse: sessionResponse,
      configuration: buildConfiguration(),
      callbacks: callbacks,
    );
  }
}
