import 'package:adyen_checkout/adyen_checkout.dart';
import 'package:adyen_checkout/src/components/component_flutter_api.dart';
import 'package:adyen_checkout/src/generated/platform_api.g.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pay/pay.dart' as pay_sdk;

import 'utils/component_channel_mock.dart';

const _advancedComponentId = 'GOOGLE_PAY_ADVANCED_COMPONENT';
const _sessionComponentId = 'GOOGLE_PAY_SESSION_COMPONENT';
const _clearSessionChannel =
    'dev.flutter.pigeon.adyen_checkout.CheckoutPlatformInterface.clearSession';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    rootBundle.clear();
    mockPigeonChannel(
      ComponentChannels.availability,
      respond: (_) => <Object?>[_availabilityResult],
    );
    mockPigeonChannel(ComponentChannels.paymentsResult);
    mockPigeonChannel(ComponentChannels.dispose);
  });

  tearDown(() {
    unmockPigeonChannel(ComponentChannels.availability);
    unmockPigeonChannel(ComponentChannels.paymentsResult);
    unmockPigeonChannel(ComponentChannels.dispose);
    unmockPigeonChannel(ComponentChannels.instantPaymentPressed);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockDecodedMessageHandler<Object?>(
      const BasicMessageChannel<Object?>(
        _clearSessionChannel,
        CheckoutPlatformInterface.pigeonChannelCodec,
      ),
      null,
    );
  });

  testWidgets('sends the latest configuration when the button is pressed', (
    tester,
  ) async {
    // given a component rebuilt with a new amount
    final pressedMessages = <List<Object?>>[];
    mockPigeonChannel(
      ComponentChannels.instantPaymentPressed,
      capturedMessages: pressedMessages,
    );
    await _pumpAvailableComponent(tester, amount: 1000);
    await tester.pumpWidget(_app(amount: 2500));
    await tester.pumpAndSettle();

    // when the button is pressed
    _pressButton(tester);
    await tester.pumpAndSettle();

    // then native receives the latest amount
    expect(pressedMessages, hasLength(1));
    final configuration =
        pressedMessages.single[0]! as InstantPaymentConfigurationDTO;
    expect(configuration.amount?.value, 2500);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets(
      'session flow checks availability and presses with session componentId', (
    tester,
  ) async {
    final availabilityMessages = <List<Object?>>[];
    final pressedMessages = <List<Object?>>[];
    mockPigeonChannel(
      ComponentChannels.availability,
      capturedMessages: availabilityMessages,
      respond: (_) => <Object?>[_availabilityResult],
    );
    mockPigeonChannel(
      ComponentChannels.instantPaymentPressed,
      capturedMessages: pressedMessages,
    );

    await _pumpAvailableComponent(
      tester,
      amount: 1000,
      checkout: _sessionCheckout(),
      componentId: _sessionComponentId,
    );

    _pressButton(tester);
    await tester.pumpAndSettle();

    expect(availabilityMessages, hasLength(1));
    expect(availabilityMessages.single[2], _sessionComponentId);
    expect(pressedMessages, hasLength(1));
    expect(pressedMessages.single[2], _sessionComponentId);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets(
      'session flow emits PaymentSessionFinished and clears session on finished result',
      (tester) async {
    var clearSessionCalls = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockDecodedMessageHandler<Object?>(
      const BasicMessageChannel<Object?>(
        _clearSessionChannel,
        CheckoutPlatformInterface.pigeonChannelCodec,
      ),
      (_) async {
        clearSessionCalls++;
        return <Object?>[null];
      },
    );
    final results = <PaymentResult>[];

    await _pumpAvailableComponent(
      tester,
      amount: 1000,
      checkout: _sessionCheckout(),
      componentId: _sessionComponentId,
      onPaymentResult: results.add,
    );

    ComponentFlutterApi.instance.onComponentCommunication(
      ComponentCommunicationModel(
        type: ComponentCommunicationType.result,
        componentId: _sessionComponentId,
        paymentResult: PaymentResultDTO(
          type: PaymentResultEnum.finished,
          result: PaymentResultModelDTO(
            sessionId: 'session_123',
            sessionData: 'session_data_abc',
            sessionResult: 'session_result_xyz',
            resultCode: 'Authorised',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(clearSessionCalls, 1);
    final result = results.single as PaymentSessionFinished;
    expect(result.sessionId, 'session_123');
    expect(result.sessionData, 'session_data_abc');
    expect(result.sessionResult, 'session_result_xyz');
    expect(result.resultCode, ResultCode.authorised);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets('session flow emits PaymentError on error result', (
    tester,
  ) async {
    final results = <PaymentResult>[];

    await _pumpAvailableComponent(
      tester,
      amount: 1000,
      checkout: _sessionCheckout(),
      componentId: _sessionComponentId,
      onPaymentResult: results.add,
    );

    ComponentFlutterApi.instance.onComponentCommunication(
      ComponentCommunicationModel(
        type: ComponentCommunicationType.result,
        componentId: _sessionComponentId,
        paymentResult: PaymentResultDTO(
          type: PaymentResultEnum.error,
          reason: 'Google Pay component is not initialized or available.',
        ),
      ),
    );
    await tester.pumpAndSettle();

    final result = results.single as PaymentError;
    expect(
      result.reason,
      'Google Pay component is not initialized or available.',
    );
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));
}

final _availabilityResult = InstantPaymentSetupResultDTO(
  instantPaymentType: InstantPaymentType.googlePay,
  isSupported: true,
  resultData: '[]',
);

Future<void> _pumpAvailableComponent(
  WidgetTester tester, {
  required int amount,
  Checkout? checkout,
  String componentId = _advancedComponentId,
  Function(PaymentResult)? onPaymentResult,
}) async {
  await tester.pumpWidget(
    _app(
      amount: amount,
      checkout: checkout,
      onPaymentResult: onPaymentResult,
    ),
  );
  ComponentFlutterApi.instance.onComponentCommunication(
    ComponentCommunicationModel(
      type: ComponentCommunicationType.availability,
      componentId: componentId,
      data: _availabilityResult,
    ),
  );
  await tester.pumpAndSettle();
  expect(find.byType(pay_sdk.RawGooglePayButton), findsOneWidget);
}

void _pressButton(WidgetTester tester) => tester
    .widget<pay_sdk.RawGooglePayButton>(find.byType(pay_sdk.RawGooglePayButton))
    .onPressed!
    .call();

SessionCheckout _sessionCheckout() => SessionCheckout(
      id: 'session_123',
      sessionData: 'session_data_abc',
      paymentMethods: const <String, dynamic>{},
    );

Widget _app({
  required int amount,
  Checkout? checkout,
  Function(PaymentResult)? onPaymentResult,
}) =>
    MaterialApp(
      home: Scaffold(
        body: AdyenGooglePayComponent(
          configuration: GooglePayComponentConfiguration(
            environment: Environment.test,
            clientKey: 'test_client_key',
            countryCode: 'NL',
            amount: Amount(value: amount, currency: 'EUR'),
            googlePayConfiguration: const GooglePayConfiguration(
              googlePayEnvironment: GooglePayEnvironment.test,
            ),
          ),
          paymentMethod: const <String, dynamic>{'type': 'googlepay'},
          checkout: checkout ??
              AdvancedCheckout(
                onSubmit: (data, [extra]) async =>
                    Finished(resultCode: 'Authorised'),
                onAdditionalDetails: (_) async =>
                    Finished(resultCode: 'Authorised'),
              ),
          onPaymentResult: onPaymentResult ?? (_) {},
          loadingIndicator: const Text('loading'),
        ),
      ),
    );
