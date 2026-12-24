import 'dart:async';

import 'package:adyen_checkout/adyen_checkout.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'utils/component_channel_mock.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late List<List<Object?>> createdViews;
  late List<List<Object?>> disposeMessages;

  setUp(() {
    rootBundle.clear();
    createdViews = <List<Object?>>[];
    disposeMessages = <List<Object?>>[];
    mockPigeonChannel(
      ComponentChannels.updateViewHeight,
      capturedMessages: createdViews,
    );
    mockPigeonChannel(
      ComponentChannels.dispose,
      capturedMessages: disposeMessages,
    );
    messenger.setMockMethodCallHandler(
      SystemChannels.platform_views,
      (_) async => null,
    );
  });

  tearDown(() {
    unmockPigeonChannel(ComponentChannels.updateViewHeight);
    unmockPigeonChannel(ComponentChannels.dispose);
    messenger.setMockMethodCallHandler(SystemChannels.platform_views, null);
  });

  testWidgets(
    'disposes only the replaced platform view when a card screen replaces another',
    (tester) async {
      final navigatorKey = GlobalKey<NavigatorState>();

      await tester.pumpWidget(
        MaterialApp(navigatorKey: navigatorKey, home: _cardScreen()),
      );
      await tester.pumpAndSettle();
      final replacedViewId = createdViews.single.single;

      unawaited(
        navigatorKey.currentState!.pushReplacement(
          MaterialPageRoute<void>(builder: (_) => _cardScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(createdViews, hasLength(2));
      expect(createdViews.last.single, isNot(replacedViewId));
      expect(disposeMessages, <List<Object?>>[
        <Object?>['CARD_ADVANCED_COMPONENT', replacedViewId],
      ]);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );
}

Widget _cardScreen() => Scaffold(
      body: AdyenCardComponent(
        configuration: CardComponentConfiguration(
          environment: Environment.test,
          clientKey: 'test_client_key',
          countryCode: 'NL',
        ),
        paymentMethod: const <String, dynamic>{
          'type': 'scheme',
          'name': 'Cards',
        },
        checkout: AdvancedCheckout(
          onSubmit: (_, [__]) async => Finished(resultCode: 'Authorised'),
          onAdditionalDetails: (_) async => Finished(resultCode: 'Authorised'),
        ),
        onPaymentResult: (_) async {},
      ),
    );
