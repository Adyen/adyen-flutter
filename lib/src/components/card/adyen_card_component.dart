import 'dart:convert';

import 'package:adyen_checkout/adyen_checkout.dart';
import 'package:adyen_checkout/src/components/card/card_advanced_component.dart';
import 'package:adyen_checkout/src/components/card/card_session_component.dart';
import 'package:adyen_checkout/src/logging/adyen_logger.dart';
import 'package:adyen_checkout/src/util/constants.dart';
import 'package:adyen_checkout/src/util/dto_mapper.dart';
import 'package:adyen_checkout/src/util/sdk_version_number_provider.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

class AdyenCardComponent extends StatelessWidget {
  static const double _androidSubmitButtonHeight = 72;
  static const double _iosSubmitButtonHeight = 74;

  final CardComponentConfiguration configuration;
  final Map<String, dynamic> paymentMethod;
  final Checkout checkout;
  final Future<void> Function(PaymentResult) onPaymentResult;
  final Set<Factory<OneSequenceGestureRecognizer>>? gestureRecognizers;

  /// Submits the payment from your own pay button.
  ///
  /// Required when [CardComponentConfiguration.showSubmitButton] is `false`.
  /// Use one controller for each component. Stored cards ignore the controller,
  /// because they always show the pay button of the SDK.
  final CheckoutController? controller;

  /// Called once the card form is valid and the payment is being submitted.
  ///
  /// Notification only. In the Advanced flow the payment itself is still made
  /// in [AdvancedCheckout.onSubmit], which is called right after this callback.
  /// In the Sessions flow the SDK makes the payment request internally.
  final VoidCallback? onPaymentStarted;
  final _isStoredPaymentMethodIndicator =
      Constants.isStoredPaymentMethodIndicator;
  final SdkVersionNumberProvider _sdkVersionNumberProvider =
      SdkVersionNumberProvider.instance;
  final AdyenLogger _adyenLogger = AdyenLogger.instance;

  AdyenCardComponent({
    super.key,
    required this.configuration,
    required this.paymentMethod,
    required this.checkout,
    required this.onPaymentResult,
    this.gestureRecognizers,
    this.controller,
    this.onPaymentStarted,
  }) {
    if (!_effectiveShowSubmitButton && controller == null) {
      throw ArgumentError(
        'A CheckoutController must be provided when showSubmitButton is false.',
      );
    }
  }

  bool get _isStoredPaymentMethod =>
      paymentMethod.containsKey(_isStoredPaymentMethodIndicator);

  bool get _isCustomPayButtonSupported => !_isStoredPaymentMethod;

  bool get _effectiveShowSubmitButton =>
      _isCustomPayButtonSupported ? configuration.showSubmitButton : true;

  CheckoutController? get _effectiveController =>
      _isCustomPayButtonSupported ? controller : null;

