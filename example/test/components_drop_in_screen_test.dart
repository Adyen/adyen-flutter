// The public API does not let callers create a Checkout, so these tests fake the
// native host APIs behind it.
// ignore_for_file: implementation_imports

import 'dart:async';

import 'package:adyen_checkout/adyen_checkout.dart';
import 'package:adyen_checkout/src/checkout_runtime.dart';
import 'package:adyen_checkout/src/generated/platform_api.g.dart';
import 'package:adyen_checkout_example/network/service.dart';
import 'package:adyen_checkout_example/repositories/session_checkout_repository.dart';
import 'package:adyen_checkout_example/screens/components_drop_in/components_drop_in_screen.dart';
import 'package:adyen_checkout_example/settings/settings_notifier.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeSessionService implements Service {
  final List<Map<String, dynamic>> sessionRequests = [];
  bool failSessions = false;

  @override
  Future<Map<String, dynamic>> createSession(Map<String, dynamic> body) async {
    sessionRequests.add(body);
    if (failSessions) throw Exception('No connection');
    return {'id': 'session-id', 'sessionData': 'session-data'};
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeCheckoutHostApi extends CheckoutHostApi {
  Set<String> unavailableMethodIds = {};
  int setupCount = 0;
  final List<String> dropInCheckoutIds = [];
  final List<String> disposedCheckoutIds = [];

  @override
  Future<CheckoutSetupResultDTO> setupSession(
    SessionResponseDTO sessionResponse,
    CheckoutConfigurationDTO configuration,
    CheckoutCallbacksDTO callbacks,
  ) async =>
      CheckoutSetupResultDTO(
        checkoutId: 'checkout-${++setupCount}',
        regularPaymentMethods: [
          for (final type in ['scheme', 'ideal', 'googlepay', 'applepay'])
            RegularPaymentMethodDTO(id: type, type: type, name: type),
        ],
        storedPaymentMethods: [],
      );

  @override
  Future<bool> isPaymentMethodAvailable(
    String checkoutId,
    String paymentMethodId,
  ) async =>
      !unavailableMethodIds.contains(paymentMethodId);

  @override
  Future<void> startDropIn(String checkoutId) async =>
      dropInCheckoutIds.add(checkoutId);

  @override
  Future<void> disposeCheckout(String checkoutId) async =>
      disposedCheckoutIds.add(checkoutId);
}

class FakeComponentHostApi extends ComponentHostApi {
  @override
  Future<void> dispose(String checkoutId, String componentId) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late FakeSessionService service;
  late FakeCheckoutHostApi hostApi;
  late StreamController<CheckoutEventDTO> events;
  late CheckoutRuntime runtime;

  setUp(() {
    service = FakeSessionService();
    hostApi = FakeCheckoutHostApi();
    events = StreamController<CheckoutEventDTO>.broadcast();
    messenger.setMockMethodCallHandler(
      SystemChannels.platform_views,
      (call) async => null,
    );
  });

  tearDown(() async {
    messenger.setMockMethodCallHandler(SystemChannels.platform_views, null);
    CheckoutRuntime.instance = null;
    runtime.dispose();
    await events.close();
  });

  // The loading indicators animate forever, so pumpAndSettle cannot be used.
  Future<void> pumpFrames(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> openScreen(WidgetTester tester) async {
    // Created here instead of in setUp, so that event callbacks run in the fake
    // async zone of the test.
    runtime = CheckoutRuntime(
      checkoutHostApi: hostApi,
      componentHostApi: FakeComponentHostApi(),
      platformEvents: events.stream,
    );
    CheckoutRuntime.instance = runtime;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ComponentsDropInScreen(
                  repository: SessionCheckoutRepository(
                    service: service,
                    settingsNotifier: SettingsNotifier(),
                  ),
                ),
              ),
            ),
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await pumpFrames(tester);
  }

  List<CheckoutPaymentComponent> components(WidgetTester tester) => tester
      .widgetList<CheckoutPaymentComponent>(
        find.byType(CheckoutPaymentComponent),
      )
      .toList();

  List<String> componentTypes(WidgetTester tester) => [
        for (final component in components(tester))
          component.paymentMethod.type,
      ];

  for (final (platform, walletType) in [
    (TargetPlatform.android, PaymentMethodTypes.googlepay),
    (TargetPlatform.iOS, PaymentMethodTypes.applepay),
  ]) {
    testWidgets('$walletType, iDEAL and Drop-in share one checkout',
        (tester) async {
      await openScreen(tester);

      expect(componentTypes(tester), [walletType, PaymentMethodTypes.ideal]);
      expect(find.text('ideal'), findsOneWidget);

      await tester.tap(find.text('More payment options'));
      await pumpFrames(tester);

      expect(hostApi.dropInCheckoutIds, ['checkout-1']);
      expect(service.sessionRequests, hasLength(1));
      final checkouts = {for (final c in components(tester)) c.checkout};
      expect(checkouts, hasLength(1));
      expect(checkouts.single.isDisposed, isFalse);
    }, variant: TargetPlatformVariant.only(platform));
  }

  testWidgets('dismissing Drop-in renews the checkout for all options',
      (tester) async {
    await openScreen(tester);
    final firstCheckout = components(tester).first.checkout;
    await tester.tap(find.text('More payment options'));

    events.add(
      CheckoutEventDTO(
        type: CheckoutEventTypeDTO.failure,
        checkoutId: 'checkout-1',
        errorCode: CheckoutError.cancelledCode,
      ),
    );
    await pumpFrames(tester);

    expect(find.text('Payment Failed'), findsNothing);
    expect(firstCheckout.isDisposed, isTrue);
    expect(components(tester).first.checkout.isDisposed, isFalse);

    await tester.tap(find.text('More payment options'));
    await pumpFrames(tester);
    expect(hostApi.dropInCheckoutIds, ['checkout-1', 'checkout-2']);
  });

  testWidgets('a failed payment renews the checkout after the dialog closes',
      (tester) async {
    await openScreen(tester);

    events.add(
      CheckoutEventDTO(
        type: CheckoutEventTypeDTO.failure,
        checkoutId: 'checkout-1',
        errorCode: CheckoutError.genericCode,
        errorMessage: 'Declined',
      ),
    );
    await pumpFrames(tester);
    expect(find.text('Generic: Declined'), findsOneWidget);
    expect(hostApi.setupCount, 1);

    await tester.tap(find.text('Close'));
    await pumpFrames(tester);
    expect(hostApi.setupCount, 2);
    expect(find.text('More payment options'), findsOneWidget);
  });

  testWidgets('a completed payment shows the result and leaves the page',
      (tester) async {
    await openScreen(tester);

    events.add(
      CheckoutEventDTO(
        type: CheckoutEventTypeDTO.complete,
        checkoutId: 'checkout-1',
        resultCode: 'Authorised',
        sessionId: 'session-id',
      ),
    );
    await pumpFrames(tester);
    expect(find.text('Result code: Authorised'), findsOneWidget);

    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(find.byType(ComponentsDropInScreen), findsNothing);
    expect(hostApi.setupCount, 1);
  });

  testWidgets('an unavailable component is left out', (tester) async {
    hostApi.unavailableMethodIds = {'googlepay'};
    await openScreen(tester);

    expect(componentTypes(tester), [PaymentMethodTypes.ideal]);
    expect(find.text('More payment options'), findsOneWidget);
  });

  testWidgets('Drop-in stays usable when no component is available',
      (tester) async {
    hostApi.unavailableMethodIds = {'googlepay', 'ideal'};
    await openScreen(tester);

    expect(find.byType(CheckoutPaymentComponent), findsNothing);
    await tester.tap(find.text('Payment options'));
    await pumpFrames(tester);
    expect(hostApi.dropInCheckoutIds, ['checkout-1']);
  });

  testWidgets('a failed setup can be retried', (tester) async {
    service.failSessions = true;
    await openScreen(tester);
    expect(find.textContaining('No connection'), findsOneWidget);

    service.failSessions = false;
    await tester.tap(find.text('Retry'));
    await pumpFrames(tester);
    expect(find.text('More payment options'), findsOneWidget);
  });

  testWidgets('leaving the page disposes the checkout', (tester) async {
    await openScreen(tester);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(hostApi.disposedCheckoutIds, ['checkout-1']);
  });
}
