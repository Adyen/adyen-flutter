import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'common/model/action.dart';
import 'common/model/action_only_checkout.dart';
import 'common/model/checkout.dart';
import 'common/model/checkout_callbacks.dart';
import 'common/model/checkout_card.dart';
import 'common/model/checkout_configuration.dart';
import 'common/model/checkout_encrypted_card.dart';
import 'common/model/checkout_encryptor.dart';
import 'common/model/checkout_encryptor_error.dart';
import 'common/model/checkout_error.dart';
import 'common/model/checkout_log_level.dart';
import 'common/model/checkout_result_code.dart';
import 'common/model/checkout_results.dart';
import 'common/model/session_response.dart';
import 'generated/platform_api.g.dart';
import 'util/dto_mapper.dart';

Stream<CheckoutEventDTO> _nativeCheckoutEvents() => events();

const Set<String> _encryptorErrorCodes = {
  CheckoutEncryptorError.invalidCardCode,
  CheckoutEncryptorError.invalidPublicKeyCode,
  CheckoutEncryptorError.encryptionFailedCode,
};

final class CheckoutRuntime {
  static CheckoutRuntime? _sharedInstance;

  /// The runtime that the public API shares. It is created on first use.
  static CheckoutRuntime get instance => _sharedInstance ??= CheckoutRuntime();

  /// Replaces the shared runtime. Pass null to restore the default runtime.
  @visibleForTesting
  static set instance(CheckoutRuntime? runtime) => _sharedInstance = runtime;

  final CheckoutHostApi _checkoutHostApi;
  final ComponentHostApi _componentHostApi;
  final StreamController<CheckoutEventDTO> _eventController =
      StreamController<CheckoutEventDTO>.broadcast();
  _CheckoutRecord? _checkout;
  AdditionalDetailsCallback? _actionCallback;
  CheckoutError? _actionFailure;
  late final StreamSubscription<CheckoutEventDTO> _eventSubscription;
  int _idCounter = 0;

  CheckoutRuntime({
    CheckoutHostApi? checkoutHostApi,
    ComponentHostApi? componentHostApi,
    Stream<CheckoutEventDTO>? platformEvents,
  })  : _checkoutHostApi = checkoutHostApi ?? CheckoutHostApi(),
        _componentHostApi = componentHostApi ?? ComponentHostApi() {
    CheckoutCallbacksFlutterApi.setUp(_CheckoutCallbacksApi(this));
    ActionOnlyFlutterApi.setUp(_ActionOnlyApi(this));
    _eventSubscription =
        (platformEvents ?? _nativeCheckoutEvents()).listen(_handleEvent);
  }

  Stream<CheckoutEventDTO> get events => _eventController.stream;

  String nextComponentId() => _newId('component');

  bool requiresExternalController(String checkoutId) =>
      _recordFor(checkoutId)?.configuration.showSubmitButton == false;

  _CheckoutRecord? _recordFor(String checkoutId) {
    final record = _checkout;
    if (record == null || checkoutIdOf(record.checkout) != checkoutId) {
      return null;
    }
    return record;
  }

  Future<Checkout> setupSession({
    required SessionResponse sessionResponse,
    required CheckoutConfiguration configuration,
    required CheckoutCallbacks callbacks,
  }) =>
      _runSetup(() async {
        String? checkoutId;
        try {
          final result = await _checkoutHostApi.setupSession(
            sessionResponse.toDTO(),
            configuration.toDTO(),
            callbacks.toDTO(),
          );
          checkoutId = result.checkoutId;
          final checkout = createCheckout(
            id: result.checkoutId,
            paymentMethods: result.toPaymentMethods(),
            callbacks: callbacks,
            runtime: this,
          );
          _checkout = _CheckoutRecord.session(
            checkout: checkout,
            configuration: configuration,
          );
          return checkout;
        } catch (_) {
          if (checkoutId != null) _releaseNativeCheckout(checkoutId);
          rethrow;
        }
      });

  /// Creates an action-only checkout. Fails fast when another flow is already tracked. No native call is made.
  Future<ActionOnlyCheckout> setupActionOnly({
    required CheckoutConfiguration configuration,
    required ActionOnlyCheckoutCallbacks callbacks,
  }) async {
    _throwIfTrackedFlow();
    return createActionOnlyCheckout(
      configuration: configuration,
      callbacks: callbacks,
      runtime: this,
    );
  }

