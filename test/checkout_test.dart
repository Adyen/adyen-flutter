import 'dart:async';

import 'package:adyen_checkout/adyen_checkout.dart';
import 'package:adyen_checkout/src/checkout_controller.dart';
import 'package:adyen_checkout/src/checkout_runtime.dart';
import 'package:adyen_checkout/src/common/model/checkout.dart';
import 'package:adyen_checkout/src/components/platform/android_platform_view.dart';
import 'package:adyen_checkout/src/components/platform/ios_platform_view.dart';
import 'package:adyen_checkout/src/generated/platform_api.g.dart';
import 'package:flutter/cupertino.dart' show CupertinoActivityIndicator;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' hide Action;
import 'package:flutter_test/flutter_test.dart';

import 'support/fakes.dart';

String componentIdOf(IosPlatformView view) =>
    (view.creationParams as CheckoutPaymentViewParamsDTO).componentId;

String componentIdOfAndroid(AndroidPlatformView view) =>
    (view.creationParams as CheckoutPaymentViewParamsDTO).componentId;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakeCheckoutHostApi checkoutHostApi;
  late FakeComponentHostApi componentHostApi;
  late StreamController<CheckoutEventDTO> eventsController;
  late CheckoutRuntime runtime;

  setUp(() {
    checkoutHostApi = FakeCheckoutHostApi();
    componentHostApi = FakeComponentHostApi();
    eventsController = StreamController<CheckoutEventDTO>.broadcast();
    runtime = CheckoutRuntime(
      checkoutHostApi: checkoutHostApi,
      componentHostApi: componentHostApi,
      platformEvents: eventsController.stream,
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      SystemChannels.platform_views,
      (call) async => null,
    );
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform_views, null);
    runtime.dispose();
    await eventsController.close();
  });

  const sessionResponse = SessionResponse(
    id: 'session-1',
    sessionData: 'session-data',
  );

  CheckoutCallbacks defaultCallbacks() => CheckoutCallbacks(
        onComplete: (result) {},
        onFailure: (error) {},
        onBeforeSubmit: (data) async => BeforeSubmitResult.proceed(data: data),
      );

  Future<Checkout> setUpSession({
    CheckoutConfiguration configuration = const CheckoutConfiguration(
      environment: Environment.test,
      clientKey: 'test_key',
    ),
    CheckoutCallbacks? callbacks,
  }) =>
      runtime.setupSession(
        sessionResponse: sessionResponse,
        configuration: configuration,
        callbacks: callbacks ?? defaultCallbacks(),
      );

  Future<ActionOnlyCheckout> setUpActionOnly({
    required void Function(CheckoutError error) onFailure,
    void Function(AdvancedCheckoutResult result)? onComplete,
    AdditionalDetailsCallback? onAdditionalDetails,
  }) =>
      runtime.setupActionOnly(
        configuration: const CheckoutConfiguration(
          environment: Environment.test,
          clientKey: 'test_key',
        ),
        callbacks: ActionOnlyCheckoutCallbacks(
          onAdditionalDetails: onAdditionalDetails ??
              (data) async => const AdditionalDetailsResult.completion(
                    resultCode: 'Authorised',
                  ),
          onFailure: onFailure,
          onComplete: onComplete,
        ),
      );

  Action action() => Action(type: 'threeDS2', data: const {'token': 'abc'});

  CheckoutEventDTO completeEvent(String checkoutId) => CheckoutEventDTO(
        type: CheckoutEventTypeDTO.complete,
        checkoutId: checkoutId,
        resultCode: 'Authorised',
        sessionId: 'session-1',
        sessionResult: 'session-result',
      );

  group('payment methods', () {
    test('payment methods preserve regular and stored order', () async {
      checkoutHostApi.regularPaymentMethods = [
        idealDto(),
        cardDto(),
      ];
      checkoutHostApi.storedPaymentMethods = [
        StoredPaymentMethodDTO(id: 'one', type: 'scheme', name: 'Stored one'),
        StoredPaymentMethodDTO(id: 'two', type: 'scheme', name: 'Stored two'),
      ];
      final checkout = await setUpSession();
      final methods = checkout.paymentMethods;

      expect(methods.regular.map((method) => method.type), ['ideal', 'scheme']);
      expect(methods.stored.map((method) => method.id), ['one', 'two']);
      expect(
        () => methods.regular.add(methods.regular.first),
        throwsUnsupportedError,
      );
      expect(
        () => methods.stored.add(methods.stored.first),
        throwsUnsupportedError,
      );
      checkout.dispose();
    });

    test('card payment methods are typed with brands and funding source',
        () async {
      checkoutHostApi.regularPaymentMethods = [
        RegularPaymentMethodDTO(
          id: 'scheme-1',
          type: 'scheme',
          name: 'Card',
          card: CardPaymentMethodDetailsDTO(
            brands: ['visa', 'mc'],
            fundingSource: 'credit',
          ),
        ),
      ];
      final checkout = await setUpSession();
      final card = checkout.paymentMethods.regular.single;

      expect(card, isA<CardPaymentMethod>());
      final cardMethod = card as CardPaymentMethod;
      expect(cardMethod.id, 'scheme-1');
      expect(cardMethod.type, 'scheme');
      expect(cardMethod.name, 'Card');
      expect(cardMethod.brands, [CardBrand.visa, CardBrand.mastercard]);
      expect(cardMethod.fundingSource, CardFundingSource.credit);
      expect(
          () => cardMethod.brands.add(CardBrand.visa), throwsUnsupportedError);
      checkout.dispose();
    });

    test('card payment method without funding source has no funding source',
        () async {
      checkoutHostApi.regularPaymentMethods = [
        RegularPaymentMethodDTO(
          id: 'scheme-1',
          type: 'scheme',
          name: 'Card',
          card: CardPaymentMethodDetailsDTO(brands: ['visa']),
        ),
      ];
      final checkout = await setUpSession();
      final cardMethod =
          checkout.paymentMethods.regular.single as CardPaymentMethod;

      expect(cardMethod.fundingSource, isNull);
      expect(cardMethod.brands, [CardBrand.visa]);
      checkout.dispose();
    });

    test('other regular payment methods are not card payment methods',
        () async {
      checkoutHostApi.regularPaymentMethods = [idealDto()];
      final checkout = await setUpSession();
      final ideal = checkout.paymentMethods.regular.single;

      expect(ideal, isA<RegularPaymentMethod>());
      expect(ideal, isNot(isA<CardPaymentMethod>()));
      expect(ideal.id, 'ideal-1');
      expect(ideal.type, PaymentMethodTypes.ideal);
      expect(ideal.name, 'iDEAL');
      checkout.dispose();
    });

    test('stored cards are typed with brand and expiry details', () async {
      final checkout = await setUpSession();
      final stored = checkout.paymentMethods.stored.single;

      expect(stored, isA<StoredCardPaymentMethod>());
      final storedCard = stored as StoredCardPaymentMethod;
      expect(storedCard.id, 'stored-1');
      expect(storedCard.brand, CardBrand.visa);
      expect(storedCard.lastFour, '1111');
      expect(storedCard.expiryMonth, '03');
      expect(storedCard.expiryYear, '30');
      checkout.dispose();
    });

    test('other stored payment methods are not stored cards', () async {
      checkoutHostApi.storedPaymentMethods = [
        StoredPaymentMethodDTO(id: 'wallet-1', type: 'paypal', name: 'PayPal'),
      ];
      final checkout = await setUpSession();
      final stored = checkout.paymentMethods.stored.single;

      expect(stored, isA<StoredPaymentMethod>());
      expect(stored, isNot(isA<StoredCardPaymentMethod>()));
      expect(stored.id, 'wallet-1');
      checkout.dispose();
    });

    test('empty payment method ids fail setup and release the native checkout',
        () async {
      checkoutHostApi.regularPaymentMethods = [
        RegularPaymentMethodDTO(id: '', type: 'scheme', name: 'Card'),
      ];

      await expectLater(
        setUpSession(),
        throwsA(isA<CheckoutError>()),
      );

      expect(checkoutHostApi.disposedCheckoutIds, ['checkout-1']);
    });

    test('isPaymentMethodAvailable passes the checkout and payment method ids',
        () async {
      checkoutHostApi.paymentMethodAvailable = false;
      final checkout = await setUpSession();
      final method = checkout.paymentMethods.regular.single;

      expect(await checkout.isPaymentMethodAvailable(method), false);
      expect(
        checkoutHostApi.lastAvailabilityCheckoutId,
        checkoutIdOf(checkout),
      );
      expect(checkoutHostApi.lastAvailabilityPaymentMethodId, 'scheme-1');

      checkout.dispose();
      expect(
        await errorOf(() => checkout.isPaymentMethodAvailable(method)),
        isA<CheckoutError>(),
      );
    });

    test('isPaymentMethodAvailable returns true for an available method',
        () async {
      final checkout = await setUpSession();

      expect(
        await checkout.isPaymentMethodAvailable(
          checkout.paymentMethods.regular.single,
        ),
        true,
      );
      checkout.dispose();
    });
  });

  group('session setup', () {
    test('session setup returns typed checkout and disposes idempotently',
        () async {
      final checkout = await setUpSession();

      expect(checkout, isA<Checkout>());
      expect(checkout.paymentMethods.regular.single.type, 'scheme');
      expect(checkout.paymentMethods.stored.single.id, 'stored-1');

      checkout.dispose();
      checkout.dispose();
      expect(checkout.isDisposed, true);
      expect(checkoutHostApi.disposeCheckoutCount, 1);
    });

    test('failed session setup releases the native checkout it created',
        () async {
      checkoutHostApi.regularPaymentMethods = [
        RegularPaymentMethodDTO(id: '', type: 'scheme', name: 'Card'),
      ];

      await expectLater(
        setUpSession(),
        throwsA(isA<CheckoutError>()),
      );

      expect(checkoutHostApi.disposedCheckoutIds, ['checkout-1']);
    });

    test('setup recovers a stale native checkout once', () async {
      checkoutHostApi.failSetupsWithAlreadyActive = true;

      final checkout = await setUpSession();

      expect(checkout, isA<Checkout>());
      expect(checkoutHostApi.clearActiveCheckoutCount, 1);
      expect(checkoutHostApi.failSetupsWithAlreadyActive, false);
    });

    test('setup throws alreadyActive while a checkout is tracked', () async {
      await setUpSession();

      await expectLater(
        setUpSession(),
        throwsA(isA<CheckoutError>().having(
          (error) => error.code,
          'code',
          CheckoutError.alreadyActiveCode,
        )),
      );
      expect(checkoutHostApi.clearActiveCheckoutCount, 0);
    });

    test('terminal callback can set up a new checkout', () async {
      Checkout? nextCheckout;
      CheckoutError? setupError;
      final checkout = await setUpSession(
        callbacks: CheckoutCallbacks(
          onComplete: (result) {
            unawaited(() async {
              try {
                nextCheckout = await setUpSession();
              } on CheckoutError catch (error) {
                setupError = error;
              }
            }());
          },
          onFailure: (error) {},
        ),
      );

      eventsController.add(completeEvent(checkoutIdOf(checkout)));
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      expect(setupError, isNull);
      expect(nextCheckout, isA<Checkout>());
    });

    test('terminal completion disposes checkout and invokes callback',
        () async {
      CheckoutResult? completedWith;
      final checkout = await setUpSession(
        callbacks: CheckoutCallbacks(
          onComplete: (result) => completedWith = result,
          onFailure: (error) {},
        ),
      );

      eventsController.add(completeEvent(checkoutIdOf(checkout)));
      await Future<void>.delayed(Duration.zero);

      expect(completedWith?.resultCode, CheckoutResultCode.authorised);
      expect(completedWith?.sessionId, 'session-1');
      expect(completedWith?.sessionResult, 'session-result');
      expect(checkout.isDisposed, true);
      expect(checkoutHostApi.disposeCheckoutCount, 1);
    });

    test('completion without a session result still completes', () async {
      CheckoutResult? completedWith;
      final checkout = await setUpSession(
        callbacks: CheckoutCallbacks(
          onComplete: (result) => completedWith = result,
          onFailure: (error) {},
        ),
      );

      eventsController.add(CheckoutEventDTO(
        type: CheckoutEventTypeDTO.complete,
        checkoutId: checkoutIdOf(checkout),
        resultCode: 'Refused',
        sessionId: 'session-1',
      ));
      await Future<void>.delayed(Duration.zero);

      expect(completedWith?.resultCode, CheckoutResultCode.refused);
      expect(completedWith?.sessionResult, isNull);
      expect(checkout.isDisposed, true);
    });

    test('completion without a result code fails the checkout', () async {
      CheckoutError? receivedError;
      final checkout = await setUpSession(
        callbacks: CheckoutCallbacks(
          onComplete: (result) {},
          onFailure: (error) => receivedError = error,
        ),
      );

      eventsController.add(CheckoutEventDTO(
        type: CheckoutEventTypeDTO.complete,
        checkoutId: checkoutIdOf(checkout),
        sessionId: 'session-1',
      ));
      await Future<void>.delayed(Duration.zero);

      expect(receivedError?.code, CheckoutError.genericCode);
      expect(checkout.isDisposed, true);
    });

    test('terminal failure disposes checkout and invokes callback', () async {
      CheckoutError? receivedError;
      final checkout = await setUpSession(
        callbacks: CheckoutCallbacks(
          onComplete: (result) {},
          onFailure: (error) => receivedError = error,
        ),
      );

      eventsController.add(CheckoutEventDTO(
        type: CheckoutEventTypeDTO.failure,
        checkoutId: checkoutIdOf(checkout),
        errorCode: CheckoutError.cancelledCode,
        errorMessage: 'Payment cancelled.',
      ));
      await Future<void>.delayed(Duration.zero);

      expect(receivedError?.code, CheckoutError.cancelledCode);
      expect(receivedError?.message, 'Payment cancelled.');
      expect(checkout.isDisposed, true);
      expect(checkoutHostApi.disposeCheckoutCount, 1);
    });
  });

  group('action-only checkout', () {
    test('setupActionOnly makes no native call', () async {
      final actionOnly = await setUpActionOnly(onFailure: (error) {});

      expect(actionOnly, isA<ActionOnlyCheckout>());
      expect(checkoutHostApi.handleActionCount, 0);
    });

    test('setupActionOnly throws alreadyActive while a checkout is tracked',
        () async {
      await setUpSession();

      await expectLater(
        setUpActionOnly(onFailure: (error) {}),
        throwsA(isA<CheckoutError>().having(
          (error) => error.code,
          'code',
          CheckoutError.alreadyActiveCode,
        )),
      );
    });

    test('handle reports the native result through onComplete', () async {
      final results = <AdvancedCheckoutResult>[];
      final failures = <CheckoutError>[];
      final actionOnly = await setUpActionOnly(
        onComplete: results.add,
        onFailure: failures.add,
      );

      actionOnly.handle(action());
      await Future<void>.delayed(const Duration(milliseconds: 10));

      expect(results.single.resultCode, CheckoutResultCode.authorised);
      expect(failures, isEmpty);
      expect(checkoutHostApi.handleActionCount, 1);
      expect(checkoutHostApi.lastActionJson, contains('"token":"abc"'));
    });

    test('handle reports native failures through onFailure', () async {
      checkoutHostApi.handleActionError =
          PlatformException(code: 'Generic', message: 'boom');
      final results = <AdvancedCheckoutResult>[];
      final failures = <CheckoutError>[];
      final actionOnly = await setUpActionOnly(
        onComplete: results.add,
        onFailure: failures.add,
      );

      actionOnly.handle(action());
      await Future<void>.delayed(const Duration(milliseconds: 10));

      expect(results, isEmpty);
      expect(failures.single.code, CheckoutError.genericCode);
      expect(failures.single.message, 'boom');
    });

    test('a throwing onAdditionalDetails is reported through onFailure',
        () async {
      final originalOnError = FlutterError.onError;
      final errors = <FlutterErrorDetails>[];
      FlutterError.onError = errors.add;
      addTearDown(() => FlutterError.onError = originalOnError);
      checkoutHostApi.callAdditionalDetails = true;
      final results = <AdvancedCheckoutResult>[];
      final failures = <CheckoutError>[];
      final actionOnly = await setUpActionOnly(
        onAdditionalDetails: (data) async => throw StateError('boom'),
        onComplete: results.add,
        onFailure: failures.add,
      );

      actionOnly.handle(action());
      await Future<void>.delayed(const Duration(milliseconds: 10));

      expect(results, isEmpty);
      expect(failures.single.code, CheckoutError.callbackFailureCode);
      expect(errors, isNotEmpty);
    });

    test('handle while another action is in progress reports alreadyActive',
        () async {
      final hold = Completer<void>();
      checkoutHostApi.holdHandleAction = hold;
      final results = <AdvancedCheckoutResult>[];
      final failures = <CheckoutError>[];
      final actionOnly = await setUpActionOnly(
        onComplete: results.add,
        onFailure: failures.add,
      );

      actionOnly.handle(action());
      actionOnly.handle(action());
      await Future<void>.delayed(const Duration(milliseconds: 10));

      expect(failures.single.code, CheckoutError.alreadyActiveCode);
      expect(checkoutHostApi.handleActionCount, 1);

      hold.complete();
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(results.single.resultCode, CheckoutResultCode.authorised);
    });
  });

  group('action-only handle with other flows', () {
    test('handle while a session checkout is tracked reports alreadyActive',
        () async {
      final failures = <CheckoutError>[];
      final results = <AdvancedCheckoutResult>[];
      final actionOnly = await setUpActionOnly(
        onComplete: results.add,
        onFailure: failures.add,
      );
      await setUpSession();

      actionOnly.handle(action());
      await Future<void>.delayed(const Duration(milliseconds: 10));

      expect(failures.single.code, CheckoutError.alreadyActiveCode);
      expect(checkoutHostApi.handleActionCount, 0);
      expect(results, isEmpty);
    });

    test('handle recovers once from a stale native checkout and completes',
        () async {
      checkoutHostApi.handleActionAlreadyActiveFailures = 1;
      final failures = <CheckoutError>[];
      final results = <AdvancedCheckoutResult>[];
      final actionOnly = await setUpActionOnly(
        onComplete: results.add,
        onFailure: failures.add,
      );

      actionOnly.handle(action());
      await Future<void>.delayed(const Duration(milliseconds: 10));

      expect(checkoutHostApi.clearActiveCheckoutCount, 1);
      expect(checkoutHostApi.handleActionCount, 2);
      expect(results.single.resultCode, CheckoutResultCode.authorised);
      expect(failures, isEmpty);
    });

    test('a throwing onComplete is reported and does not call onFailure',
        () async {
      final originalOnError = FlutterError.onError;
      final errors = <FlutterErrorDetails>[];
      FlutterError.onError = errors.add;
      addTearDown(() => FlutterError.onError = originalOnError);
      final failures = <CheckoutError>[];
      final unhandled = <Object>[];

      await runZonedGuarded(() async {
        final actionOnly = await setUpActionOnly(
          onComplete: (result) => throw StateError('boom'),
          onFailure: failures.add,
        );
        actionOnly.handle(action());
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }, (error, stackTrace) => unhandled.add(error));

      expect(errors.single.exception, isA<StateError>());
      expect(failures, isEmpty);
      expect(unhandled, isEmpty);
    });

    test('a throwing onFailure is reported without an unhandled async error',
        () async {
      final originalOnError = FlutterError.onError;
      final errors = <FlutterErrorDetails>[];
      FlutterError.onError = errors.add;
      addTearDown(() => FlutterError.onError = originalOnError);
      checkoutHostApi.handleActionError =
          PlatformException(code: 'Generic', message: 'boom');
      final unhandled = <Object>[];

      await runZonedGuarded(() async {
        final actionOnly = await setUpActionOnly(
          onFailure: (error) => throw StateError('callback boom'),
        );
        actionOnly.handle(action());
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }, (error, stackTrace) => unhandled.add(error));

      expect(errors.single.exception, isA<StateError>());
      expect(unhandled, isEmpty);
    });
  });

  group('encryption and utilities', () {
    test('encryptCard returns the encrypted fields', () async {
      final encrypted = await runtime.encryptCard(
        card: const CheckoutCard(
          number: '4111111111111111',
          expiryMonth: '03',
          expiryYear: '30',
          securityCode: '737',
        ),
        publicKey: 'key',
      );

      expect(encrypted.encryptedCardNumber, 'encrypted-number');
      expect(checkoutHostApi.lastEncryptedCard?.number, '4111111111111111');
      expect(checkoutHostApi.lastEncryptedCard?.securityCode, '737');
      expect(checkoutHostApi.lastEncryptedPublicKey, 'key');
    });

    test('encryptField passes the field and value and returns the result',
        () async {
      final encrypted = await runtime.encryptField(
        field: CheckoutEncryptorField.securityCode,
        value: '737',
        publicKey: 'key',
      );

      expect(encrypted, 'encrypted-field');
      expect(
        checkoutHostApi.lastEncryptedField,
        CheckoutEncryptorFieldDTO.securityCode,
      );
      expect(checkoutHostApi.lastEncryptedFieldValue, '737');
      expect(checkoutHostApi.lastEncryptedPublicKey, 'key');
    });

    test('known encryptor error codes keep their code and cause', () async {
      final platformError = PlatformException(
        code: CheckoutEncryptorError.invalidPublicKeyCode,
        message: 'Invalid key.',
      );
      checkoutHostApi.encryptCardError = platformError;

      final error = await errorOf(() => runtime.encryptCard(
            card: const CheckoutCard(number: '4111'),
            publicKey: 'bad',
          ));

      expect(
        error,
        isA<CheckoutEncryptorError>()
            .having(
              (error) => error.code,
              'code',
              CheckoutEncryptorError.invalidPublicKeyCode,
            )
            .having((error) => error.message, 'message', 'Invalid key.')
            .having((error) => error.cause, 'cause', platformError),
      );
    });

    test('unknown platform error codes map to EncryptionFailed', () async {
      final platformError = PlatformException(code: 'SomethingElse');
      checkoutHostApi.encryptFieldError = platformError;

      final error = await errorOf(() => runtime.encryptField(
            field: CheckoutEncryptorField.cardNumber,
            value: '4111',
            publicKey: 'key',
          ));

      expect(
        error,
        isA<CheckoutEncryptorError>()
            .having(
              (error) => error.code,
              'code',
              CheckoutEncryptorError.encryptionFailedCode,
            )
            .having((error) => error.cause, 'cause', platformError),
      );
    });

    test('non-platform encryptor errors map to EncryptionFailed', () async {
      final originalOnError = FlutterError.onError;
      FlutterError.onError = (_) {};
      addTearDown(() => FlutterError.onError = originalOnError);
      checkoutHostApi.encryptFieldError = StateError('boom');

      final error = await errorOf(() => runtime.encryptField(
            field: CheckoutEncryptorField.cardNumber,
            value: '4111',
            publicKey: 'key',
          ));

      expect(
        error,
        isA<CheckoutEncryptorError>().having(
          (error) => error.code,
          'code',
          CheckoutEncryptorError.encryptionFailedCode,
        ),
      );
    });

    test('card data and encrypted values are redacted in toString', () {
      const card =
          CheckoutCard(number: '4111111111111111', securityCode: '737');
      const encrypted = CheckoutEncryptedCard(encryptedCardNumber: 'secret');

      expect(card.toString(), isNot(contains('4111')));
      expect(card.toString(), isNot(contains('737')));
      expect(encrypted.toString(), isNot(contains('secret')));
    });

    test('setLogLevel passes the level to the native SDK', () async {
      await runtime.setLogLevel(CheckoutLogLevel.verbose);
      expect(checkoutHostApi.lastLogLevel, CheckoutLogLevelDTO.verbose);

      await runtime.setLogLevel(CheckoutLogLevel.off);
      expect(checkoutHostApi.lastLogLevel, CheckoutLogLevelDTO.off);
    });

    test('utility methods validate expiry format', () async {
      expect(
        await runtime.validateCardExpiryDate(
          expiryMonth: '01',
          expiryYear: '2030',
        ),
        false,
      );
      expect(
        await runtime.validateCardExpiryDate(
          expiryMonth: '01',
          expiryYear: '30',
        ),
        true,
      );
    });
  });

  group('open value types', () {
    test('card brands compare by txVariant', () {
      expect(CardBrand.visa, const CardBrand('visa'));
      expect(CardBrand.visa.hashCode, const CardBrand('visa').hashCode);
      expect(CardBrand.visa == CardBrand.mastercard, false);
      expect(CardBrand.visa.toString(), 'CardBrand(visa)');
      final brands = <CardBrand>{CardBrand.visa}..add(const CardBrand('visa'));
      expect(brands, hasLength(1));
      expect(CardBrand.mastercard.txVariant, 'mc');
    });

    test('result codes compare by value', () {
      expect(CheckoutResultCode.authorised,
          const CheckoutResultCode('Authorised'));
      expect(
        CheckoutResultCode.authorised.hashCode,
        const CheckoutResultCode('Authorised').hashCode,
      );
      expect(CheckoutResultCode.refused == CheckoutResultCode.pending, false);
      expect(
        CheckoutResultCode.presentToShopper.toString(),
        'CheckoutResultCode(PresentToShopper)',
      );
    });

    test('funding sources compare by value', () {
      expect(CardFundingSource.credit, const CardFundingSource('credit'));
      expect(CardFundingSource.debit == CardFundingSource.credit, false);
      expect(
        CardFundingSource.debit.hashCode,
        const CardFundingSource('debit').hashCode,
      );
      expect(CardFundingSource.debit.toString(), 'CardFundingSource(debit)');
    });
  });

  group('configuration mapping', () {
    CheckoutConfigurationDTO? lastConfiguration() =>
        checkoutHostApi.lastConfiguration;

    test('analytics configuration is mapped', () async {
      final checkout = await setUpSession(
        configuration: const CheckoutConfiguration(
          environment: Environment.liveEurope,
          clientKey: 'test_key',
          analyticsConfiguration: AnalyticsConfiguration(isEnabled: false),
        ),
      );

      expect(lastConfiguration()?.environment, EnvironmentDTO.liveEurope);
      expect(lastConfiguration()?.analyticsConfiguration.isEnabled, false);
      expect(lastConfiguration()?.showSubmitButton, true);
      checkout.dispose();
    });

    test('Apple Pay amount and uppercased country code map to the native DTO',
        () async {
      final checkout = await setUpSession(
        configuration: const CheckoutConfiguration(
          environment: Environment.test,
          clientKey: 'test_key',
          applePay: ApplePayConfiguration(
            merchantId: 'merchant.test',
            merchantName: 'Test shop',
            amount: Amount(currency: 'EUR', value: 1000),
            countryCode: 'nl',
          ),
        ),
      );

      final applePay = lastConfiguration()?.applePay;
      expect(applePay?.amount.currency, 'EUR');
      expect(applePay?.amount.value, 1000);
      expect(applePay?.countryCode, 'NL');
      expect(applePay?.buttonAppearance, isNull);
      checkout.dispose();
    });

    test('Apple Pay button appearance is passed to the native configuration',
        () async {
      final checkout = await setUpSession(
        configuration: const CheckoutConfiguration(
          environment: Environment.test,
          clientKey: 'test_key',
          applePay: ApplePayConfiguration(
            merchantId: 'merchant.test',
            merchantName: 'Test shop',
            amount: Amount(currency: 'EUR', value: 1000),
            countryCode: 'nl',
            buttonAppearance: ApplePayButtonAppearance(
              buttonType: ApplePayButtonType.buy,
              buttonStyle: ApplePayButtonStyle.white,
              cornerRadius: 8,
            ),
          ),
        ),
      );

      final appearance = lastConfiguration()?.applePay?.buttonAppearance;
      expect(appearance?.buttonType, ApplePayButtonTypeDTO.buy);
      expect(appearance?.buttonStyle, ApplePayButtonStyleDTO.white);
      expect(appearance?.cornerRadius, 8);
      checkout.dispose();
    });

    test('Apple Pay button appearance defaults to plain and automatic',
        () async {
      final checkout = await setUpSession(
        configuration: const CheckoutConfiguration(
          environment: Environment.test,
          clientKey: 'test_key',
          applePay: ApplePayConfiguration(
            merchantId: 'merchant.test',
            merchantName: 'Test shop',
            amount: Amount(currency: 'EUR', value: 1000),
            countryCode: 'nl',
            buttonAppearance: ApplePayButtonAppearance(),
          ),
        ),
      );

      final appearance = lastConfiguration()?.applePay?.buttonAppearance;
      expect(appearance?.buttonType, ApplePayButtonTypeDTO.plain);
      expect(appearance?.buttonStyle, ApplePayButtonStyleDTO.automatic);
      expect(appearance?.cornerRadius, isNull);
      checkout.dispose();
    });

    test('Google Pay country code is uppercased in the native DTO', () async {
      final checkout = await setUpSession(
        configuration: const CheckoutConfiguration(
          environment: Environment.test,
          clientKey: 'test_key',
          googlePay: GooglePayConfiguration(
            googlePayEnvironment: GooglePayEnvironment.test,
            countryCode: 'nl',
          ),
        ),
      );

      final googlePay = lastConfiguration()?.googlePay;
      expect(googlePay?.countryCode, 'NL');
      expect(googlePay?.googlePayEnvironment, GooglePayEnvironmentDTO.test);
      checkout.dispose();
    });

    test('Google Pay configuration maps every field to the native DTO',
        () async {
      final checkout = await setUpSession(
        configuration: CheckoutConfiguration(
          environment: Environment.test,
          clientKey: 'test_key',
          googlePay: GooglePayConfiguration(
            googlePayEnvironment: GooglePayEnvironment.production,
            countryCode: 'nl',
            merchantAccount: 'MerchantAccount',
            merchantInfo: MerchantInfo(
              merchantName: 'Shop',
              softwareInfo: SoftwareInfo(id: 'sdk', version: '1.0'),
            ),
            totalPriceStatus: TotalPriceStatus.estimated,
            isEmailRequired: true,
            isExistingPaymentMethodRequired: true,
            isShippingAddressRequired: true,
            shippingAddressParameters: ShippingAddressParameters(
              allowedCountryCodes: ['NL'],
              isPhoneNumberRequired: true,
            ),
            allowedPaymentMethods: GooglePayAllowedPaymentMethods(
              card: GooglePayAllowedCard(
                allowedAuthMethods: [AllowedAuthMethods.panOnly],
                allowedCardNetworks: [
                  AllowedCardNetworks.visa,
                  AllowedCardNetworks.mastercard,
                ],
                allowPrepaidCards: true,
                allowCreditCards: false,
                issuerCountryCodes: IssuerCountryCodes.blocked(['US']),
                assuranceDetailsRequired: true,
                billingAddressRequired: true,
                billingAddressParameters: BillingAddressParameters(
                  format: 'FULL',
                  isPhoneNumberRequired: true,
                ),
              ),
            ),
            checkoutOption: 'COMPLETE_IMMEDIATE_PURCHASE',
            appearance: GooglePayButtonAppearance(
              theme: GooglePayButtonTheme.dark,
              type: GooglePayButtonType.buy,
              cornerRadius: 4,
            ),
          ),
        ),
      );

      final googlePay = lastConfiguration()?.googlePay;
      expect(
          googlePay?.googlePayEnvironment, GooglePayEnvironmentDTO.production);
      expect(googlePay?.countryCode, 'NL');
      expect(googlePay?.merchantAccount, 'MerchantAccount');
      expect(googlePay?.merchantInfo?.merchantName, 'Shop');
      expect(googlePay?.merchantInfo?.softwareInfo?.id, 'sdk');
      expect(googlePay?.merchantInfo?.softwareInfo?.version, '1.0');
      expect(googlePay?.totalPriceStatus, TotalPriceStatusDTO.estimated);
      expect(googlePay?.isEmailRequired, true);
      expect(googlePay?.isExistingPaymentMethodRequired, true);
      expect(googlePay?.isShippingAddressRequired, true);
      expect(googlePay?.shippingAddressParameters?.allowedCountryCodes, ['NL']);
      expect(googlePay?.shippingAddressParameters?.isPhoneNumberRequired, true);
      final card = googlePay?.allowedPaymentMethods?.card;
      expect(card?.allowedAuthMethods, ['PAN_ONLY']);
      expect(card?.allowedCardNetworks, ['VISA', 'MASTERCARD']);
      expect(card?.allowPrepaidCards, true);
      expect(card?.allowCreditCards, false);
      expect(
        card?.issuerCountryCodes?.type,
        IssuerCountryCodesTypeDTO.blocked,
      );
      expect(card?.issuerCountryCodes?.codes, ['US']);
      expect(card?.assuranceDetailsRequired, true);
      expect(card?.billingAddressRequired, true);
      expect(card?.billingAddressParameters?.format, 'FULL');
      expect(card?.billingAddressParameters?.isPhoneNumberRequired, true);
      expect(googlePay?.checkoutOption, 'COMPLETE_IMMEDIATE_PURCHASE');
      expect(googlePay?.appearance?.theme, GooglePayButtonThemeDTO.dark);
      expect(googlePay?.appearance?.type, GooglePayButtonTypeDTO.buy);
      expect(googlePay?.appearance?.cornerRadius, 4);
      checkout.dispose();
    });

    test('Google Pay issuer country codes can be allowed', () async {
      final checkout = await setUpSession(
        configuration: CheckoutConfiguration(
          environment: Environment.test,
          clientKey: 'test_key',
          googlePay: GooglePayConfiguration(
            googlePayEnvironment: GooglePayEnvironment.test,
            countryCode: 'nl',
            allowedPaymentMethods: GooglePayAllowedPaymentMethods(
              card: GooglePayAllowedCard(
                issuerCountryCodes: IssuerCountryCodes.allowed(['NL', 'BE']),
              ),
            ),
          ),
        ),
      );

      final issuer = lastConfiguration()
          ?.googlePay
          ?.allowedPaymentMethods
          ?.card
          ?.issuerCountryCodes;
      expect(issuer?.type, IssuerCountryCodesTypeDTO.allowed);
      expect(issuer?.codes, ['NL', 'BE']);
      checkout.dispose();
    });

    test('card billing address none maps to the native DTO', () async {
      final checkout = await setUpSession(
        configuration: const CheckoutConfiguration(
          environment: Environment.test,
          clientKey: 'test_key',
          card: CardConfiguration(),
        ),
      );

      final mode = lastConfiguration()?.card?.billingAddressMode;
      expect(mode?.type, BillingAddressModeTypeDTO.none);
      expect(mode?.supportedCountryCodes, isEmpty);
      expect(mode?.hideForCardBrands, isEmpty);
      checkout.dispose();
    });

    test('card billing address postal code maps the hidden card brands',
        () async {
      final checkout = await setUpSession(
        configuration: CheckoutConfiguration(
          environment: Environment.test,
          clientKey: 'test_key',
          card: CardConfiguration(
            billingAddressMode: BillingAddressMode.postalCode(
              hideForCardBrands: {CardBrand.visa},
            ),
          ),
        ),
      );

      final mode = lastConfiguration()?.card?.billingAddressMode;
      expect(mode?.type, BillingAddressModeTypeDTO.postalCode);
      expect(mode?.supportedCountryCodes, isEmpty);
      expect(mode?.hideForCardBrands, ['visa']);
      checkout.dispose();
    });

    test('card billing address full maps the countries and hidden card brands',
        () async {
      final checkout = await setUpSession(
        configuration: CheckoutConfiguration(
          environment: Environment.test,
          clientKey: 'test_key',
          card: CardConfiguration(
            billingAddressMode: BillingAddressMode.full(
              supportedCountryCodes: {'NL'},
              hideForCardBrands: {CardBrand.mastercard},
            ),
          ),
        ),
      );

      final mode = lastConfiguration()?.card?.billingAddressMode;
      expect(mode?.type, BillingAddressModeTypeDTO.full);
      expect(mode?.supportedCountryCodes, ['NL']);
      expect(mode?.hideForCardBrands, ['mc']);
      checkout.dispose();
    });

    test('card configuration maps brands, scanner and field visibility',
        () async {
      final checkout = await setUpSession(
        configuration: const CheckoutConfiguration(
          environment: Environment.test,
          clientKey: 'test_key',
          card: CardConfiguration(
            koreanAuthenticationVisibility: CheckoutFieldVisibility.hide,
            showCardholderName: true,
            showSecurityCode: false,
            showSecurityCodeForStoredCard: false,
            showStorePaymentMethod: false,
            showCardScanner: false,
            socialSecurityNumberVisibility: CheckoutFieldVisibility.show,
            supportedCardBrands: [CardBrand.visa, CardBrand.mastercard],
          ),
        ),
      );

      final card = lastConfiguration()?.card;
      expect(card?.koreanAuthenticationVisibility,
          CheckoutFieldVisibilityDTO.hide);
      expect(card?.showCardholderName, true);
      expect(card?.showSecurityCode, false);
      expect(card?.showSecurityCodeForStoredCard, false);
      expect(card?.showStorePaymentMethod, false);
      expect(card?.showCardScanner, false);
      expect(card?.socialSecurityNumberVisibility,
          CheckoutFieldVisibilityDTO.show);
      expect(card?.supportedCardBrands, ['visa', 'mc']);
      checkout.dispose();
    });

    test('theme without darkColors maps the light colors as ARGB values',
        () async {
      final checkout = await setUpSession(
        configuration: const CheckoutConfiguration(
          environment: Environment.test,
          clientKey: 'test_key',
          theme: CheckoutTheme(
            colors: CheckoutColors(
              primary: Color(0xFF112233),
              text: Color(0x80FFFFFF),
            ),
          ),
        ),
      );

      final theme = lastConfiguration()?.theme;
      expect(theme?.colors.primary, 0xFF112233);
      expect(theme?.colors.text, 0x80FFFFFF);
      expect(theme?.colors.background, isNull);
      expect(theme?.darkColors, isNull);
      checkout.dispose();
    });

    test('theme with darkColors maps the dark colors separately', () async {
      final checkout = await setUpSession(
        configuration: const CheckoutConfiguration(
          environment: Environment.test,
          clientKey: 'test_key',
          theme: CheckoutTheme(
            colors: CheckoutColors(primary: Color(0xFF112233)),
            darkColors: CheckoutColors(primary: Color(0xFF445566)),
          ),
        ),
      );

      final theme = lastConfiguration()?.theme;
      expect(theme?.colors.primary, 0xFF112233);
      expect(theme?.darkColors?.primary, 0xFF445566);
      expect(theme?.darkColors?.text, isNull);
      checkout.dispose();
    });

    test('drop-in and authentication configurations are mapped', () async {
      final checkout = await setUpSession(
        configuration: const CheckoutConfiguration(
          environment: Environment.test,
          clientKey: 'test_key',
          showSubmitButton: false,
          dropIn: DropInConfiguration(
            hideStoredPaymentMethods: true,
            startWithLastStoredPaymentMethod: false,
          ),
          authentication: AuthenticationConfiguration(
            threeDSRequestorAppURL: 'https://example.com/return',
          ),
        ),
      );

      final configuration = lastConfiguration();
      expect(configuration?.showSubmitButton, false);
      expect(configuration?.dropIn?.hideStoredPaymentMethods, true);
      expect(configuration?.dropIn?.startWithLastStoredPaymentMethod, false);
      expect(
        configuration?.authentication?.threeDSRequestorAppURL,
        'https://example.com/return',
      );
      checkout.dispose();
    });
  });

  group('country code normalization', () {
    test('Google Pay and Apple Pay country codes are trimmed and uppercased',
        () async {
      final checkout = await setUpSession(
        configuration: const CheckoutConfiguration(
          environment: Environment.test,
          clientKey: 'test_key',
          googlePay: GooglePayConfiguration(
            googlePayEnvironment: GooglePayEnvironment.test,
            countryCode: ' nl ',
          ),
          applePay: ApplePayConfiguration(
            merchantId: 'merchant.test',
            merchantName: 'Test shop',
            amount: Amount(currency: 'EUR', value: 1000),
            countryCode: ' be ',
          ),
        ),
      );

      expect(checkoutHostApi.lastConfiguration?.googlePay?.countryCode, 'NL');
      expect(checkoutHostApi.lastConfiguration?.applePay?.countryCode, 'BE');
      checkout.dispose();
    });

    test('billing address full country codes are trimmed and uppercased',
        () async {
      final checkout = await setUpSession(
        configuration: CheckoutConfiguration(
          environment: Environment.test,
          clientKey: 'test_key',
          card: CardConfiguration(
            billingAddressMode: BillingAddressMode.full(
              supportedCountryCodes: {' nl', 'be '},
            ),
          ),
        ),
      );

      final mode = checkoutHostApi.lastConfiguration?.card?.billingAddressMode;
      expect(mode?.supportedCountryCodes, ['NL', 'BE']);
      checkout.dispose();
    });

    test('Google Pay issuer country codes are trimmed and uppercased',
        () async {
      final checkout = await setUpSession(
        configuration: CheckoutConfiguration(
          environment: Environment.test,
          clientKey: 'test_key',
          googlePay: GooglePayConfiguration(
            googlePayEnvironment: GooglePayEnvironment.test,
            countryCode: 'nl',
            allowedPaymentMethods: GooglePayAllowedPaymentMethods(
              card: GooglePayAllowedCard(
                issuerCountryCodes: IssuerCountryCodes.allowed([' nl', 'us ']),
              ),
            ),
          ),
        ),
      );

      final issuer = checkoutHostApi.lastConfiguration?.googlePay
          ?.allowedPaymentMethods?.card?.issuerCountryCodes;
      expect(issuer?.codes, ['NL', 'US']);
      checkout.dispose();
    });

    test('Google Pay shipping country codes are trimmed and uppercased',
        () async {
      final checkout = await setUpSession(
        configuration: CheckoutConfiguration(
          environment: Environment.test,
          clientKey: 'test_key',
          googlePay: GooglePayConfiguration(
            googlePayEnvironment: GooglePayEnvironment.test,
            countryCode: 'nl',
            shippingAddressParameters: ShippingAddressParameters(
              allowedCountryCodes: ['nl', ' be'],
            ),
          ),
        ),
      );

      expect(
        checkoutHostApi.lastConfiguration?.googlePay?.shippingAddressParameters
            ?.allowedCountryCodes,
        ['NL', 'BE'],
      );
      checkout.dispose();
    });
  });

  group('callbacks', () {
    test('payment method callbacks are declared to the native side', () async {
      final checkout = await setUpSession(
        callbacks: CheckoutCallbacks(
          onComplete: (result) {},
          onFailure: (error) {},
          applePay: ApplePayCallbacks(
            onAuthorize: (payment) async =>
                const ApplePayAuthorizationResult.success(),
            onSelectPaymentMethod: (method, items) async =>
                ApplePayPaymentMethodUpdate(summaryItems: items),
          ),
          card: CardCallbacks(onBinLookup: (data) {}),
        ),
      );

      final applePay = checkoutHostApi.lastCallbacks?.applePay;
      expect(applePay?.hasOnAuthorize, true);
      expect(applePay?.hasOnSelectPaymentMethod, true);
      expect(applePay?.hasOnSelectShippingMethod, false);
      expect(applePay?.hasOnSelectShippingContact, false);
      expect(applePay?.hasOnChangeCouponCode, false);
      final card = checkoutHostApi.lastCallbacks?.card;
      expect(card?.hasOnBinLookup, true);
      expect(card?.hasOnBinChange, false);

      checkout.dispose();
    });

    test('payment method callbacks are omitted when not provided', () async {
      final checkout = await setUpSession();

      expect(checkoutHostApi.lastCallbacks?.applePay, isNull);
      expect(checkoutHostApi.lastCallbacks?.card, isNull);

      checkout.dispose();
    });

    test('Apple Pay authorize is routed to the Apple Pay callbacks', () async {
      ApplePayAuthorizedPayment? received;
      final checkout = await setUpSession(
        callbacks: CheckoutCallbacks(
          onComplete: (result) {},
          onFailure: (error) {},
          applePay: ApplePayCallbacks(
            onAuthorize: (payment) async {
              received = payment;
              return const ApplePayAuthorizationResult.success();
            },
          ),
        ),
      );

      final result = await callCheckoutCallbacksApi('onApplePayAuthorize', [
        checkoutIdOf(checkout),
        ApplePayAuthorizedPaymentDTO(token: 'token', network: 'visa'),
      ]) as ApplePayAuthorizationResultDTO;

      expect(received?.token, 'token');
      expect(result.isSuccess, true);

      checkout.dispose();
    });

    test('Apple Pay authorize fails when the callback throws', () async {
      final originalOnError = FlutterError.onError;
      FlutterError.onError = (_) {};
      addTearDown(() => FlutterError.onError = originalOnError);
      final checkout = await setUpSession(
        callbacks: CheckoutCallbacks(
          onComplete: (result) {},
          onFailure: (error) {},
          applePay: ApplePayCallbacks(
            onAuthorize: (payment) async => throw StateError('boom'),
          ),
        ),
      );

      final result = await callCheckoutCallbacksApi('onApplePayAuthorize', [
        checkoutIdOf(checkout),
        ApplePayAuthorizedPaymentDTO(token: 'token', network: 'visa'),
      ]) as ApplePayAuthorizationResultDTO;

      expect(result.isSuccess, false);

      checkout.dispose();
    });

    test('Apple Pay select payment method is routed and maps the update',
        () async {
      ApplePayPaymentMethod? received;
      List<ApplePaySummaryItem>? receivedItems;
      final checkout = await setUpSession(
        callbacks: CheckoutCallbacks(
          onComplete: (result) {},
          onFailure: (error) {},
          applePay: ApplePayCallbacks(
            onSelectPaymentMethod: (method, items) async {
              received = method;
              receivedItems = items;
              return ApplePayPaymentMethodUpdate(
                summaryItems: [
                  ApplePaySummaryItem(
                    label: 'Total',
                    amount: Amount(value: 1500, currency: 'EUR'),
                    type: ApplePaySummaryItemType.pending,
                  ),
                ],
                errors: [
                  ApplePayPaymentError(
                    type: ApplePayPaymentErrorType.unknown,
                    localizedDescription: 'Not available.',
                  ),
                ],
              );
            },
          ),
        ),
      );

      final result = await callCheckoutCallbacksApi(
        'onApplePaySelectPaymentMethod',
        [
          checkoutIdOf(checkout),
          ApplePayPaymentMethodDTO(
            type: ApplePayPaymentMethodTypeDTO.debit,
            displayName: 'Visa Debit',
            network: 'visa',
          ),
          [
            ApplePaySummaryItemDTO(
              label: 'Shipping',
              amount: AmountDTO(currency: 'EUR', value: 500),
              type: ApplePaySummaryItemTypeDTO.definite,
            ),
          ],
        ],
      ) as ApplePayPaymentMethodUpdateDTO;

      expect(received?.type, ApplePayPaymentMethodType.debit);
      expect(received?.displayName, 'Visa Debit');
      expect(received?.network, 'visa');
      expect(receivedItems?.single.label, 'Shipping');
      expect(receivedItems?.single.amount.value, 500);
      expect(result.summaryItems.single.label, 'Total');
      expect(result.summaryItems.single.amount.value, 1500);
      expect(
          result.summaryItems.single.type, ApplePaySummaryItemTypeDTO.pending);
      expect(result.errors?.single.type, ApplePayPaymentErrorTypeDTO.unknown);
      expect(result.errors?.single.localizedDescription, 'Not available.');

      checkout.dispose();
    });

    test(
        'Apple Pay select payment method falls back to the current items on error',
        () async {
      final originalOnError = FlutterError.onError;
      final errors = <FlutterErrorDetails>[];
      FlutterError.onError = errors.add;
      addTearDown(() => FlutterError.onError = originalOnError);
      final checkout = await setUpSession(
        callbacks: CheckoutCallbacks(
          onComplete: (result) {},
          onFailure: (error) {},
          applePay: ApplePayCallbacks(
            onSelectPaymentMethod: (method, items) async =>
                throw StateError('boom'),
          ),
        ),
      );

      final result = await callCheckoutCallbacksApi(
        'onApplePaySelectPaymentMethod',
        [
          checkoutIdOf(checkout),
          ApplePayPaymentMethodDTO(type: ApplePayPaymentMethodTypeDTO.credit),
          [
            ApplePaySummaryItemDTO(
              label: 'Shipping',
              amount: AmountDTO(currency: 'EUR', value: 500),
              type: ApplePaySummaryItemTypeDTO.definite,
            ),
          ],
        ],
      ) as ApplePayPaymentMethodUpdateDTO;

      expect(result.summaryItems.single.label, 'Shipping');
      expect(result.summaryItems.single.amount.value, 500);
      expect(result.errors, isNull);
      expect(errors, isNotEmpty);

      checkout.dispose();
    });

    test('Apple Pay select payment method keeps the items without a callback',
        () async {
      final checkout = await setUpSession();

      final result = await callCheckoutCallbacksApi(
        'onApplePaySelectPaymentMethod',
        [
          checkoutIdOf(checkout),
          ApplePayPaymentMethodDTO(type: ApplePayPaymentMethodTypeDTO.unknown),
          [
            ApplePaySummaryItemDTO(
              label: 'Shipping',
              amount: AmountDTO(currency: 'EUR', value: 500),
              type: ApplePaySummaryItemTypeDTO.definite,
            ),
          ],
        ],
      ) as ApplePayPaymentMethodUpdateDTO;

      expect(result.summaryItems.single.label, 'Shipping');
      expect(result.errors, isNull);

      checkout.dispose();
    });

    test('card BIN events are routed to the card callbacks', () async {
      String? bin;
      BinLookupData? lookup;
      final checkout = await setUpSession(
        callbacks: CheckoutCallbacks(
          onComplete: (result) {},
          onFailure: (error) {},
          card: CardCallbacks(
            onBinChange: (value) => bin = value,
            onBinLookup: (data) => lookup = data,
          ),
        ),
      );

      eventsController.add(CheckoutEventDTO(
        type: CheckoutEventTypeDTO.binValue,
        checkoutId: checkoutIdOf(checkout),
        binValue: '411111',
      ));
      eventsController.add(CheckoutEventDTO(
        type: CheckoutEventTypeDTO.binLookup,
        checkoutId: checkoutIdOf(checkout),
        binLookupData: [
          BinLookupDataDTO(
            issuingCountryCode: 'NL',
            brands: [
              BinLookupBrandDTO(
                brand: 'visa',
                supported: true,
                paymentMethodVariant: 'visacredit',
              ),
            ],
          ),
        ],
      ));
      await Future<void>.delayed(Duration.zero);

      expect(bin, '411111');
      expect(lookup?.issuingCountryCode, 'NL');
      expect(lookup?.brands.single.brand, 'visa');

      checkout.dispose();
    });

    test('a throwing card callback does not terminate the checkout', () async {
      final errors = <FlutterErrorDetails>[];
      final originalOnError = FlutterError.onError;
      FlutterError.onError = errors.add;
      addTearDown(() => FlutterError.onError = originalOnError);
      final checkout = await setUpSession(
        callbacks: CheckoutCallbacks(
          onComplete: (result) {},
          onFailure: (error) {},
          card: CardCallbacks(onBinChange: (value) => throw StateError('boom')),
        ),
      );

      eventsController.add(CheckoutEventDTO(
        type: CheckoutEventTypeDTO.binValue,
        checkoutId: checkoutIdOf(checkout),
        binValue: '411111',
      ));
      await Future<void>.delayed(Duration.zero);

      expect(errors, hasLength(1));
      expect(checkout.isDisposed, false);

      checkout.dispose();
    });

    test('card BIN events after the checkout is disposed are ignored',
        () async {
      var calls = 0;
      final checkout = await setUpSession(
        callbacks: CheckoutCallbacks(
          onComplete: (result) {},
          onFailure: (error) {},
          card: CardCallbacks(onBinChange: (value) => calls++),
        ),
      );
      final checkoutId = checkoutIdOf(checkout);
      checkout.dispose();

      eventsController.add(CheckoutEventDTO(
        type: CheckoutEventTypeDTO.binValue,
        checkoutId: checkoutId,
        binValue: '411111',
      ));
      eventsController.add(CheckoutEventDTO(
        type: CheckoutEventTypeDTO.binValue,
        checkoutId: 'unknown-checkout',
        binValue: '411111',
      ));
      await Future<void>.delayed(Duration.zero);

      expect(calls, 0);
    });
  });

  group('CheckoutController', () {
    test('checkout controller exposes readiness and submission lifecycle',
        () async {
      final controller = CheckoutController();
      var submitCount = 0;
      attachCheckoutController(controller, () async => submitCount++);

      expect(controller.isReady, false);
      expect(controller.requiresUserInteraction, isNull);
      expect(controller.submit, throwsStateError);

      markCheckoutControllerReady(controller, false);
      await controller.submit();
      expect(controller.requiresUserInteraction, false);
      expect(submitCount, 1);

      detachCheckoutController(controller);
      expect(controller.submit, throwsStateError);
      controller.dispose();
    });
  });

  group('CheckoutPaymentComponent', () {
    Widget host(Widget child) =>
        Directionality(textDirection: TextDirection.ltr, child: child);

    Future<Checkout> setUpCheckout({
      void Function(CheckoutError error)? onFailure,
    }) {
      checkoutHostApi.regularPaymentMethods = [cardDto(), idealDto()];
      return setUpSession(
        callbacks: CheckoutCallbacks(
          onComplete: (result) {},
          onFailure: onFailure ?? (error) {},
        ),
      );
    }

    Future<void> sendEvent(WidgetTester tester, CheckoutEventDTO event) async {
      eventsController.add(event);
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump(const Duration(milliseconds: 300));
    }

    String currentComponentId(WidgetTester tester) => componentIdOf(
          tester.widget<IosPlatformView>(find.byType(IosPlatformView)),
        );

    double? componentHeight(WidgetTester tester) => tester
        .widget<SizedBox>(
          find.ancestor(
            of: find.byType(IosPlatformView),
            matching: find.byType(SizedBox),
          ),
        )
        .height;

    CheckoutEventDTO readyEvent(String checkoutId, String componentId) =>
        CheckoutEventDTO(
          type: CheckoutEventTypeDTO.componentReady,
          checkoutId: checkoutId,
          componentId: componentId,
          requiresUserInteraction: true,
        );

    CheckoutEventDTO resizeEvent(
      String checkoutId,
      String componentId,
      int height,
    ) =>
        CheckoutEventDTO(
          type: CheckoutEventTypeDTO.resize,
          checkoutId: checkoutId,
          componentId: componentId,
          height: height,
        );

    testWidgets(
        'direct method renders natively without a controller when showSubmitButton is true',
        (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);

      final failures = <CheckoutError>[];
      checkoutHostApi.regularPaymentMethods = [idealDto()];
      final checkout = await setUpSession(
        callbacks: CheckoutCallbacks(
          onComplete: (result) {},
          onFailure: failures.add,
        ),
      );
      final paymentMethod = regularOfType(checkout, 'ideal');
      final checkoutId = checkoutIdOf(checkout);

      await tester.pumpWidget(
        host(CheckoutPaymentComponent(
          checkout: checkout,
          paymentMethod: paymentMethod,
        )),
      );
      final platformView = tester.widget<IosPlatformView>(
        find.byType(IosPlatformView),
      );

      eventsController.add(CheckoutEventDTO(
        type: CheckoutEventTypeDTO.componentReady,
        checkoutId: checkoutId,
        componentId: componentIdOf(platformView),
        requiresUserInteraction: false,
      ));
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump(const Duration(milliseconds: 300));

      expect(failures, isEmpty);
      expect(find.byType(IosPlatformView), findsOneWidget);
      final componentBox = tester.widget<SizedBox>(
        find.ancestor(
          of: find.byType(IosPlatformView),
          matching: find.byType(SizedBox),
        ),
      );
      // Provisional button height (64) plus container bottom spacing (8) until
      // the native resize event reports the exact height.
      expect(componentBox.height, 72);

      eventsController.add(CheckoutEventDTO(
        type: CheckoutEventTypeDTO.resize,
        checkoutId: checkoutId,
        componentId: componentIdOf(platformView),
        height: 56,
      ));
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump(const Duration(milliseconds: 300));
      final resizedBox = tester.widget<SizedBox>(
        find.ancestor(
          of: find.byType(IosPlatformView),
          matching: find.byType(SizedBox),
        ),
      );
      expect(resizedBox.height, 64);

      await tester.pumpWidget(const SizedBox.shrink());
      checkout.dispose();
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets(
        'direct method requires a controller and collapses when showSubmitButton is false',
        (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);

      final controller = CheckoutController();
      checkoutHostApi.regularPaymentMethods = [idealDto()];
      final checkout = await setUpSession(
        configuration: const CheckoutConfiguration(
          environment: Environment.test,
          clientKey: 'test_key',
          showSubmitButton: false,
        ),
      );
      final paymentMethod = regularOfType(checkout, 'ideal');
      final checkoutId = checkoutIdOf(checkout);

      await tester.pumpWidget(
        host(CheckoutPaymentComponent(
          checkout: checkout,
          paymentMethod: paymentMethod,
          controller: controller,
        )),
      );
      final platformView = tester.widget<IosPlatformView>(
        find.byType(IosPlatformView),
      );

      eventsController.add(CheckoutEventDTO(
        type: CheckoutEventTypeDTO.componentReady,
        checkoutId: checkoutId,
        componentId: componentIdOf(platformView),
        requiresUserInteraction: false,
      ));
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump(const Duration(milliseconds: 300));

      expect(controller.isReady, true);
      expect(controller.requiresUserInteraction, false);
      expect(find.byType(IosPlatformView), findsOneWidget);
      final componentBox = tester.widget<SizedBox>(
        find.ancestor(
          of: find.byType(IosPlatformView),
          matching: find.byType(SizedBox),
        ),
      );
      expect(componentBox.height, 0);

      await controller.submit();
      expect(componentHostApi.submitCount, 1);
      expect(componentHostApi.submittedCheckoutId, checkoutId);
      expect(
        componentHostApi.submittedComponentId,
        componentIdOf(platformView),
      );

      await tester.pumpWidget(const SizedBox.shrink());
      controller.dispose();
      checkout.dispose();
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('resize updates the component height', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);

      final checkout = await setUpCheckout();
      await tester.pumpWidget(
        host(CheckoutPaymentComponent(
          checkout: checkout,
          paymentMethod: regularOfType(checkout, 'scheme'),
        )),
      );
      final componentId = currentComponentId(tester);

      await sendEvent(tester, readyEvent(checkoutIdOf(checkout), componentId));
      await sendEvent(
          tester, resizeEvent(checkoutIdOf(checkout), componentId, 300));

      expect(componentHeight(tester), 308);

      await tester.pumpWidget(const SizedBox.shrink());
      checkout.dispose();
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('duplicate resize keeps the reported height', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);

      final checkout = await setUpCheckout();
      await tester.pumpWidget(
        host(CheckoutPaymentComponent(
          checkout: checkout,
          paymentMethod: regularOfType(checkout, 'scheme'),
        )),
      );
      final componentId = currentComponentId(tester);
      final checkoutId = checkoutIdOf(checkout);

      await sendEvent(tester, readyEvent(checkoutId, componentId));
      await sendEvent(tester, resizeEvent(checkoutId, componentId, 300));
      await sendEvent(tester, resizeEvent(checkoutId, componentId, 300));

      expect(tester.takeException(), isNull);
      expect(componentHeight(tester), 308);

      await tester.pumpWidget(const SizedBox.shrink());
      checkout.dispose();
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('failure collapses the component and reports the error',
        (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);

      final failures = <CheckoutError>[];
      final checkout = await setUpCheckout(onFailure: failures.add);
      await tester.pumpWidget(
        host(CheckoutPaymentComponent(
          checkout: checkout,
          paymentMethod: regularOfType(checkout, 'scheme'),
        )),
      );
      final componentId = currentComponentId(tester);

      await sendEvent(
        tester,
        CheckoutEventDTO(
          type: CheckoutEventTypeDTO.failure,
          checkoutId: checkoutIdOf(checkout),
          componentId: componentId,
          errorCode: CheckoutError.genericCode,
          errorMessage: 'Component failed.',
        ),
      );

      expect(find.byType(IosPlatformView), findsNothing);
      expect(failures.single.code, CheckoutError.genericCode);
      expect(failures.single.message, 'Component failed.');
      expect(checkout.isDisposed, true);

      await tester.pumpWidget(const SizedBox.shrink());
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('events for another component are ignored', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);

      final checkout = await setUpCheckout();
      await tester.pumpWidget(
        host(CheckoutPaymentComponent(
          checkout: checkout,
          paymentMethod: regularOfType(checkout, 'scheme'),
        )),
      );
      final componentId = currentComponentId(tester);
      final checkoutId = checkoutIdOf(checkout);

      await sendEvent(tester, readyEvent(checkoutId, componentId));
      await sendEvent(tester, resizeEvent(checkoutId, componentId, 300));
      await sendEvent(tester, resizeEvent(checkoutId, 'other-component', 500));

      expect(componentHeight(tester), 308);

      await tester.pumpWidget(const SizedBox.shrink());
      checkout.dispose();
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('removing the widget disposes the native component',
        (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);

      final checkout = await setUpCheckout();
      await tester.pumpWidget(
        host(CheckoutPaymentComponent(
          checkout: checkout,
          paymentMethod: regularOfType(checkout, 'scheme'),
        )),
      );
      final componentId = currentComponentId(tester);
      expect(componentHostApi.disposeCount, 0);

      await tester.pumpWidget(const SizedBox.shrink());

      expect(componentHostApi.disposeCount, 1);
      expect(componentHostApi.disposedCheckoutIds, [checkoutIdOf(checkout)]);
      expect(componentHostApi.disposedComponentIds, [componentId]);

      checkout.dispose();
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('payment method id change recreates the native component',
        (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);

      final checkout = await setUpCheckout();
      await tester.pumpWidget(
        host(CheckoutPaymentComponent(
          checkout: checkout,
          paymentMethod: regularOfType(checkout, 'scheme'),
        )),
      );
      final firstComponentId = currentComponentId(tester);

      await tester.pumpWidget(
        host(CheckoutPaymentComponent(
          checkout: checkout,
          paymentMethod: regularOfType(checkout, 'ideal'),
        )),
      );
      final secondComponentId = currentComponentId(tester);

      expect(secondComponentId, isNot(firstComponentId));
      expect(componentHostApi.disposedComponentIds, [firstComponentId]);

      await tester.pumpWidget(const SizedBox.shrink());
      checkout.dispose();
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('same payment method id keeps the native component',
        (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);

      final checkout = await setUpCheckout();
      final card = regularOfType(checkout, 'scheme');
      await tester.pumpWidget(
        host(CheckoutPaymentComponent(checkout: checkout, paymentMethod: card)),
      );
      final componentId = currentComponentId(tester);

      await tester.pumpWidget(
        host(CheckoutPaymentComponent(checkout: checkout, paymentMethod: card)),
      );

      expect(currentComponentId(tester), componentId);
      expect(componentHostApi.disposeCount, 0);

      await tester.pumpWidget(const SizedBox.shrink());
      checkout.dispose();
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('controller swap reattaches the component', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);

      final oldController = CheckoutController();
      final newController = CheckoutController();
      final checkout = await setUpCheckout();
      final card = regularOfType(checkout, 'scheme');
      await tester.pumpWidget(
        host(CheckoutPaymentComponent(
          checkout: checkout,
          paymentMethod: card,
          controller: oldController,
        )),
      );
      await sendEvent(tester,
          readyEvent(checkoutIdOf(checkout), currentComponentId(tester)));
      expect(oldController.isReady, true);

      await tester.pumpWidget(
        host(CheckoutPaymentComponent(
          checkout: checkout,
          paymentMethod: card,
          controller: newController,
        )),
      );

      expect(oldController.submit, throwsStateError);
      expect(newController.isReady, false);

      await sendEvent(tester,
          readyEvent(checkoutIdOf(checkout), currentComponentId(tester)));

      expect(newController.isReady, true);
      expect(newController.requiresUserInteraction, true);

      await tester.pumpWidget(const SizedBox.shrink());
      oldController.dispose();
      newController.dispose();
      checkout.dispose();
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('Android builds an AndroidPlatformView with view params',
        (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);

      final checkout = await setUpCheckout();
      final card = regularOfType(checkout, 'scheme');
      await tester.pumpWidget(
        host(CheckoutPaymentComponent(checkout: checkout, paymentMethod: card)),
      );

      expect(find.byType(IosPlatformView), findsNothing);
      final platformView = tester.widget<AndroidPlatformView>(
        find.byType(AndroidPlatformView),
      );
      final params =
          platformView.creationParams as CheckoutPaymentViewParamsDTO;
      expect(params.checkoutId, checkoutIdOf(checkout));
      expect(params.componentId, isNotEmpty);
      expect(params.paymentMethodId, 'scheme-1');

      await tester.pumpWidget(const SizedBox.shrink());
      expect(
        componentHostApi.disposedComponentIds,
        [componentIdOfAndroid(platformView)],
      );
      checkout.dispose();
      debugDefaultTargetPlatformOverride = null;
    });

    for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
      testWidgets(
          '${platform.name} follows the reported height and hides the native '
          'view while loading', (tester) async {
        debugDefaultTargetPlatformOverride = platform;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);

        final checkout = await setUpCheckout();
        final checkoutId = checkoutIdOf(checkout);
        await tester.pumpWidget(
          host(CheckoutPaymentComponent(
            checkout: checkout,
            paymentMethod: regularOfType(checkout, 'scheme'),
          )),
        );
        final isAndroid = platform == TargetPlatform.android;
        final surface =
            find.byType(isAndroid ? AndroidPlatformView : IosPlatformView);
        final componentId = isAndroid
            ? componentIdOfAndroid(tester.widget<AndroidPlatformView>(surface))
            : currentComponentId(tester);
        double opacity() => tester
            .widget<AnimatedOpacity>(find.byType(AnimatedOpacity))
            .opacity;
        bool excludesSemantics() => tester
            .widget<ExcludeSemantics>(find
                .ancestor(of: surface, matching: find.byType(ExcludeSemantics))
                .first)
            .excluding;

        expect(opacity(), isAndroid ? 1 / 255 : 0);
        expect(excludesSemantics(), isTrue);

        // Validation errors appear and clear, and dynamic fields are added.
        for (final height in [290, 350, 290, 490, 550, 290]) {
          await sendEvent(tester, resizeEvent(checkoutId, componentId, height));
          expect(tester.getSize(surface).height, height + 8);
          expect(opacity(), 1);
          expect(excludesSemantics(), isFalse);
        }

        await tester.pumpWidget(const SizedBox.shrink());
        checkout.dispose();
        debugDefaultTargetPlatformOverride = null;
      });
    }

    testWidgets('iOS shows a CupertinoActivityIndicator until resized',
        (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);

      final checkout = await setUpCheckout();
      final checkoutId = checkoutIdOf(checkout);
      await tester.pumpWidget(
        host(CheckoutPaymentComponent(
          checkout: checkout,
          paymentMethod: regularOfType(checkout, 'scheme'),
        )),
      );
      final componentId = currentComponentId(tester);

      expect(find.byType(CupertinoActivityIndicator), findsOneWidget);

      await sendEvent(tester, readyEvent(checkoutId, componentId));
      expect(find.byType(CupertinoActivityIndicator), findsOneWidget);

      await sendEvent(tester, resizeEvent(checkoutId, componentId, 300));
      expect(find.byType(CupertinoActivityIndicator), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
      checkout.dispose();
      debugDefaultTargetPlatformOverride = null;
    });
  });
}
