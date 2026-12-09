import 'dart:io';

import 'package:adyen_checkout/adyen_checkout.dart';
import 'package:adyen_checkout_example/config.dart';
import 'package:adyen_checkout_example/network/service.dart';
import 'package:adyen_checkout_example/settings/settings.dart';
import 'package:adyen_checkout_example/settings/settings_notifier.dart';
import 'package:adyen_checkout_example/utils/payment_event_handler.dart';

class AdyenBaseRepository {
  AdyenBaseRepository({
    required this.service,
    required this.settingsNotifier,
  });

  final Service service;
  final SettingsNotifier settingsNotifier;
  final PaymentEventHandler paymentEventHandler = PaymentEventHandler();

  Settings get settings => settingsNotifier.value;

  Future<String> determineBaseReturnUrl() async {
    if (Platform.isAndroid) {
      return await AdyenCheckout.instance.getReturnUrl();
    } else if (Platform.isIOS) {
      return Config.iOSReturnUrl;
    } else {
      throw Exception("Unsupported platform");
    }
  }

  String determineChannel() {
    if (Platform.isAndroid) {
      return "Android";
    }

    if (Platform.isIOS) {
      return "iOS";
    }

    throw Exception("Unsupported platform");
  }
}
