import 'dart:async';

import 'package:adyen_checkout/adyen_checkout.dart';
import 'package:adyen_checkout_example/config.dart';
import 'package:adyen_checkout_example/extensions/card_configuration_extension.dart';
import 'package:adyen_checkout_example/repositories/adyen_drop_in_repository.dart';
import 'package:adyen_checkout_example/repositories/config_repository.dart';
import 'package:adyen_checkout_example/settings/settings_notifier.dart';
import 'package:adyen_checkout_example/utils/dialog_builder.dart';
import 'package:adyen_checkout_example/utils/provider.dart';
import 'package:flutter/material.dart';

class DropInScreen extends StatefulWidget {
  const DropInScreen({
    required this.repository,
    required this.configRepository,
    super.key,
  });

  final AdyenDropInRepository repository;
  final ConfigRepository configRepository;

  @override
  State<DropInScreen> createState() => _DropInScreenState();
}

class _DropInScreenState extends State<DropInScreen> {
  // Prevent multiple Drop-in flows from starting at the same time.
  bool _isStartingDropIn = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Adyen Drop-in')),
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TextButton(
                onPressed: startDropInSessions,
                key: const Key('Drop-in sessions flow'),
                child: const Text("Drop-in sessions flow"),
              ),
              TextButton(
                onPressed: startDropInAdvancedFlow,
                key: const Key('Drop-in advanced flow'),
                child: const Text("Drop-in advanced flow"),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> startDropInSessions() async {
    if (_isStartingDropIn) {
      return;
    }

    setState(() => _isStartingDropIn = true);
    try {
      final Map<String, dynamic> sessionResponse =
          await widget.repository.fetchSession();
      final DropInConfiguration dropInConfiguration =
          await _createDropInConfiguration();
      final SessionCheckout sessionCheckout =
          await AdyenCheckout.session.create(
        sessionId: sessionResponse["id"],
        sessionData: sessionResponse["sessionData"],
        configuration: dropInConfiguration,
      );

      final PaymentResult paymentResult =
          await AdyenCheckout.session.startDropIn(
        dropInConfiguration: dropInConfiguration,
        checkout: sessionCheckout,
      );

      if (mounted) {
        DialogBuilder.showPaymentResultDialog(paymentResult, context);
      }
    } catch (error) {
      debugPrint(error.toString());
    } finally {
      setState(() => _isStartingDropIn = false);
    }
  }

  Future<void> startDropInAdvancedFlow() async {
    if (_isStartingDropIn) {
      return;
    }

    setState(() => _isStartingDropIn = true);
    try {
      final Map<String, dynamic> paymentMethodsResponse =
          await widget.repository.fetchPaymentMethods();
      final DropInConfiguration dropInConfiguration =
          await _createDropInConfiguration();
      final AdvancedCheckout advancedCheckout = AdvancedCheckout(
        onSubmit: widget.repository.onSubmit,
        onAdditionalDetails: widget.repository.onAdditionalDetails,
        partialPayment: PartialPayment(
          onCheckBalance: widget.repository.onCheckBalance,
          onRequestOrder: widget.repository.onRequestOrder,
          onCancelOrder: widget.repository.onCancelOrder,
        ),
      );

      final paymentResult = await AdyenCheckout.advanced.startDropIn(
        dropInConfiguration: dropInConfiguration,
        paymentMethods: paymentMethodsResponse,
        checkout: advancedCheckout,
      );

      if (mounted) {
        DialogBuilder.showPaymentResultDialog(paymentResult, context);
      }
    } catch (error) {
      debugPrint(error.toString());
    } finally {
      setState(() => _isStartingDropIn = false);
    }
  }

  Future<DropInConfiguration> _createDropInConfiguration() async {
    final settings = Provider.read<SettingsNotifier>(context).value;
    CardConfiguration cardsConfiguration = await _createCardConfiguration();

    ApplePayConfiguration applePayConfiguration = ApplePayConfiguration(
      merchantId: Config.merchantId,
      merchantName: Config.merchantName,
    );

    const GooglePayConfiguration googlePayConfiguration =
        GooglePayConfiguration(
      googlePayEnvironment: Config.googlePayEnvironment,
      shippingAddressRequired: true,
      billingAddressRequired: true,
    );

    //To support CashAppPay please add the AdyenCashAppPay product of the adyen-ios Swift package to your app target.
    final String returnUrl = await widget.repository.determineBaseReturnUrl();
    final CashAppPayConfiguration cashAppPayConfiguration =
        CashAppPayConfiguration(
      cashAppPayEnvironment: CashAppPayEnvironment.sandbox,
      returnUrl: returnUrl,
    );

    final StoredPaymentMethodConfiguration storedPaymentMethodConfiguration =
        StoredPaymentMethodConfiguration(
      showPreselectedStoredPaymentMethod: false,
      isRemoveStoredPaymentMethodEnabled: true,
      deleteStoredPaymentMethodCallback:
          widget.repository.deleteStoredPaymentMethod,
    );

    final DropInConfiguration dropInConfiguration = DropInConfiguration(
      environment: Config.environment,
      clientKey: Config.clientKey,
      countryCode: settings.countryCode,
      shopperLocale: settings.sdkShopperLocale,
      amount: settings.amount,
      cardConfiguration: cardsConfiguration,
      applePayConfiguration: applePayConfiguration,
      googlePayConfiguration: googlePayConfiguration,
      cashAppPayConfiguration: cashAppPayConfiguration,
      storedPaymentMethodConfiguration: storedPaymentMethodConfiguration,
    );

    return dropInConfiguration;
  }

  Future<CardConfiguration> _createCardConfiguration() async {
    final CardConfiguration cardConfiguration =
        await widget.configRepository.loadCardConfiguration();
    return cardConfiguration.copyWith(
      onBinLookup: _onBinLookup,
      onBinValue: _onBinValue,
    );
  }

  void _onBinLookup(List<BinLookupData> binLookupDataList) {
    // Bin lookup data based on bin value input. Supports co-branded cards.
    // for (final binLookupData in binLookupDataList) {
    //   debugPrint("Bin lookup data: brand:${binLookupData.brand}");
    // }
  }

  void _onBinValue(String binValue) {
    // Bin value entered by the shopper.
    // debugPrint("Bin value: $binValue");
  }
}
