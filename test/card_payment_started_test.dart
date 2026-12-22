import 'package:adyen_checkout/adyen_checkout.dart';
import 'package:adyen_checkout/src/components/component_flutter_api.dart';
import 'package:adyen_checkout/src/generated/platform_api.g.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'utils/component_channel_mock.dart';

const _advancedComponentId = 'CARD_ADVANCED_COMPONENT';
const _sessionComponentId = 'CARD_SESSION_COMPONENT';
const _paymentMethod = <String, dynamic>{'type': 'scheme', 'name': 'Cards'};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late List<String> calls;

  setUp(() {
    rootBundle.clear();
    calls = <String>[];
    mockPigeonChannel(ComponentChannels.paymentsResult);
    mockPigeonChannel(ComponentChannels.dispose);
    messenger.setMockMethodCallHandler(
      SystemChannels.platform_views,
      (_) async => null,
    );
  });

  tearDown(() {
    unmockPigeonChannel(ComponentChannels.paymentsResult);
    unmockPigeonChannel(ComponentChannels.dispose);
    messenger.setMockMethodCallHandler(SystemChannels.platform_views, null);
  });

  Future<void> pumpCard(WidgetTester tester, Checkout checkout) async {
    await tester.pumpWidget(
      MaterialApp(
        home: AdyenCardComponent(
          configuration: CardComponentConfiguration(
            environment: Environment.test,
            clientKey: 'test_client_key',
            countryCode: 'NL',
          ),
          paymentMethod: _paymentMethod,
          checkout: checkout,
          onPaymentResult: (_) async {},
          onPaymentStarted: () => calls.add('onPaymentStarted'),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> sendEvent(
    WidgetTester tester,
    ComponentCommunicationType type,
    String componentId, [
    Object? data,
  ]) async {
    ComponentFlutterApi.instance.onComponentCommunication(
      ComponentCommunicationModel(
        type: type,
        componentId: componentId,
        data: data,
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  testWidgets(
    'calls onPaymentStarted before onSubmit in the Advanced flow',
    (tester) async {
      await pumpCard(
        tester,
        AdvancedCheckout(
          onSubmit: (_, [__]) async {
            calls.add('onSubmit');
            return Finished(resultCode: 'Authorised');
          },
          onAdditionalDetails: (_) async => Finished(resultCode: 'Authorised'),
        ),
      );

      await sendEvent(
        tester,
        ComponentCommunicationType.paymentStarted,
        _advancedComponentId,
      );
      await sendEvent(
        tester,
        ComponentCommunicationType.onSubmit,
        _advancedComponentId,
        '{}',
      );

      expect(calls, <String>['onPaymentStarted', 'onSubmit']);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets(
    'calls onPaymentStarted only for its own events in the Sessions flow',
    (tester) async {
      await pumpCard(
        tester,
        SessionCheckout(
          id: 'session-id',
          sessionData: 'session-data',
          paymentMethods: const <String, dynamic>{
            'paymentMethods': <Map<String, dynamic>>[_paymentMethod],
          },
        ),
      );

      await sendEvent(
        tester,
        ComponentCommunicationType.paymentStarted,
        _advancedComponentId,
      );
      expect(calls, isEmpty);

      await sendEvent(
        tester,
        ComponentCommunicationType.paymentStarted,
        _sessionComponentId,
      );
      expect(calls, <String>['onPaymentStarted']);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );
}