  // Runs a checkout setup. Fails fast when another flow is already tracked and
  // recovers once from a stale native checkout that still blocks setup
  // natively (e.g. after a hot restart or an interrupted action flow).
  Future<T> _runSetup<T>(Future<T> Function() setup) async {
    _throwIfTrackedFlow();
    return _recoverStaleCheckout(setup);
  }

  void _throwIfTrackedFlow() {
    if (_checkout != null || _actionCallback != null) {
      throw CheckoutError.alreadyActive();
    }
  }

  bool get _hasTrackedFlow => _checkout != null || _actionCallback != null;

  // Invokes [call] once, then clears stale native checkout state and retries
  // when the platform reports an active checkout that Dart no longer tracks.
  Future<T> _recoverStaleCheckout<T>(
    Future<T> Function() call, {
    bool Function()? hasTrackedFlow,
  }) async {
    try {
      return await call();
    } catch (error, stackTrace) {
      final checkoutError = _asCheckoutError(error, stackTrace);
      final tracked = (hasTrackedFlow ?? () => _hasTrackedFlow)();
      if (tracked || checkoutError.code != CheckoutError.alreadyActiveCode) {
        throw checkoutError;
      }
    }
    await _checkoutHostApi.clearActiveCheckout();
    try {
      return await call();
    } catch (error, stackTrace) {
      throw _asCheckoutError(error, stackTrace);
    }
  }

  Future<AdvancedCheckoutResult> handleAction({
    required Action action,
    required CheckoutConfiguration configuration,
    required AdditionalDetailsCallback onAdditionalDetails,
  }) async {
    _throwIfTrackedFlow();
    final actionId = _newId('action');
    _actionCallback = onAdditionalDetails;
    try {
      final result = await _recoverStaleCheckout(
        () => _checkoutHostApi.handleAction(
          actionId,
          jsonEncode(action.data),
          configuration.toDTO(),
        ),
        // The in-flight action owns _actionCallback, so only a live checkout
        // counts as tracked state for staleness detection.
        hasTrackedFlow: () => _checkout != null,
      );
      final failure = _actionFailure;
      _actionFailure = null;
      if (failure != null) throw failure;
      return AdvancedCheckoutResult(
        resultCode: CheckoutResultCode(result.resultCode),
      );
    } catch (error, stackTrace) {
      throw _asCheckoutError(error, stackTrace);
    } finally {
      _actionCallback = null;
      _actionFailure = null;
    }
  }

  /// Runs [action] for an action-only checkout and reports the outcome through [callbacks]. Never throws.
  void handleActionOnly({
    required Action action,
    required CheckoutConfiguration configuration,
    required ActionOnlyCheckoutCallbacks callbacks,
  }) {
    unawaited(
      handleAction(
        action: action,
        configuration: configuration,
        onAdditionalDetails: callbacks.onAdditionalDetails,
      ).then<void>(
        (result) => _invokeCallback(() {
          callbacks.onComplete?.call(result);
        }),
        onError: (Object error, StackTrace stackTrace) => _invokeCallback(() {
          callbacks.onFailure(_asCheckoutError(error, stackTrace));
        }),
      ),
    );
  }

  Future<CheckoutEncryptedCard> encryptCard({
    required CheckoutCard card,
    required String publicKey,
  }) async {
    try {
      return (await _checkoutHostApi.encryptCard(card.toDTO(), publicKey))
          .toModel();
    } catch (error, stackTrace) {
      throw _encryptorError(error, stackTrace);
    }
  }

  Future<String> encryptField({
    required CheckoutEncryptorField field,
    required String value,
    required String publicKey,
  }) async {
    try {
      return await _checkoutHostApi.encryptField(
        field.toDTO(),
        value,
        publicKey,
      );
    } catch (error, stackTrace) {
      throw _encryptorError(error, stackTrace);
    }
  }

