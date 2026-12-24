import 'dart:async';

import 'package:adyen_checkout/adyen_checkout.dart';
import 'package:adyen_checkout/src/generated/platform_api.g.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

RegularPaymentMethodDTO cardDto() =>
    RegularPaymentMethodDTO(id: 'scheme-1', type: 'scheme', name: 'Card');

RegularPaymentMethodDTO idealDto() =>
    RegularPaymentMethodDTO(id: 'ideal-1', type: 'ideal', name: 'iDEAL');

RegularPaymentMethod regularOfType(Checkout checkout, String type) =>
    checkout.paymentMethods.regular.firstWhere((method) => method.type == type);

/// Returns the error thrown by [call], or null when it completes normally.
Future<Object?> errorOf(Future<Object?> Function() call) async {
  try {
    await call();
    return null;
  } catch (error) {
    return error;
  }
}

/// A fake of the native host API. Every native call is recorded so tests can
/// assert on the arguments that reach the platform.
class FakeCheckoutHostApi extends CheckoutHostApi {
  int disposeCheckoutCount = 0;
  final List<String> disposedCheckoutIds = [];
  int clearActiveCheckoutCount = 0;
  bool failSetupsWithAlreadyActive = false;
  CheckoutConfigurationDTO? lastConfiguration;
  CheckoutCallbacksDTO? lastCallbacks;
  List<RegularPaymentMethodDTO> regularPaymentMethods = [cardDto()];
  List<StoredPaymentMethodDTO> storedPaymentMethods = [
    StoredPaymentMethodDTO(
      id: 'stored-1',
      type: 'scheme',
      name: 'Stored Card',
      card: StoredCardPaymentMethodDetailsDTO(
        brand: 'visa',
        lastFour: '1111',
        expiryMonth: '03',
        expiryYear: '30',
      ),
    ),
  ];

  bool paymentMethodAvailable = true;
  String? lastAvailabilityCheckoutId;
  String? lastAvailabilityPaymentMethodId;

  int handleActionCount = 0;

  /// The number of upcoming handleAction calls that fail with CheckoutAlreadyActive.
  int handleActionAlreadyActiveFailures = 0;
  String? lastActionJson;
  Object? handleActionError;
  Completer<void>? holdHandleAction;
  bool callAdditionalDetails = false;

  CheckoutLogLevelDTO? lastLogLevel;

  CheckoutCardDTO? lastEncryptedCard;
  String? lastEncryptedPublicKey;
  Object? encryptCardError;
  CheckoutEncryptorFieldDTO? lastEncryptedField;
  String? lastEncryptedFieldValue;
  Object? encryptFieldError;

  /// The (cardNumber, enableLuhnCheck) pairs that reached the native validator.
  final List<(String, bool)> cardNumberValidations = [];
  bool cardNumberValid = true;

  /// The (expiryMonth, expiryYear) pairs that reached the native validator.
  final List<(String, String)> expiryValidations = [];
  bool expiryValid = true;

  /// The (securityCode, cardBrand) pairs that reached the native validator.
  final List<(String, String?)> securityCodeValidations = [];
  bool securityCodeValid = true;

  @override
  Future<CheckoutSetupResultDTO> setupSession(
    SessionResponseDTO sessionResponse,
    CheckoutConfigurationDTO configuration,
    CheckoutCallbacksDTO callbacks,
  ) async {
    lastConfiguration = configuration;
    lastCallbacks = callbacks;
    if (failSetupsWithAlreadyActive) {
      throw PlatformException(code: CheckoutError.alreadyActiveCode);
    }
    return CheckoutSetupResultDTO(
      checkoutId: 'checkout-1',
      regularPaymentMethods: regularPaymentMethods,
      storedPaymentMethods: storedPaymentMethods,
    );
  }

  @override
  Future<void> disposeCheckout(String checkoutId) async {
    disposeCheckoutCount++;
    disposedCheckoutIds.add(checkoutId);
  }

  @override
  Future<void> clearActiveCheckout() async {
    clearActiveCheckoutCount++;
    failSetupsWithAlreadyActive = false;
  }

  @override
  Future<bool> isPaymentMethodAvailable(
    String checkoutId,
    String paymentMethodId,
  ) async {
    lastAvailabilityCheckoutId = checkoutId;
    lastAvailabilityPaymentMethodId = paymentMethodId;
    return paymentMethodAvailable;
  }

