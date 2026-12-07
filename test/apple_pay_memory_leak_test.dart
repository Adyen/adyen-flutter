import 'package:adyen_checkout/adyen_checkout.dart';
import 'package:adyen_checkout/src/generated/platform_api.g.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leak_tracker_flutter_testing/leak_tracker_flutter_testing.dart';

import 'utils/component_channel_mock.dart';
import 'utils/memory_leak_test_helpers.dart';

/// Regression test for the `ValueNotifier`s the Apple Pay component creates.
///
/// They used to live on the widget, so every rebuild of a mounted component
/// created a new pair that was never disposed.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    mockPigeonChannel(
      ComponentChannels.availability,
      respond: (_) => <Object?>[
        InstantPaymentSetupResultDTO(
          instantPaymentType: InstantPaymentType.applePay,
          isSupported: true,
        ),
      ],
    );
    mockPigeonChannel(ComponentChannels.paymentsResult);
    mockPigeonChannel(ComponentChannels.dispose);
  });

  tearDown(() {
    unmockPigeonChannel(ComponentChannels.availability);
    unmockPigeonChannel(ComponentChannels.paymentsResult);
    unmockPigeonChannel(ComponentChannels.dispose);
  });

  testWidgets(
    'Apple Pay reuses and disposes its notifiers across rebuilds',
    (tester) async {
      final host = GlobalKey<RebuildHostState>();
      await tester.pumpWidget(
        MaterialApp(home: RebuildHost(key: host, builder: _component)),
      );
      await tester.pumpAndSettle();

      final component = find.byType(AdyenApplePayComponent);
      final notifiers = componentNotifiers(tester, component);
      expect(notifiers, hasLength(2));

      await tester.rebuild(host);
      expect(componentNotifiers(tester, component), notifiers);
      await tester.rebuild(host);
      expect(componentNotifiers(tester, component), notifiers);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
    experimentalLeakTesting: LeakTesting.settings.withTrackedAll(),
  );
}

Widget _component() => Scaffold(
      body: AdyenApplePayComponent(
        configuration: ApplePayComponentConfiguration(
          environment: Environment.test,
          clientKey: 'test_client_key',
          countryCode: 'NL',
          amount: Amount(value: 1000, currency: 'EUR'),
          applePayConfiguration: ApplePayConfiguration(
            merchantId: 'merchant.com.adyen.test',
            merchantName: 'Test merchant',
          ),
        ),
        paymentMethod: const <String, dynamic>{'type': 'applepay'},
        checkout: testCheckout(),
        onPaymentResult: (_) {},
      ),
    );