  Future<bool> isPaymentMethodAvailable({
    required String checkoutId,
    required String paymentMethodId,
  }) async {
    if (_recordFor(checkoutId) == null) {
      throw const CheckoutError(
        code: CheckoutError.genericCode,
        message: 'The checkout is no longer active.',
      );
    }
    try {
      return await _checkoutHostApi.isPaymentMethodAvailable(
        checkoutId,
        paymentMethodId,
      );
    } catch (error, stackTrace) {
      throw _asCheckoutError(error, stackTrace);
    }
  }

  Future<bool> validateCardNumber({
    required String cardNumber,
    required bool enableLuhnCheck,
  }) =>
      _checkoutHostApi.validateCardNumber(cardNumber, enableLuhnCheck);

  Future<bool> validateCardExpiryDate({
    required String expiryMonth,
    required String expiryYear,
  }) async {
    if (!RegExp(r'^\d{2}$').hasMatch(expiryMonth) ||
        !RegExp(r'^\d{2}$').hasMatch(expiryYear)) {
      return false;
    }
    return _checkoutHostApi.validateCardExpiryDate(expiryMonth, expiryYear);
  }

  Future<bool> validateCardSecurityCode({
    required String securityCode,
    String? cardBrand,
  }) =>
      _checkoutHostApi.validateCardSecurityCode(securityCode, cardBrand);

  Future<String> getThreeDS2SdkVersion() =>
      _checkoutHostApi.getThreeDS2SdkVersion();

  Future<void> setLogLevel(CheckoutLogLevel level) async {
    try {
      await _checkoutHostApi.setLogLevel(level.toDTO());
    } catch (error, stackTrace) {
      throw _asCheckoutError(error, stackTrace);
    }
  }

  Future<void> startDropIn(String checkoutId) async {
    final record = _recordFor(checkoutId);
    if (record == null || record.disposed || record.terminal) {
      throw const CheckoutError(
        code: CheckoutError.genericCode,
        message: 'Drop-in cannot be started for this checkout.',
      );
    }
    try {
      await _checkoutHostApi.startDropIn(checkoutId);
    } catch (error, stackTrace) {
      throw _asCheckoutError(error, stackTrace);
    }
  }

  void disposeCheckout(String checkoutId) {
    final record = _recordFor(checkoutId);
    if (record == null || record.disposed) return;
    _checkout = null;
    markCheckoutDisposed(record.checkout);
    record.disposed = true;
    _releaseNativeCheckout(checkoutId);
  }

  void _releaseNativeCheckout(String checkoutId) {
    unawaited(_checkoutHostApi
        .disposeCheckout(checkoutId)
        .catchError((Object error, StackTrace stackTrace) {
      _reportError(error, stackTrace);
    }));
  }

  Future<void> submitComponent(String checkoutId, String componentId) =>
      _componentHostApi.submit(checkoutId, componentId);

  void disposeComponent(String checkoutId, String componentId) {
    unawaited(
      _componentHostApi.dispose(checkoutId, componentId).catchError(
            (Object error, StackTrace stackTrace) =>
                _reportError(error, stackTrace),
          ),
    );
  }

  void reportComponentFailure(String checkoutId, CheckoutError error) {
    _terminalFailure(checkoutId, error);
  }

  void _handleEvent(CheckoutEventDTO event) {
    if (!_eventController.isClosed) _eventController.add(event);
    switch (event.type) {
      case CheckoutEventTypeDTO.complete:
        _terminalComplete(event);
      case CheckoutEventTypeDTO.failure:
        _terminalFailure(
          event.checkoutId,
          CheckoutError(
            code: event.errorCode ?? CheckoutError.genericCode,
            message: event.errorMessage,
          ),
        );
      case CheckoutEventTypeDTO.binValue:
        _onBinValue(event);
      case CheckoutEventTypeDTO.binLookup:
        _onBinLookup(event);
      case CheckoutEventTypeDTO.componentReady:
      case CheckoutEventTypeDTO.resize:
        break;
    }
  }

  /// Returns the record for [checkoutId] only while it can still deliver
  /// card callbacks (not terminal and not disposed).
  _CheckoutRecord? _liveRecordFor(String checkoutId) {
    final record = _recordFor(checkoutId);
    if (record == null || record.terminal || record.disposed) return null;
    return record;
  }

