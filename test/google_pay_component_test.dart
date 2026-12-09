import 'package:adyen_checkout/adyen_checkout.dart';
import 'package:adyen_checkout/src/components/component_flutter_api.dart';
import 'package:adyen_checkout/src/generated/platform_api.g.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pay/pay.dart' as pay_sdk;

import 'utils/component_channel_mock.dart';

const _componentId = 'GOOGLE_PAY_ADVANCED_COMPONENT';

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
}

final _availabilityResult = InstantPaymentSetupResultDTO(
  instantPaymentType: InstantPaymentType.googlePay,
  isSupported: true,
  resultData: '[]',
);

Future<void> _pumpAvailableComponent(
  WidgetTester tester, {
  required int amount,
}) async {
  await tester.pumpWidget(_app(amount: amount));
  ComponentFlutterApi.instance.onComponentCommunication(
    ComponentCommunicationModel(
      type: ComponentCommunicationType.availability,
      componentId: _componentId,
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

Widget _app({required int amount}) => MaterialApp(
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
          checkout: AdvancedCheckout(
            onSubmit: (data, [extra]) async =>
                Finished(resultCode: 'Authorised'),
            onAdditionalDetails: (_) async =>
                Finished(resultCode: 'Authorised'),
          ),
          onPaymentResult: (_) {},
          loadingIndicator: const Text('loading'),
        ),
      ),
    );
