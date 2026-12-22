import 'dart:async';

import 'package:adyen_checkout/adyen_checkout.dart';
import 'package:adyen_checkout/src/components/card/card_advanced_component.dart';
import 'package:adyen_checkout/src/components/card/card_session_component.dart';
import 'package:adyen_checkout/src/components/component_flutter_api.dart';
import 'package:adyen_checkout/src/components/platform/component_container.dart';
import 'package:adyen_checkout/src/generated/platform_api.g.dart';
import 'package:adyen_checkout/src/util/dto_mapper.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leak_tracker_flutter_testing/leak_tracker_flutter_testing.dart';

import 'utils/component_channel_mock.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<List<Object?>> submitMessages;
  late List<List<Object?>> updateViewHeightMessages;
  late List<List<Object?>> disposeMessages;
  late bool completePlatformViewCreation;

  setUp(() {
    rootBundle.clear();
    submitMessages = <List<Object?>>[];
    updateViewHeightMessages = <List<Object?>>[];
    disposeMessages = <List<Object?>>[];
    completePlatformViewCreation = true;

    mockPigeonChannel(
      ComponentChannels.submitComponent,
      capturedMessages: submitMessages,
    );
    mockPigeonChannel(
      ComponentChannels.updateViewHeight,
      capturedMessages: updateViewHeightMessages,
    );
    mockPigeonChannel(
      ComponentChannels.dispose,
      capturedMessages: disposeMessages,
    );

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      SystemChannels.platform_views,
      (MethodCall methodCall) async {
        if (methodCall.method == 'create' && !completePlatformViewCreation) {
          return Completer<Object?>().future;
        }
        return null;
      },
    );
  });

  tearDown(() {
    unmockPigeonChannel(ComponentChannels.submitComponent);
    unmockPigeonChannel(ComponentChannels.updateViewHeight);
    unmockPigeonChannel(ComponentChannels.dispose);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform_views, null);
  });

  group('CheckoutController standalone', () {
    test('submit throws StateError when never attached', () async {
      final controller = CheckoutController();

      await expectLater(controller.submit(), throwsStateError);
      expect(submitMessages, isEmpty);
    });
  });

  group('AdyenCardComponent configuration validation', () {
    test(
        'throws ArgumentError when showSubmitButton is false without controller',
        () {
      expect(
        () => AdyenCardComponent(
          configuration: _cardConfig(showSubmitButton: false),
          paymentMethod: _newCardPaymentMethod,
          checkout: _advancedCheckout(),
          onPaymentResult: (_) async {},
        ),
        throwsArgumentError,
      );
    });

    test('allows showSubmitButton true without controller', () {
      expect(
        () => AdyenCardComponent(
          configuration: _cardConfig(showSubmitButton: true),
          paymentMethod: _newCardPaymentMethod,
          checkout: _advancedCheckout(),
          onPaymentResult: (_) async {},
        ),
        returnsNormally,
      );
    });
  });

  group('AdyenCardComponent + CheckoutController lifecycle', () {
    testWidgets(
      'submits with the created platform viewId in advanced flow on iOS',
      (tester) async {
        final controller = CheckoutController();

        await tester.pumpWidget(
          MaterialApp(
            home: AdyenCardComponent(
              configuration: _cardConfig(showSubmitButton: false),
              paymentMethod: _newCardPaymentMethod,
              checkout: _advancedCheckout(),
              onPaymentResult: (_) async {},
              controller: controller,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(updateViewHeightMessages, hasLength(1));
        final createdViewId = updateViewHeightMessages.single.single as int;

        await controller.submit();

        expect(submitMessages, hasLength(1));
        expect(submitMessages.single, <Object?>[createdViewId]);

        final cardWidget = tester.widget<CardAdvancedComponent>(
          find.byType(CardAdvancedComponent),
        );
        expect(cardWidget.cardComponentConfiguration.showSubmitButton, false);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
    );

    testWidgets(
      'submits with the created platform viewId in advanced flow on Android',
      (tester) async {
        final controller = CheckoutController();

        await tester.pumpWidget(
          MaterialApp(
            home: AdyenCardComponent(
              configuration: _cardConfig(showSubmitButton: false),
              paymentMethod: _newCardPaymentMethod,
              checkout: _advancedCheckout(),
              onPaymentResult: (_) async {},
              controller: controller,
            ),
          ),
        );
        await tester.pump();
        await tester.pump();

        expect(updateViewHeightMessages, hasLength(1));
        final createdViewId = updateViewHeightMessages.single.single as int;

        await controller.submit();

        expect(submitMessages, hasLength(1));
        expect(submitMessages.single, <Object?>[createdViewId]);

        final cardWidget = tester.widget<CardAdvancedComponent>(
          find.byType(CardAdvancedComponent),
        );
        expect(cardWidget.cardComponentConfiguration.showSubmitButton, false);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.android),
    );

    testWidgets(
      'submit throws StateError before platform view is created',
      (tester) async {
        completePlatformViewCreation = false;
        final controller = CheckoutController();

        await tester.pumpWidget(
          MaterialApp(
            home: AdyenCardComponent(
              configuration: _cardConfig(showSubmitButton: false),
              paymentMethod: _newCardPaymentMethod,
              checkout: _advancedCheckout(),
              onPaymentResult: (_) async {},
              controller: controller,
            ),
          ),
        );
        await tester.pump();
        await tester.pump();

        expect(updateViewHeightMessages, isEmpty);
        await expectLater(controller.submit(), throwsStateError);
        expect(submitMessages, isEmpty);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
    );

    testWidgets(
      'detaches on dispose and allows reusing controller on a new widget',
      (tester) async {
        final controller = CheckoutController();

        await tester.pumpWidget(
          MaterialApp(
            home: AdyenCardComponent(
              configuration: _cardConfig(showSubmitButton: false),
              paymentMethod: _newCardPaymentMethod,
              checkout: _advancedCheckout(),
              onPaymentResult: (_) async {},
              controller: controller,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));
        await tester.pumpAndSettle();

        await expectLater(controller.submit(), throwsStateError);

        await tester.pumpWidget(
          MaterialApp(
            home: AdyenCardComponent(
              configuration: _cardConfig(showSubmitButton: false),
              paymentMethod: _newCardPaymentMethod,
              checkout: _advancedCheckout(),
              onPaymentResult: (_) async {},
              controller: controller,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final secondViewId = updateViewHeightMessages.last.single as int;
        await controller.submit();

        expect(submitMessages, hasLength(1));
        expect(submitMessages.single, <Object?>[secondViewId]);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
    );

    testWidgets(
      'throws StateError when attaching same controller to two active components',
      (tester) async {
        final controller = CheckoutController();

        await tester.pumpWidget(
          MaterialApp(
            home: SingleChildScrollView(
              child: Column(
                children: [
                  AdyenCardComponent(
                    configuration: _cardConfig(showSubmitButton: false),
                    paymentMethod: _newCardPaymentMethod,
                    checkout: _advancedCheckout(),
                    onPaymentResult: (_) async {},
                    controller: controller,
                  ),
                  AdyenCardComponent(
                    configuration: _cardConfig(showSubmitButton: false),
                    paymentMethod: _newCardPaymentMethod,
                    checkout: _advancedCheckout(),
                    onPaymentResult: (_) async {},
                    controller: controller,
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump();

        expect(tester.takeException(), isA<StateError>());
      },
      experimentalLeakTesting: LeakTesting.settings.withIgnoredAll(),
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
    );

    testWidgets(
      'handles controller swap in didUpdateWidget',
      (tester) async {
        final firstController = CheckoutController();
        final secondController = CheckoutController();

        await tester.pumpWidget(
          MaterialApp(
            home: _SwappableControllerCard(
              controller: firstController,
              checkout: _advancedCheckout(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final viewId = updateViewHeightMessages.single.single as int;

        await tester.pumpWidget(
          MaterialApp(
            home: _SwappableControllerCard(
              controller: secondController,
              checkout: _advancedCheckout(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await expectLater(firstController.submit(), throwsStateError);
        await secondController.submit();

        expect(submitMessages, hasLength(1));
        expect(submitMessages.single, <Object?>[viewId]);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
    );

    testWidgets(
      'disposes only the replaced platform view when a card screen replaces another',
      (tester) async {
        final navigatorKey = GlobalKey<NavigatorState>();
        final controller = CheckoutController();
        Widget cardScreen(CheckoutController controller) => Scaffold(
              body: AdyenCardComponent(
                configuration: _cardConfig(showSubmitButton: false),
                paymentMethod: _newCardPaymentMethod,
                checkout: _advancedCheckout(),
                onPaymentResult: (_) async {},
                controller: controller,
              ),
            );

        await tester.pumpWidget(
          MaterialApp(
            navigatorKey: navigatorKey,
            home: cardScreen(CheckoutController()),
          ),
        );
        await tester.pumpAndSettle();
        final replacedViewId = updateViewHeightMessages.single.single as int;

        unawaited(
          navigatorKey.currentState!.pushReplacement(
            MaterialPageRoute<void>(builder: (_) => cardScreen(controller)),
          ),
        );
        await tester.pumpAndSettle();
        final currentViewId = updateViewHeightMessages.last.single as int;
        await controller.submit();

        expect(currentViewId, isNot(replacedViewId));
        expect(disposeMessages, <List<Object?>>[
          <Object?>['CARD_ADVANCED_COMPONENT', replacedViewId],
        ]);
        expect(submitMessages.single, <Object?>[currentViewId]);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
    );

    testWidgets(
      'survives widget key replacement without throwing or losing attachment',
      (tester) async {
        final controller = CheckoutController();

        await tester.pumpWidget(
          MaterialApp(
            home: AdyenCardComponent(
              key: const ValueKey('first'),
              configuration: _cardConfig(showSubmitButton: false),
              paymentMethod: _newCardPaymentMethod,
              checkout: _advancedCheckout(),
              onPaymentResult: (_) async {},
              controller: controller,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.pumpWidget(
          MaterialApp(
            home: AdyenCardComponent(
              key: const ValueKey('second'),
              configuration: _cardConfig(showSubmitButton: false),
              paymentMethod: _newCardPaymentMethod,
              checkout: _advancedCheckout(),
              onPaymentResult: (_) async {},
              controller: controller,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        final secondViewId = updateViewHeightMessages.last.single as int;
        await controller.submit();

        expect(submitMessages, hasLength(1));
        expect(submitMessages.single, <Object?>[secondViewId]);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
    );

    testWidgets(
      'preserves platform view across parent rebuild after cold SDK version load',
      (tester) async {
        final controller = CheckoutController();
        final rebuildNotifier = ValueNotifier<bool>(false);
        addTearDown(rebuildNotifier.dispose);

        await tester.pumpWidget(
          MaterialApp(
            home: ValueListenableBuilder<bool>(
              valueListenable: rebuildNotifier,
              builder: (context, isLoading, _) => Column(
                children: [
                  AdyenCardComponent(
                    configuration: _cardConfig(showSubmitButton: false),
                    paymentMethod: _newCardPaymentMethod,
                    checkout: _advancedCheckout(),
                    onPaymentResult: (_) async {},
                    controller: controller,
                  ),
                  Text(isLoading ? 'submitting' : 'idle'),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(updateViewHeightMessages, hasLength(1));
        expect(disposeMessages, isEmpty);
        final originalViewId = updateViewHeightMessages.single.single as int;

        // Simulate setState(() => _isLoading = true) inside AdvancedCheckout.onSubmit
        // after the SDK version has been cached on the first build.
        rebuildNotifier.value = true;
        await tester.pumpAndSettle();

        expect(find.text('submitting'), findsOneWidget);
        expect(disposeMessages, isEmpty);
        expect(updateViewHeightMessages, hasLength(1));

        await controller.submit();
        expect(submitMessages, hasLength(1));
        expect(submitMessages.single, <Object?>[originalViewId]);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
    );
  });

  group('Unsupported flows (stored card)', () {
    testWidgets(
      'stored card ignores controller, keeps showSubmitButton true, and submit throws StateError',
      (tester) async {
        final controller = CheckoutController();

        await tester.pumpWidget(
          MaterialApp(
            home: AdyenCardComponent(
              configuration: _cardConfig(showSubmitButton: false),
              paymentMethod: _storedCardPaymentMethod,
              checkout: _advancedCheckout(),
              onPaymentResult: (_) async {},
              controller: controller,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final cardWidget = tester.widget<CardAdvancedComponent>(
          find.byType(CardAdvancedComponent),
        );
        expect(cardWidget.isStoredPaymentMethod, true);
        expect(cardWidget.cardComponentConfiguration.showSubmitButton, true);
        expect(cardWidget.controller, isNull);

        await expectLater(controller.submit(), throwsStateError);
        expect(submitMessages, isEmpty);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
    );

    testWidgets(
      'stored card in Sessions flow ignores controller and keeps showSubmitButton true',
      (tester) async {
        final controller = CheckoutController();

        await tester.pumpWidget(
          MaterialApp(
            home: AdyenCardComponent(
              configuration: _cardConfig(showSubmitButton: false),
              paymentMethod: _storedCardPaymentMethod,
              checkout: _sessionCheckout(),
              onPaymentResult: (_) async {},
              controller: controller,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final cardWidget = tester.widget<CardSessionComponent>(
          find.byType(CardSessionComponent),
        );
        expect(cardWidget.cardComponentConfiguration.showSubmitButton, true);
        expect(cardWidget.controller, isNull);

        await expectLater(controller.submit(), throwsStateError);
        expect(submitMessages, isEmpty);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
    );
  });

  group('Sessions flow custom pay button', () {
    testWidgets(
      'attaches the controller, hides the SDK pay button and submits with the created viewId',
      (tester) async {
        final controller = CheckoutController();

        await tester.pumpWidget(
          MaterialApp(
            home: AdyenCardComponent(
              configuration: _cardConfig(showSubmitButton: false),
              paymentMethod: _newCardPaymentMethod,
              checkout: _sessionCheckout(),
              onPaymentResult: (_) async {},
              controller: controller,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final cardWidget = tester.widget<CardSessionComponent>(
          find.byType(CardSessionComponent),
        );
        expect(cardWidget.cardComponentConfiguration.showSubmitButton, false);
        expect(cardWidget.controller, same(controller));

        final createdViewId = updateViewHeightMessages.single.single as int;
        await controller.submit();

        expect(submitMessages, hasLength(1));
        expect(submitMessages.single, <Object?>[createdViewId]);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
    );

    test(
        'throws ArgumentError when showSubmitButton is false without controller',
        () {
      expect(
        () => AdyenCardComponent(
          configuration: _cardConfig(showSubmitButton: false),
          paymentMethod: _newCardPaymentMethod,
          checkout: _sessionCheckout(),
          onPaymentResult: (_) async {},
        ),
        throwsArgumentError,
      );
    });
  });

  group('onPaymentStarted', () {
    setUp(() {
      mockPigeonChannel(ComponentChannels.paymentsResult);
    });

    tearDown(() {
      unmockPigeonChannel(ComponentChannels.paymentsResult);
    });

    testWidgets(
      'is called on paymentStarted and does not trigger on onSubmit alone in Advanced flow',
      (tester) async {
        final calls = <String>[];

        await tester.pumpWidget(
          MaterialApp(
            home: AdyenCardComponent(
              configuration: _cardConfig(),
              paymentMethod: _newCardPaymentMethod,
              checkout: AdvancedCheckout(
                onSubmit: (_, [__]) async {
                  calls.add('AdvancedCheckout.onSubmit');
                  return Finished(resultCode: 'Authorised');
                },
                onAdditionalDetails: (_) async =>
                    Finished(resultCode: 'Authorised'),
              ),
              onPaymentResult: (_) async {},
              onPaymentStarted: () => calls.add('onPaymentStarted'),
            ),
          ),
        );
        await tester.pumpAndSettle();

        ComponentFlutterApi.instance.onComponentCommunication(
          ComponentCommunicationModel(
            type: ComponentCommunicationType.paymentStarted,
            componentId: 'CARD_ADVANCED_COMPONENT',
          ),
        );
        ComponentFlutterApi.instance.onComponentCommunication(
          ComponentCommunicationModel(
            type: ComponentCommunicationType.onSubmit,
            componentId: 'CARD_ADVANCED_COMPONENT',
            data: '{}',
          ),
        );
        await tester.pump();
        await tester.pump();

        expect(
            calls, <String>['onPaymentStarted', 'AdvancedCheckout.onSubmit']);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
    );

    testWidgets(
      'is called when the native Sessions component emits paymentStarted',
      (tester) async {
        var onPaymentStartedCount = 0;

        await tester.pumpWidget(
          MaterialApp(
            home: AdyenCardComponent(
              configuration: _cardConfig(),
              paymentMethod: _newCardPaymentMethod,
              checkout: _sessionCheckout(),
              onPaymentResult: (_) async {},
              onPaymentStarted: () => onPaymentStartedCount++,
            ),
          ),
        );
        await tester.pumpAndSettle();

        ComponentFlutterApi.instance.onComponentCommunication(
          ComponentCommunicationModel(
            type: ComponentCommunicationType.paymentStarted,
            componentId: 'CARD_SESSION_COMPONENT',
          ),
        );
        await tester.pump();
        await tester.pump();

        expect(onPaymentStartedCount, 1);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
    );

    testWidgets(
      'is not called for events of other components',
      (tester) async {
        var onPaymentStartedCount = 0;

        await tester.pumpWidget(
          MaterialApp(
            home: AdyenCardComponent(
              configuration: _cardConfig(),
              paymentMethod: _newCardPaymentMethod,
              checkout: _sessionCheckout(),
              onPaymentResult: (_) async {},
              onPaymentStarted: () => onPaymentStartedCount++,
            ),
          ),
        );
        await tester.pumpAndSettle();

        ComponentFlutterApi.instance.onComponentCommunication(
          ComponentCommunicationModel(
            type: ComponentCommunicationType.paymentStarted,
            componentId: 'CARD_ADVANCED_COMPONENT',
          ),
        );
        await tester.pump();
        await tester.pump();

        expect(onPaymentStartedCount, 0);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
    );

    testWidgets(
      'is not called when only onSubmit arrives without paymentStarted',
      (tester) async {
        var onPaymentStartedCount = 0;
        var onSubmitCount = 0;

        await tester.pumpWidget(
          MaterialApp(
            home: AdyenCardComponent(
              configuration: _cardConfig(),
              paymentMethod: _newCardPaymentMethod,
              checkout: AdvancedCheckout(
                onSubmit: (_, [__]) async {
                  onSubmitCount++;
                  return Finished(resultCode: 'Authorised');
                },
                onAdditionalDetails: (_) async =>
                    Finished(resultCode: 'Authorised'),
              ),
              onPaymentResult: (_) async {},
              onPaymentStarted: () => onPaymentStartedCount++,
            ),
          ),
        );
        await tester.pumpAndSettle();

        ComponentFlutterApi.instance.onComponentCommunication(
          ComponentCommunicationModel(
            type: ComponentCommunicationType.onSubmit,
            componentId: 'CARD_ADVANCED_COMPONENT',
            data: '{}',
          ),
        );
        await tester.pump();
        await tester.pump();

        expect(onPaymentStartedCount, 0);
        expect(onSubmitCount, 1);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
    );
  });

  group('Initial height heuristics', () {
    testWidgets(
      'reduces initial height when showSubmitButton is false on iOS',
      (tester) async {
        final controller = CheckoutController();

        await tester.pumpWidget(
          MaterialApp(
            home: AdyenCardComponent(
              configuration: _cardConfig(showSubmitButton: true),
              paymentMethod: _newCardPaymentMethod,
              checkout: _advancedCheckout(),
              onPaymentResult: (_) async {},
            ),
          ),
        );
        await tester.pumpAndSettle();
        final visibleHeight = tester
            .widget<ComponentContainer>(find.byType(ComponentContainer))
            .initialViewPortHeight;

        await tester.pumpWidget(
          MaterialApp(
            home: AdyenCardComponent(
              configuration: _cardConfig(showSubmitButton: false),
              paymentMethod: _newCardPaymentMethod,
              checkout: _advancedCheckout(),
              onPaymentResult: (_) async {},
              controller: controller,
            ),
          ),
        );
        await tester.pumpAndSettle();
        final hiddenHeight = tester
            .widget<ComponentContainer>(find.byType(ComponentContainer))
            .initialViewPortHeight;

        expect(hiddenHeight, lessThan(visibleHeight));
      },
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
    );

    testWidgets(
      'reduces initial height when showSubmitButton is false on Android',
      (tester) async {
        final controller = CheckoutController();

        await tester.pumpWidget(
          MaterialApp(
            home: AdyenCardComponent(
              configuration: _cardConfig(showSubmitButton: true),
              paymentMethod: _newCardPaymentMethod,
              checkout: _advancedCheckout(),
              onPaymentResult: (_) async {},
            ),
          ),
        );
        await tester.pump();
        await tester.pump();
        final visibleHeight = tester
            .widget<ComponentContainer>(find.byType(ComponentContainer))
            .initialViewPortHeight;

        await tester.pumpWidget(
          MaterialApp(
            home: AdyenCardComponent(
              configuration: _cardConfig(showSubmitButton: false),
              paymentMethod: _newCardPaymentMethod,
              checkout: _advancedCheckout(),
              onPaymentResult: (_) async {},
              controller: controller,
            ),
          ),
        );
        await tester.pump();
        await tester.pump();
        final hiddenHeight = tester
            .widget<ComponentContainer>(find.byType(ComponentContainer))
            .initialViewPortHeight;

        expect(hiddenHeight, lessThan(visibleHeight));
      },
      variant: TargetPlatformVariant.only(TargetPlatform.android),
    );
  });
}

const Map<String, dynamic> _newCardPaymentMethod = <String, dynamic>{
  'type': 'scheme',
  'name': 'Cards',
};

const Map<String, dynamic> _storedCardPaymentMethod = <String, dynamic>{
  'id': 'stored-card-id',
  'type': 'scheme',
  'supportedShopperInteractions': <String>['Ecommerce'],
};

CardComponentConfiguration _cardConfig({bool showSubmitButton = true}) =>
    CardComponentConfiguration(
      environment: Environment.test,
      clientKey: 'test_client_key',
      countryCode: 'NL',
      showSubmitButton: showSubmitButton,
    );

AdvancedCheckout _advancedCheckout() => AdvancedCheckout(
      onSubmit: (_, [__]) async => Finished(resultCode: 'Authorised'),
      onAdditionalDetails: (_) async => Finished(resultCode: 'Authorised'),
    );

SessionCheckout _sessionCheckout() => SessionCheckout(
      id: 'session-id',
      sessionData: 'session-data',
      paymentMethods: const <String, dynamic>{
        'paymentMethods': <Map<String, dynamic>>[_newCardPaymentMethod],
      },
    );

class _SwappableControllerCard extends StatelessWidget {
  final CheckoutController controller;
  final AdvancedCheckout checkout;

  const _SwappableControllerCard({
    required this.controller,
    required this.checkout,
  });

  @override
  Widget build(BuildContext context) {
    return CardAdvancedComponent(
      cardComponentConfiguration: _cardConfig(showSubmitButton: false)
          .toDTO('1.0.0', showSubmitButton: false),
      paymentMethod: '{"type":"scheme"}',
      advancedCheckout: checkout,
      onPaymentResult: (_) async {},
      initialViewHeight: 200,
      isStoredPaymentMethod: false,
      controller: controller,
    );
  }
}
