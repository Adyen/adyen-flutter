import 'dart:async';

import 'package:adyen_checkout/adyen_checkout.dart';
import 'package:adyen_checkout_example/config.dart';
import 'package:adyen_checkout_example/network/service.dart';
import 'package:adyen_checkout_example/settings/settings_notifier.dart';
import 'package:flutter/foundation.dart';

/// Backs the API-only (custom card / CSE) screen: it calls the payments
/// endpoint directly and resolves any returned action via an action-only
/// checkout ([Checkout.setupActionOnly]).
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
      card: const CardConfiguration(
        showCardholderName: true,
        showStorePaymentMethod: false,
      ),
      googlePay: defaultTargetPlatform == TargetPlatform.android
          ? GooglePayConfiguration(
              googlePayEnvironment: Config.googlePayEnvironment,
              countryCode: settings.countryCode,
              isEmailRequired: true,
            )
          : null,
      applePay: defaultTargetPlatform == TargetPlatform.iOS &&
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
              buttonAppearance: const ApplePayButtonAppearance(
                buttonType: ApplePayButtonType.buy,
              ),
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

  /// Runs [actionJson] in an action-only checkout and completes with its result.
  ///
  /// The action-only API reports results through callbacks. This method bridges them to a future, so setup errors and
  /// action failures complete the future with a `CheckoutError`.
  Future<AdvancedCheckoutResult> handleAction({
    required Map<String, dynamic> actionJson,
    required AdditionalDetailsCallback onAdditionalDetails,
  }) async {
    final result = Completer<AdvancedCheckoutResult>();
    final checkout = await Checkout.setupActionOnly(
      configuration: buildConfiguration(),
      callbacks: ActionOnlyCheckoutCallbacks(
        onAdditionalDetails: onAdditionalDetails,
        onComplete: (advancedResult) => result.complete(advancedResult),
        onFailure: (error) => result.completeError(error),
      ),
    );
    checkout.handle(Action.fromJson(actionJson));
    return result.future;
  }
}
