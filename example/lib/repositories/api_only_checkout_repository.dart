import 'package:adyen_checkout/adyen_checkout.dart';
import 'package:adyen_checkout_example/config.dart';
import 'package:adyen_checkout_example/network/service.dart';
import 'package:adyen_checkout_example/settings/settings_notifier.dart';
import 'package:flutter/foundation.dart';

/// Backs the API-only (custom card / CSE) screen: it calls the payments
/// endpoint directly and resolves any returned action via the action-only
/// [AdyenCheckout.instance.handleAction].
class ApiOnlyCheckoutRepository {
  final Service service;
  final SettingsNotifier settingsNotifier;

  ApiOnlyCheckoutRepository({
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
      cardConfiguration: const CardConfiguration(
        showCardholderName: true,
        showStorePaymentMethod: false,
        showSupportedCardBrandLogos: true,
      ),
      googlePayConfiguration: defaultTargetPlatform == TargetPlatform.android
          ? GooglePayConfiguration(
              googlePayEnvironment: Config.googlePayEnvironment,
              countryCode: settings.countryCode,
              emailRequired: true,
            )
          : null,
      applePayConfiguration: defaultTargetPlatform == TargetPlatform.iOS &&
              Config.merchantId.isNotEmpty
          ? ApplePayConfiguration(
              merchantId: Config.merchantId,
              merchantName: Config.merchantName,
              amount: settings.amount,
              countryCode: settings.countryCode,
              applePaySummaryItems: [
                ApplePaySummaryItem(
                  label: Config.merchantName,
                  amount: settings.amount,
                  type: ApplePaySummaryItemType.definite,
                ),
              ],
              buttonStyle:
                  const ApplePayButtonStyle(type: ApplePayButtonType.buy),
              buttonWidth: 200,
              buttonHeight: 48,
            )
          : null,
    );
  }

  Future<AdditionalDetailsResult> onAdditionalDetails(
    ActionComponentData data,
  ) async {
    final response = await service.postPaymentsDetails(data.data);
    return AdditionalDetailsResult.completion(
      resultCode: response['resultCode'] as String? ?? 'Error',
    );
  }

  Future<AdvancedCheckoutResult> handleAction({
    required Map<String, dynamic> actionJson,
    required Future<AdditionalDetailsResult> Function(ActionComponentData data)
        onAdditionalDetails,
  }) =>
      AdyenCheckout.instance.handleAction(
        action: Action.fromJson(actionJson),
        configuration: buildConfiguration(),
        onAdditionalDetails: onAdditionalDetails,
      );
}