  void _logIfCustomPayButtonIgnored() {
    if (controller == null && configuration.showSubmitButton) {
      return;
    }
    if (_isStoredPaymentMethod) {
      _adyenLogger.print(
        'Custom pay button (CheckoutController and showSubmitButton: false) is not supported for stored card components. The SDK pay button will remain visible and the controller will not be attached.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: _sdkVersionNumberProvider.getSdkVersionNumber(),
      builder: (BuildContext context, AsyncSnapshot<String> snapshot) {
        if (snapshot.data != null) {
          final sdkVersionNumber = snapshot.data ?? "";
          return _buildCardFlowWidget(sdkVersionNumber);
        } else {
          return Container(
            height: _determineInitialHeight(configuration.cardConfiguration),
          );
        }
      },
    );
  }

  Widget _buildCardFlowWidget(String sdkVersionNumber) {
    return switch (checkout) {
      SessionCheckout it => _buildCardSessionFlowWidget(sdkVersionNumber, it),
      AdvancedCheckout it => _buildCardAdvancedFlowWidget(sdkVersionNumber, it),
    };
  }

  CardSessionComponent _buildCardSessionFlowWidget(
    String sdkVersionNumber,
    SessionCheckout sessionCheckout,
  ) {
    _logIfCustomPayButtonIgnored();
    final String encodedPaymentMethod = json.encode(paymentMethod);
    final double initialHeight =
        _determineInitialHeight(configuration.cardConfiguration);

    return CardSessionComponent(
      cardComponentConfiguration: configuration.toDTO(
        sdkVersionNumber,
        showSubmitButton: _effectiveShowSubmitButton,
      ),
      paymentMethod: encodedPaymentMethod,
      session: sessionCheckout.toDTO(),
      onPaymentResult: onPaymentResult,
      initialViewHeight: initialHeight,
      isStoredPaymentMethod: _isStoredPaymentMethod,
      controller: _effectiveController,
      gestureRecognizers: gestureRecognizers,
      onBinLookup: configuration.cardConfiguration.onBinLookup,
      onBinValue: configuration.cardConfiguration.onBinValue,
      onPaymentStarted: onPaymentStarted,
    );
  }

  CardAdvancedComponent _buildCardAdvancedFlowWidget(
    String sdkVersionNumber,
    AdvancedCheckout advancedCheckout,
  ) {
    _logIfCustomPayButtonIgnored();
    final initialHeight =
        _determineInitialHeight(configuration.cardConfiguration);
    final String encodedPaymentMethod = json.encode(paymentMethod);

    return CardAdvancedComponent(
      cardComponentConfiguration: configuration.toDTO(
        sdkVersionNumber,
        showSubmitButton: _effectiveShowSubmitButton,
      ),
      paymentMethod: encodedPaymentMethod,
      advancedCheckout: advancedCheckout,
      onPaymentResult: onPaymentResult,
      initialViewHeight: initialHeight,
      isStoredPaymentMethod: _isStoredPaymentMethod,
      controller: _effectiveController,
      gestureRecognizers: gestureRecognizers,
      onBinLookup: configuration.cardConfiguration.onBinLookup,
      onBinValue: configuration.cardConfiguration.onBinValue,
      onPaymentStarted: onPaymentStarted,
    );
  }

  double _determineInitialHeight(CardConfiguration cardConfiguration) {
    return switch (defaultTargetPlatform) {
      TargetPlatform.android =>
        _determineInitialAndroidViewHeight(cardConfiguration),
      TargetPlatform.iOS => _determineInitialIosViewHeight(cardConfiguration),
      _ => throw UnsupportedError('Unsupported platform view')
    };
  }

  double _determineInitialAndroidViewHeight(
      CardConfiguration cardConfiguration) {
    double androidViewHeight = 294;

    if (!_effectiveShowSubmitButton) {
      androidViewHeight -= _androidSubmitButtonHeight;
    }

    if (cardConfiguration.holderNameRequired) {
      androidViewHeight += 61;
    }

    if (cardConfiguration.showStorePaymentField) {
      androidViewHeight += 84;
    }

    if (cardConfiguration.addressMode == AddressMode.full) {
      androidViewHeight += 650;
    }

    if (cardConfiguration.addressMode == AddressMode.postalCode) {
      androidViewHeight += 61;
    }

    if (cardConfiguration.socialSecurityNumberFieldVisibility ==
        FieldVisibility.show) {
      androidViewHeight += 61;
    }

    if (cardConfiguration.kcpFieldVisibility == FieldVisibility.show) {
      androidViewHeight += 164;
    }

    return androidViewHeight;
  }

  double _determineInitialIosViewHeight(CardConfiguration cardConfiguration) {
    double iosViewHeight = 272;

    if (!_effectiveShowSubmitButton) {
      iosViewHeight -= _iosSubmitButtonHeight;
    }

    if (cardConfiguration.holderNameRequired) {
      iosViewHeight += 63;
    }

    if (cardConfiguration.showStorePaymentField) {
      iosViewHeight += 55;
    }

    if (cardConfiguration.addressMode != AddressMode.none) {
      iosViewHeight += 63;
    }

    if (cardConfiguration.socialSecurityNumberFieldVisibility ==
        FieldVisibility.show) {
      iosViewHeight += 63;
    }

    if (cardConfiguration.kcpFieldVisibility == FieldVisibility.show) {
      iosViewHeight += 63;
    }

    return iosViewHeight;
  }
}
