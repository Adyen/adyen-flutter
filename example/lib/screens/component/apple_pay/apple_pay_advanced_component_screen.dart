// ignore_for_file: unused_local_variable

import 'package:adyen_checkout/adyen_checkout.dart';
import 'package:adyen_checkout_example/config.dart';
import 'package:adyen_checkout_example/repositories/adyen_apple_pay_component_repository.dart';
import 'package:adyen_checkout_example/settings/settings.dart';
import 'package:adyen_checkout_example/settings/settings_notifier.dart';
import 'package:adyen_checkout_example/utils/dialog_builder.dart';
import 'package:adyen_checkout_example/utils/provider.dart';
import 'package:flutter/material.dart';

class ApplePayAdvancedComponentScreen extends StatelessWidget {
  const ApplePayAdvancedComponentScreen({
    required this.repository,
    super.key,
  });

  final AdyenApplePayComponentRepository repository;
  static const _applePayShippingValue = 500;

  @override
  Widget build(BuildContext context) {
    final settings = Provider.read<SettingsNotifier>(context).value;
    return Scaffold(
      appBar: AppBar(title: const Text('Adyen Apple Pay component')),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 40),
              _buildAdyenApplePayAdvancedComponent(settings),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAdyenApplePayAdvancedComponent(Settings settings) {
    final ApplePayComponentConfiguration applePayComponentConfiguration =
        ApplePayComponentConfiguration(
      environment: Config.environment,
      clientKey: Config.clientKey,
      countryCode: settings.countryCode,
      amount: settings.amount,
      applePayConfiguration: _createApplePayConfiguration(settings),
    );

    return FutureBuilder<Map<String, dynamic>>(
      future: repository.fetchPaymentMethods(),
      builder:
          (BuildContext context, AsyncSnapshot<Map<String, dynamic>> snapshot) {
        if (snapshot.hasData) {
          final AdvancedCheckout advancedCheckout = AdvancedCheckout(
              onSubmit: repository.onSubmit,
              onAdditionalDetails: repository.onAdditionalDetailsMock);
          final paymentMethod = _extractPaymentMethod(snapshot.data!);

          return Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                style: TextStyle(fontSize: 20),
                "Advanced flow",
              ),
              const SizedBox(height: 8),
              AdyenApplePayComponent(
                configuration: applePayComponentConfiguration,
                paymentMethod: paymentMethod,
                checkout: advancedCheckout,
                loadingIndicator: const CircularProgressIndicator(),
                style: const ApplePayButtonStyle(
                  theme: ApplePayButtonTheme.whiteOutline,
                  type: ApplePayButtonType.book,
                ),
                width: 300,
                height: 56,
                onPaymentResult: (paymentResult) {
                  Navigator.pop(context);
                  DialogBuilder.showPaymentResultDialog(paymentResult, context);
                },
              ),
            ],
          );
        } else {
          return const SizedBox.shrink();
        }
      },
    );
  }

  ApplePayConfiguration _createApplePayConfiguration(Settings settings) {
    return ApplePayConfiguration(
      merchantId: Config.merchantId,
      merchantName: Config.merchantName,
      allowOnboarding: true,
      applePaySummaryItems: _buildApplePaySummaryItems(
        settings,
        shippingAmount: _applePayShippingValue,
      ),
      requiredShippingContactFields: [
        ApplePayContactField.name,
        ApplePayContactField.postalAddress,
      ],
      applePayShippingType: ApplePayShippingType.shipping,
      allowShippingContactEditing: true,
      supportsCouponCode: true,
      shippingMethods: _buildShippingMethods(settings),
      onSelectShippingContact: (contact, currentSummaryItems) =>
          _onSelectShippingContact(contact, currentSummaryItems, settings),
      onSelectShippingMethod: (method, currentSummaryItems) =>
          _onSelectShippingMethod(method, currentSummaryItems, settings),
      onChangeCouponCode: (couponCode, currentSummaryItems) =>
          _onChangeCouponCode(couponCode, currentSummaryItems, settings),
      onAuthorize: _onAuthorize,
    );
  }

  Future<ApplePayShippingContactUpdate> _onSelectShippingContact(
    ApplePayContact contact,
    List<ApplePaySummaryItem> currentSummaryItems,
    Settings settings,
  ) async {
    debugPrint('onSelectShippingContact: $contact');
    final shippingContactUpdate = ApplePayShippingContactUpdate(
      summaryItems: _buildApplePaySummaryItems(settings),
      shippingMethods: _buildShippingMethods(settings),
    );
    return shippingContactUpdate;
  }

  Future<ApplePayShippingMethodUpdate> _onSelectShippingMethod(
    ApplePayShippingMethod method,
    List<ApplePaySummaryItem> currentSummaryItems,
    Settings settings,
  ) async {
    debugPrint('onSelectShippingMethod: $method');
    final shippingMethodUpdate = ApplePayShippingMethodUpdate(
      summaryItems: _buildApplePaySummaryItems(
        settings,
        shippingAmount: method.amount.value,
      ),
    );
    return shippingMethodUpdate;
  }

  Future<ApplePayCouponCodeUpdate> _onChangeCouponCode(
    String couponCode,
    List<ApplePaySummaryItem> currentSummaryItems,
    Settings settings,
  ) async {
    debugPrint('onChangeCouponCode: $couponCode');
    final ApplePayCouponCodeUpdate couponCodeUpdate;
    if (couponCode.toUpperCase() == "SUMMER") {
      couponCodeUpdate = ApplePayCouponCodeUpdate(
        summaryItems: currentSummaryItems,
        errors: [
          ApplePayPaymentError(
            type: ApplePayPaymentErrorType.couponCode,
            localizedDescription: "Use SUMMER10 for the example discount.",
          ),
        ],
      );
    } else if (couponCode.toUpperCase() == "SUMMER10") {
      couponCodeUpdate = ApplePayCouponCodeUpdate(
        summaryItems: _buildApplePaySummaryItems(
          settings,
          discountAmount: 1000,
        ),
      );
    } else {
      couponCodeUpdate = ApplePayCouponCodeUpdate(
        summaryItems: _buildApplePaySummaryItems(settings),
      );
    }
    return couponCodeUpdate;
  }

  Future<ApplePayAuthorizationResult> _onAuthorize(
    ApplePayAuthorizedPayment payment,
  ) async {
    debugPrint('onAuthorize: $payment');
    final ApplePayAuthorizationResult authorizationResult;
    if (payment.shippingContact?.postalCode?.isEmpty ?? true) {
      authorizationResult = ApplePayAuthorizationResult.failure(
        errors: [
          ApplePayPaymentError(
            type: ApplePayPaymentErrorType.shippingAddress,
            field: ApplePayErrorField.postalCode,
            localizedDescription: "Postal code is required.",
          ),
        ],
      );
    } else {
      authorizationResult = const ApplePayAuthorizationResult.success();
    }
    return authorizationResult;
  }

  List<ApplePaySummaryItem> _buildApplePaySummaryItems(
    Settings settings, {
    int shippingAmount = _applePayShippingValue,
    int discountAmount = 0,
  }) {
    const productAAmount = 1000;
    const productBAmount = 2000;
    final totalAmount =
        productAAmount + productBAmount + shippingAmount - discountAmount;

    return [
      ApplePaySummaryItem(
        label: "Product A",
        amount: Amount(value: productAAmount, currency: settings.currency),
        type: ApplePaySummaryItemType.definite,
      ),
      ApplePaySummaryItem(
        label: "Product B",
        amount: Amount(value: productBAmount, currency: settings.currency),
        type: ApplePaySummaryItemType.definite,
      ),
      ApplePaySummaryItem(
        label: "Shipping",
        amount: Amount(value: shippingAmount, currency: settings.currency),
        type: ApplePaySummaryItemType.definite,
      ),
      ApplePaySummaryItem(
        label: "Discount",
        amount: Amount(value: -discountAmount, currency: settings.currency),
        type: ApplePaySummaryItemType.definite,
      ),
      ApplePaySummaryItem(
        label: "Total",
        amount: Amount(value: totalAmount, currency: settings.currency),
        type: ApplePaySummaryItemType.definite,
      ),
    ];
  }

  List<ApplePayShippingMethod> _buildShippingMethods(Settings settings) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return [
      ApplePayShippingMethod(
        label: "Standard shipping",
        detail: "DHL",
        amount:
            Amount(value: _applePayShippingValue, currency: settings.currency),
        identifier: "identifier 1",
        startDate: today.add(const Duration(days: 2)),
        endDate: today.add(const Duration(days: 5)),
      ),
      ApplePayShippingMethod(
        label: "Store pick up",
        detail: "Weekdays, from 9:00 am to 6:00 pm",
        amount: Amount(value: 0, currency: settings.currency),
        identifier: "identifier 2",
      ),
    ];
  }

  Map<String, dynamic> _extractPaymentMethod(
      Map<String, dynamic> paymentMethods) {
    if (paymentMethods.isEmpty) {
      return <String, String>{};
    }

    return paymentMethods["paymentMethods"].firstWhere(
      (paymentMethod) => paymentMethod["type"] == "applepay",
      orElse: () => throw Exception("Apple pay payment method not provided"),
    );
  }
}