  @override
  Future<AdvancedCheckoutResultDTO> handleAction(
    String actionId,
    String actionJson,
    CheckoutConfigurationDTO configuration,
  ) async {
    handleActionCount++;
    lastActionJson = actionJson;
    if (handleActionAlreadyActiveFailures > 0) {
      handleActionAlreadyActiveFailures--;
      throw PlatformException(code: CheckoutError.alreadyActiveCode);
    }
    final error = handleActionError;
    if (error != null) throw error;
    final hold = holdHandleAction;
    if (hold != null) await hold.future;
    if (callAdditionalDetails) {
      await callActionOnlyApi('onAdditionalDetails', [
        actionId,
        ActionComponentDataDTO(dataJson: '{"details":{"token":"abc"}}'),
      ]);
    }
    return AdvancedCheckoutResultDTO(resultCode: 'Authorised');
  }

  @override
  Future<void> setLogLevel(CheckoutLogLevelDTO level) async {
    lastLogLevel = level;
  }

  @override
  Future<CheckoutEncryptedCardDTO> encryptCard(
    CheckoutCardDTO card,
    String publicKey,
  ) async {
    lastEncryptedCard = card;
    lastEncryptedPublicKey = publicKey;
    final error = encryptCardError;
    if (error != null) throw error;
    return CheckoutEncryptedCardDTO(encryptedCardNumber: 'encrypted-number');
  }

  @override
  Future<String> encryptField(
    CheckoutEncryptorFieldDTO field,
    String value,
    String publicKey,
  ) async {
    lastEncryptedField = field;
    lastEncryptedFieldValue = value;
    lastEncryptedPublicKey = publicKey;
    final error = encryptFieldError;
    if (error != null) throw error;
    return 'encrypted-field';
  }

  @override
  Future<bool> validateCardNumber(
    String cardNumber,
    bool enableLuhnCheck,
  ) async {
    cardNumberValidations.add((cardNumber, enableLuhnCheck));
    return cardNumberValid;
  }

  @override
  Future<bool> validateCardExpiryDate(
    String expiryMonth,
    String expiryYear,
  ) async {
    expiryValidations.add((expiryMonth, expiryYear));
    return expiryValid;
  }

  @override
  Future<bool> validateCardSecurityCode(
    String securityCode,
    String? cardBrand,
  ) async {
    securityCodeValidations.add((securityCode, cardBrand));
    return securityCodeValid;
  }

  @override
  Future<String> getThreeDS2SdkVersion() async => '2.4.4';
}

class FakeComponentHostApi extends ComponentHostApi {
  int disposeCount = 0;
  final List<String> disposedCheckoutIds = [];
  final List<String> disposedComponentIds = [];
  int submitCount = 0;
  String? submittedCheckoutId;
  String? submittedComponentId;

  @override
  Future<void> submit(String checkoutId, String componentId) async {
    submitCount++;
    submittedCheckoutId = checkoutId;
    submittedComponentId = componentId;
  }

  @override
  Future<void> dispose(String checkoutId, String componentId) async {
    disposeCount++;
    disposedCheckoutIds.add(checkoutId);
    disposedComponentIds.add(componentId);
  }
}

/// Calls a method of [ActionOnlyFlutterApi] as the native side would.
Future<Object?> callActionOnlyApi(
    String method, List<Object?> arguments) async {
  const codec = ActionOnlyFlutterApi.pigeonChannelCodec;
  final reply = Completer<ByteData?>();
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .handlePlatformMessage(
    'dev.flutter.pigeon.adyen_checkout.ActionOnlyFlutterApi.$method',
    codec.encodeMessage(arguments),
    reply.complete,
  );
  final decoded = codec.decodeMessage(await reply.future) as List<Object?>;
  return decoded.first;
}

/// Calls a method of [CheckoutCallbacksFlutterApi] as the native side would.
Future<Object?> callCheckoutCallbacksApi(
  String method,
  List<Object?> arguments,
) async {
  const codec = CheckoutCallbacksFlutterApi.pigeonChannelCodec;
  final reply = Completer<ByteData?>();
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .handlePlatformMessage(
    'dev.flutter.pigeon.adyen_checkout.CheckoutCallbacksFlutterApi.$method',
    codec.encodeMessage(arguments),
    reply.complete,
  );
  final decoded = codec.decodeMessage(await reply.future) as List<Object?>;
  return decoded.first;
}
