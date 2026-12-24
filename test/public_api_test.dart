import 'dart:async';

import 'package:adyen_checkout/adyen_checkout.dart';
import 'package:adyen_checkout/src/checkout_runtime.dart';
import 'package:adyen_checkout/src/generated/platform_api.g.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fakes.dart';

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
    CheckoutRuntime.instance = runtime;
  });

  tearDown(() async {
    CheckoutRuntime.instance = null;
    runtime.dispose();
    await eventsController.close();
  });

  const configuration = CheckoutConfiguration(
    environment: Environment.test,
    clientKey: 'client_key',
  );
  const sessionResponse = SessionResponse(
    id: 'session-1',
    sessionData: 'session-data',
  );

  CheckoutCallbacks callbacks() => CheckoutCallbacks(
        onComplete: (result) {},
        onFailure: (error) {},
        onBeforeSubmit: (data) async => BeforeSubmitResult.proceed(data: data),
      );

  test('public barrel exposes the checkout configuration types', () {
    expect(configuration.clientKey, 'client_key');
    expect(configuration.showSubmitButton, true);
    expect(configuration.analyticsConfiguration.isEnabled, true);
    expect(const AnalyticsConfiguration(isEnabled: false).isEnabled, false);
    expect(const DropInConfiguration().hideStoredPaymentMethods, false);
    expect(const DropInConfiguration().startWithLastStoredPaymentMethod, true);
  });

  group('static entry points route through CheckoutRuntime.instance', () {
    test('Checkout.setup sends the session, configuration and callbacks',
        () async {
      final checkout = await Checkout.setup(
        sessionResponse: sessionResponse,
        configuration: configuration,
        callbacks: callbacks(),
      );

      expect(checkoutHostApi.lastConfiguration?.clientKey, 'client_key');
      expect(
        checkoutHostApi.lastConfiguration?.environment,
        EnvironmentDTO.test,
      );
      expect(checkoutHostApi.lastCallbacks, isNotNull);
      expect(checkout.paymentMethods.regular.single.type, 'scheme');
      expect(checkout.paymentMethods.stored.single.id, 'stored-1');
      expect(checkout.isDisposed, false);

      checkout.dispose();
      expect(checkout.isDisposed, true);
      expect(checkoutHostApi.disposedCheckoutIds, ['checkout-1']);
    });

    test('Checkout.setupActionOnly makes no native call until handle is called',
        () async {
      final results = <AdvancedCheckoutResult>[];
      final failures = <CheckoutError>[];
      final actionOnly = await Checkout.setupActionOnly(
        configuration: configuration,
        callbacks: ActionOnlyCheckoutCallbacks(
          onAdditionalDetails: (data) async =>
              const AdditionalDetailsResult.completion(
                  resultCode: 'Authorised'),
          onFailure: failures.add,
          onComplete: results.add,
        ),
      );

      expect(actionOnly, isA<ActionOnlyCheckout>());
      expect(checkoutHostApi.handleActionCount, 0);

      actionOnly.handle(Action(type: 'threeDS2', data: const {'token': 'abc'}));
      await Future<void>.delayed(const Duration(milliseconds: 10));

      expect(checkoutHostApi.handleActionCount, 1);
      expect(checkoutHostApi.lastActionJson, contains('"token":"abc"'));
      expect(results.single.resultCode, CheckoutResultCode.authorised);
      expect(failures, isEmpty);
    });

    test('Checkout.setLogLevel passes the level to the native SDK', () async {
      await Checkout.setLogLevel(CheckoutLogLevel.off);

      expect(checkoutHostApi.lastLogLevel, CheckoutLogLevelDTO.off);
    });

    test('Checkout.getThreeDS2SdkVersion returns the native version', () async {
      expect(await Checkout.getThreeDS2SdkVersion(), '2.4.4');
    });

    test('CheckoutEncryptor.encryptCard passes the card and public key',
        () async {
      final encrypted = await CheckoutEncryptor.encryptCard(
        card: const CheckoutCard(
          number: '4111111111111111',
          expiryMonth: '03',
          expiryYear: '30',
          securityCode: '737',
        ),
        publicKey: 'public-key',
      );

      expect(encrypted.encryptedCardNumber, 'encrypted-number');
      expect(checkoutHostApi.lastEncryptedCard?.number, '4111111111111111');
      expect(checkoutHostApi.lastEncryptedCard?.expiryMonth, '03');
      expect(checkoutHostApi.lastEncryptedCard?.expiryYear, '30');
      expect(checkoutHostApi.lastEncryptedCard?.securityCode, '737');
      expect(checkoutHostApi.lastEncryptedPublicKey, 'public-key');
    });

    test('CheckoutEncryptor.encryptField passes field, value and public key',
        () async {
      final encrypted = await CheckoutEncryptor.encryptField(
        field: CheckoutEncryptorField.expiryYear,
        value: '30',
        publicKey: 'public-key',
      );

      expect(encrypted, 'encrypted-field');
      expect(
        checkoutHostApi.lastEncryptedField,
        CheckoutEncryptorFieldDTO.expiryYear,
      );
      expect(checkoutHostApi.lastEncryptedFieldValue, '30');
      expect(checkoutHostApi.lastEncryptedPublicKey, 'public-key');
    });

    test('CardNumberValidator passes the number and the Luhn flag', () async {
      expect(await CardNumberValidator.isValid('4111111111111111'), true);
      checkoutHostApi.cardNumberValid = false;
      expect(
        await CardNumberValidator.isValid(
          '4111111111111112',
          enableLuhnCheck: false,
        ),
        false,
      );

      expect(checkoutHostApi.cardNumberValidations, [
        ('4111111111111111', true),
        ('4111111111111112', false),
      ]);
    });

    test('CardExpiryDateValidator requires two digits before the native check',
        () async {
      expect(
        await CardExpiryDateValidator.isValid(
          expiryMonth: '1',
          expiryYear: '30',
        ),
        false,
      );
      expect(
        await CardExpiryDateValidator.isValid(
          expiryMonth: '03',
          expiryYear: '2030',
        ),
        false,
      );
      expect(checkoutHostApi.expiryValidations, isEmpty);

      expect(
        await CardExpiryDateValidator.isValid(
          expiryMonth: '03',
          expiryYear: '30',
        ),
        true,
      );
      expect(checkoutHostApi.expiryValidations, [('03', '30')]);
    });

    test('CardSecurityCodeValidator passes the card brand txVariant', () async {
      expect(
        await CardSecurityCodeValidator.isValid(
          '7373',
          cardBrand: CardBrand.americanExpress,
        ),
        true,
      );
      expect(await CardSecurityCodeValidator.isValid('123'), true);

      expect(checkoutHostApi.securityCodeValidations, [
        ('7373', 'amex'),
        ('123', null),
      ]);
    });

    test('CheckoutPaymentComponent keeps the checkout and payment method',
        () async {
      checkoutHostApi.regularPaymentMethods = [cardDto()];
      final checkout = await Checkout.setup(
        sessionResponse: sessionResponse,
        configuration: configuration,
        callbacks: callbacks(),
      );
      final paymentMethod = checkout.paymentMethods.regular.single;

      final component = CheckoutPaymentComponent(
        checkout: checkout,
        paymentMethod: paymentMethod,
      );

      expect(component.checkout, same(checkout));
      expect(component.paymentMethod.id, 'scheme-1');
      checkout.dispose();
    });
  });

  test('error codes match the native SDK values', () {
    expect(CheckoutError.cancelledCode, 'Cancelled');
    expect(CheckoutError.invalidClientKeyCode, 'InvalidClientKey');
    expect(CheckoutError.invalidLocaleCode, 'InvalidLocale');
    expect(CheckoutError.invalidCurrencyCodeCode, 'InvalidCurrencyCode');
    expect(CheckoutError.invalidAmountValueCode, 'InvalidAmountValue');
    expect(CheckoutError.sessionSetupFailureCode, 'SessionSetupFailure');
    expect(CheckoutError.httpErrorCode, 'HttpError');
    expect(CheckoutEncryptorError.invalidCardCode, 'InvalidCard');
    expect(CheckoutEncryptorError.invalidPublicKeyCode, 'InvalidPublicKey');
    expect(CheckoutEncryptorError.encryptionFailedCode, 'EncryptionFailed');
  });

  test('constants use the raw values of the native SDKs', () {
    expect(PaymentMethodTypes.scheme, 'scheme');
    expect(PaymentMethodTypes.ideal, 'ideal');
    expect(PaymentMethodTypes.directdebitGB, 'directdebit_GB');
    expect(PaymentMethodTypes.paybybankAISDD, 'paybybank_AIS_DD');
    expect(ActionTypes.threeDS2, 'threeDS2');
    expect(ActionTypes.nativeRedirect, 'nativeRedirect');
    expect(ActionTypes.await, 'await');
    expect(CardBrand.mastercard.txVariant, 'mc');
    expect(CardBrand.visaDankort.txVariant, 'visadankort');
    expect(CheckoutResultCode.redirectShopper.value, 'RedirectShopper');
    expect(CardFundingSource.debit.value, 'debit');
  });

  test('billing address modes are sealed and built through factories', () {
    expect(const BillingAddressMode.none(), isA<BillingAddressModeNone>());
    expect(
      const BillingAddressMode.postalCode(),
      isA<BillingAddressModePostalCode>(),
    );
    expect(
      const BillingAddressMode.full(supportedCountryCodes: {'NL'}),
      isA<BillingAddressModeFull>(),
    );
    expect(
      CardConfiguration().billingAddressMode,
      isA<BillingAddressModeNone>(),
    );
  });

  test('Google Pay constants and issuer restrictions are public', () {
    expect(AllowedAuthMethods.panOnly, 'PAN_ONLY');
    expect(AllowedAuthMethods.cryptogram3ds, 'CRYPTOGRAM_3DS');
    expect(AllowedCardNetworks.amex, 'AMEX');
    expect(AllowedCardNetworks.mastercard, 'MASTERCARD');
    expect(
      IssuerCountryCodes.allowed(['NL']),
      isA<AllowedIssuerCountryCodes>(),
    );
    expect(
      IssuerCountryCodes.blocked(['US']),
      isA<BlockedIssuerCountryCodes>(),
    );
  });

  test('Apple Pay button appearance is public with a plain default', () {
    const appearance = ApplePayButtonAppearance();

    expect(appearance.buttonType, ApplePayButtonType.plain);
    expect(appearance.buttonStyle, ApplePayButtonStyle.automatic);
    expect(appearance.cornerRadius, isNull);
    expect(ApplePayButtonStyle.values, hasLength(4));
  });

  test('CheckoutCard and CheckoutEncryptedCard hide their values in toString',
      () {
    const card = CheckoutCard(number: '4111111111111111');
    const encrypted = CheckoutEncryptedCard(encryptedCardNumber: 'secret');

    expect(card.toString(), isNot(contains('4111')));
    expect(encrypted.toString(), isNot(contains('secret')));
  });

  test('BeforeSubmitResult has proceed and abort factories', () {
    const data = BeforeSubmitData(shopperEmail: 'shopper@example.com');

    expect(
      const BeforeSubmitResult.proceed(data: data),
      isA<BeforeSubmitProceed>(),
    );
    expect(const BeforeSubmitResult.abort(), isA<BeforeSubmitAbort>());
  });
}