  void _onBinValue(CheckoutEventDTO event) {
    final bin = event.binValue;
    final callback =
        _liveRecordFor(event.checkoutId)?.callbacks.card?.onBinChange;
    if (bin == null || callback == null) return;
    try {
      callback(bin);
    } catch (error, stackTrace) {
      _reportError(error, stackTrace);
    }
  }

  void _onBinLookup(CheckoutEventDTO event) {
    final data = event.mappedBinLookupData;
    final callback =
        _liveRecordFor(event.checkoutId)?.callbacks.card?.onBinLookup;
    if (data == null || callback == null) return;
    try {
      callback(data);
    } catch (error, stackTrace) {
      _reportError(error, stackTrace);
    }
  }

  void _terminalComplete(CheckoutEventDTO event) {
    final record = _recordFor(event.checkoutId);
    if (record == null || record.terminal || record.disposed) return;
    final resultCode = event.resultCode;
    final sessionId = event.sessionId;
    // A missing session result is valid: the native SDK does not always provide one.
    final sessionResult = event.sessionResult;
    if (resultCode == null || sessionId == null) {
      _terminalFailure(
        event.checkoutId,
        const CheckoutError(
          code: CheckoutError.genericCode,
          message: 'Native session completion returned incomplete data.',
        ),
      );
      return;
    }
    _completeRecord(
      record,
      () => record.callbacks.onComplete(
        CheckoutResult(
          resultCode: CheckoutResultCode(resultCode),
          sessionId: sessionId,
          sessionResult: sessionResult,
        ),
      ),
    );
  }

  void _terminalFailure(String checkoutId, CheckoutError error) {
    final record = _recordFor(checkoutId);
    if (record == null || record.terminal || record.disposed) return;
    _completeRecord(
      record,
      () => record.onFailure(error),
    );
  }

  void _completeRecord(_CheckoutRecord record, void Function() callback) {
    if (record.terminal || record.disposed) return;
    record.terminal = true;
    // Dispose before invoking the callback so merchants can start a new
    // checkout inside onComplete/onFailure without hitting CheckoutAlreadyActive.
    disposeCheckout(checkoutIdOf(record.checkout));
    try {
      callback();
    } catch (error, stackTrace) {
      _reportError(error, stackTrace);
    }
  }

  Future<BeforeSubmitResultDTO> _onBeforeSubmit(
    String checkoutId,
    BeforeSubmitDataDTO data,
  ) async {
    final record = _recordFor(checkoutId);
    final beforeSubmit = record?.callbacks.onBeforeSubmit;
    if (record == null || beforeSubmit == null) {
      return BeforeSubmitResultDTO(
        isAborted: false,
        data: data,
      );
    }
    try {
      return (await beforeSubmit(data.toModel())).toDTO();
    } catch (error, stackTrace) {
      _reportError(error, stackTrace);
      _terminalFailure(
        checkoutId,
        CheckoutError.callbackFailure(cause: error),
      );
      return BeforeSubmitResultDTO(isAborted: true);
    }
  }

  Future<AdditionalDetailsResultDTO> _onActionAdditionalDetails(
    String actionId,
    ActionComponentDataDTO data,
  ) async {
    final callback = _actionCallback;
    if (callback == null) {
      return AdditionalDetailsResultDTO(resultCode: 'Error');
    }
    try {
      return (await callback(data.fromDTO())).toDTO();
    } catch (error, stackTrace) {
      _reportError(error, stackTrace);
      _actionFailure = CheckoutError.callbackFailure(cause: error);
      return AdditionalDetailsResultDTO(resultCode: 'Error');
    }
  }

  Future<ApplePayShippingMethodUpdateDTO> _onApplePaySelectShippingMethod(
    String checkoutId,
    ApplePayShippingMethodDTO shippingMethod,
    List<ApplePaySummaryItemDTO> currentSummaryItems,
  ) async {
    final callback =
        _recordFor(checkoutId)?.callbacks.applePay?.onSelectShippingMethod;
    if (callback == null) {
      return ApplePayShippingMethodUpdateDTO(
        summaryItems: currentSummaryItems,
      );
    }
    try {
      return (await callback(
        shippingMethod.toModel(),
        currentSummaryItems.map((item) => item.toModel()).toList(),
      ))
          .toDTO();
    } catch (error, stackTrace) {
      _reportError(error, stackTrace);
      return ApplePayShippingMethodUpdateDTO(summaryItems: currentSummaryItems);
    }
  }

  Future<ApplePayShippingContactUpdateDTO> _onApplePaySelectShippingContact(
    String checkoutId,
    ApplePayContactDTO contact,
    List<ApplePaySummaryItemDTO> currentSummaryItems,
  ) async {
    final callback =
        _recordFor(checkoutId)?.callbacks.applePay?.onSelectShippingContact;
    if (callback == null) {
      return ApplePayShippingContactUpdateDTO(
        summaryItems: currentSummaryItems,
      );
    }
    try {
      return (await callback(
        contact.toModel(),
        currentSummaryItems.map((item) => item.toModel()).toList(),
      ))
          .toDTO();
    } catch (error, stackTrace) {
      _reportError(error, stackTrace);
      return ApplePayShippingContactUpdateDTO(
          summaryItems: currentSummaryItems);
    }
  }

  Future<ApplePayCouponCodeUpdateDTO> _onApplePayChangeCouponCode(
    String checkoutId,
    String couponCode,
    List<ApplePaySummaryItemDTO> currentSummaryItems,
  ) async {
    final callback =
        _recordFor(checkoutId)?.callbacks.applePay?.onChangeCouponCode;
    if (callback == null) {
      return ApplePayCouponCodeUpdateDTO(summaryItems: currentSummaryItems);
    }
    try {
      return (await callback(
        couponCode,
        currentSummaryItems.map((item) => item.toModel()).toList(),
      ))
          .toDTO();
    } catch (error, stackTrace) {
      _reportError(error, stackTrace);
      return ApplePayCouponCodeUpdateDTO(summaryItems: currentSummaryItems);
    }
  }

  Future<ApplePayPaymentMethodUpdateDTO> _onApplePaySelectPaymentMethod(
    String checkoutId,
    ApplePayPaymentMethodDTO paymentMethod,
    List<ApplePaySummaryItemDTO> currentSummaryItems,
  ) async {
    final callback =
        _recordFor(checkoutId)?.callbacks.applePay?.onSelectPaymentMethod;
    if (callback == null) {
      return ApplePayPaymentMethodUpdateDTO(summaryItems: currentSummaryItems);
    }
    try {
      return (await callback(
        paymentMethod.toModel(),
        currentSummaryItems.map((item) => item.toModel()).toList(),
      ))
          .toDTO();
    } catch (error, stackTrace) {
      _reportError(error, stackTrace);
      return ApplePayPaymentMethodUpdateDTO(summaryItems: currentSummaryItems);
    }
  }

  Future<ApplePayAuthorizationResultDTO> _onApplePayAuthorize(
    String checkoutId,
    ApplePayAuthorizedPaymentDTO payment,
  ) async {
    final callback = _recordFor(checkoutId)?.callbacks.applePay?.onAuthorize;
    if (callback == null) {
      return ApplePayAuthorizationResultDTO(isSuccess: true);
    }
    try {
      return (await callback(payment.toModel())).toDTO();
    } catch (error, stackTrace) {
      _reportError(error, stackTrace);
      return ApplePayAuthorizationResultDTO(
        isSuccess: false,
        errors: <ApplePayPaymentErrorDTO>[
          ApplePayPaymentErrorDTO(
            type: ApplePayPaymentErrorTypeDTO.unknown,
            localizedDescription: 'Apple Pay authorization failed.',
          ),
        ],
      );
    }
  }

  /// Runs a user callback and reports anything it throws, so that it never
  /// escapes as an unhandled asynchronous error.
  void _invokeCallback(void Function() callback) {
    try {
      callback();
    } catch (error, stackTrace) {
      _reportError(error, stackTrace);
    }
  }

  void _reportError(Object error, StackTrace stackTrace) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stackTrace,
        library: 'adyen_checkout',
      ),
    );
  }

  CheckoutError _asCheckoutError(Object error, StackTrace stackTrace) {
    if (error is CheckoutError) return error;
    if (error is PlatformException) {
      return CheckoutError(
        code: error.code,
        message: error.message,
        cause: error,
      );
    }
    _reportError(error, stackTrace);
    return CheckoutError(
      code: CheckoutError.genericCode,
      message: error.toString(),
      cause: error,
    );
  }

  CheckoutEncryptorError _encryptorError(Object error, StackTrace stackTrace) {
    if (error is CheckoutEncryptorError) return error;
    if (error is PlatformException) {
      return CheckoutEncryptorError(
        code: _encryptorErrorCodes.contains(error.code)
            ? error.code
            : CheckoutEncryptorError.encryptionFailedCode,
        message: error.message,
        cause: error,
      );
    }
    _reportError(error, stackTrace);
    return CheckoutEncryptorError(
      code: CheckoutEncryptorError.encryptionFailedCode,
      message: error.toString(),
      cause: error,
    );
  }

  String _newId(String prefix) =>
      '$prefix-${DateTime.now().microsecondsSinceEpoch}-${_idCounter++}';

  void dispose() {
    unawaited(_eventSubscription.cancel());
    unawaited(_eventController.close());
    CheckoutCallbacksFlutterApi.setUp(null);
    ActionOnlyFlutterApi.setUp(null);
  }
}

class _CheckoutRecord {
  final Checkout checkout;
  final CheckoutCallbacks callbacks;
  final CheckoutConfiguration configuration;
  bool terminal = false;
  bool disposed = false;

  _CheckoutRecord.session({
    required this.checkout,
    required this.configuration,
  }) : callbacks = checkoutCallbacksOf(checkout);

  void Function(CheckoutError) get onFailure => callbacks.onFailure;
}

class _CheckoutCallbacksApi extends CheckoutCallbacksFlutterApi {
  final CheckoutRuntime runtime;

  _CheckoutCallbacksApi(this.runtime);

  @override
  Future<BeforeSubmitResultDTO> onBeforeSubmit(
    String checkoutId,
    BeforeSubmitDataDTO data,
  ) =>
      runtime._onBeforeSubmit(checkoutId, data);

  @override
  Future<ApplePayShippingMethodUpdateDTO> onApplePaySelectShippingMethod(
    String checkoutId,
    ApplePayShippingMethodDTO shippingMethod,
    List<ApplePaySummaryItemDTO> currentSummaryItems,
  ) =>
      runtime._onApplePaySelectShippingMethod(
        checkoutId,
        shippingMethod,
        currentSummaryItems,
      );

  @override
  Future<ApplePayShippingContactUpdateDTO> onApplePaySelectShippingContact(
    String checkoutId,
    ApplePayContactDTO contact,
    List<ApplePaySummaryItemDTO> currentSummaryItems,
  ) =>
      runtime._onApplePaySelectShippingContact(
        checkoutId,
        contact,
        currentSummaryItems,
      );

  @override
  Future<ApplePayCouponCodeUpdateDTO> onApplePayChangeCouponCode(
    String checkoutId,
    String couponCode,
    List<ApplePaySummaryItemDTO> currentSummaryItems,
  ) =>
      runtime._onApplePayChangeCouponCode(
        checkoutId,
        couponCode,
        currentSummaryItems,
      );

  @override
  Future<ApplePayPaymentMethodUpdateDTO> onApplePaySelectPaymentMethod(
    String checkoutId,
    ApplePayPaymentMethodDTO paymentMethod,
    List<ApplePaySummaryItemDTO> currentSummaryItems,
  ) =>
      runtime._onApplePaySelectPaymentMethod(
        checkoutId,
        paymentMethod,
        currentSummaryItems,
      );

  @override
  Future<ApplePayAuthorizationResultDTO> onApplePayAuthorize(
    String checkoutId,
    ApplePayAuthorizedPaymentDTO payment,
  ) =>
      runtime._onApplePayAuthorize(checkoutId, payment);
}

class _ActionOnlyApi extends ActionOnlyFlutterApi {
  final CheckoutRuntime runtime;

  _ActionOnlyApi(this.runtime);

  @override
  Future<AdditionalDetailsResultDTO> onAdditionalDetails(
    String actionId,
    ActionComponentDataDTO data,
  ) =>
      runtime._onActionAdditionalDetails(actionId, data);
}
