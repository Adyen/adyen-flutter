import 'package:adyen_checkout/adyen_checkout.dart';
import 'package:adyen_checkout/src/components/blik/blik_session_component.dart';
import 'package:adyen_checkout/src/components/card/card_session_component.dart';
import 'package:adyen_checkout/src/components/component_flutter_api.dart';
import 'package:adyen_checkout/src/components/platform/android_platform_view.dart';
import 'package:adyen_checkout/src/components/platform/base_platform_view_component.dart';
import 'package:adyen_checkout/src/components/platform/component_container.dart';
import 'package:adyen_checkout/src/components/platform/ios_platform_view.dart';
import 'package:adyen_checkout/src/generated/platform_api.g.dart';
import 'package:adyen_checkout/src/util/dto_mapper.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'utils/component_channel_mock.dart';

void main() {
  Future<void> checkLayout(
      WidgetTester tester, BasePlatformViewComponent component,
      {required bool reserveSpace, int firstHeight = 290}) async {
    const update =
        'dev.flutter.pigeon.adyen_checkout.ComponentPlatformInterface.updateViewHeight';
    mockPigeonChannel(update);
    mockPigeonChannel(ComponentChannels.dispose);
    final hybridRequests = <bool>[];
    tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform_views, (call) async {
      if (defaultTargetPlatform == TargetPlatform.android &&
          call.method == 'create') {
        hybridRequests.add(call.arguments['hybrid'] == true);
      }
      return null;
    });
    addTearDown(() {
      unmockPigeonChannel(update);
      unmockPigeonChannel(ComponentChannels.dispose);
    });

    await tester.pumpWidget(Directionality(
      textDirection: TextDirection.ltr,
      child: SingleChildScrollView(child: component),
    ));
    final surface = find.byType(defaultTargetPlatform == TargetPlatform.android
        ? AndroidPlatformView
        : IosPlatformView);
    final origin = tester.getTopLeft(surface);

    Future<void> resize(int height, double expectedSurface) async {
      ComponentFlutterApi.instance.onComponentCommunication(
        ComponentCommunicationModel(
          componentId: component.componentId,
          type: ComponentCommunicationType.resize,
          data: height,
        ),
      );
      await tester.pumpAndSettle();
      expect(
          tester.getSize(find.byType(ComponentContainer)).height, height + 8);
      expect(tester.getTopLeft(surface), origin);
      expect(tester.getSize(surface).height,
          reserveSpace ? expectedSurface : height + 8);
    }

    final reserved = firstHeight > 294 ? firstHeight + 96.0 : 390.0;
    await resize(firstHeight, reserved);
    await resize(firstHeight + 60, reserved);
    await resize(firstHeight, reserved);
    await resize(520, 520);
    await resize(firstHeight, 520);
    if (defaultTargetPlatform == TargetPlatform.android) {
      expect(hybridRequests, [false],
          reason: 'Do not force traditional Hybrid Composition on Android.');
    }
  }

  final session =
      SessionDTO(id: 'id', sessionData: 'data', paymentMethodsJson: '{}');
  CardSessionComponent card() => CardSessionComponent(
        session: session,
        cardComponentConfiguration: CardComponentConfiguration(
          environment: Environment.test,
          clientKey: 'test_key',
          countryCode: 'NL',
        ).toDTO('1.0.0'),
        isStoredPaymentMethod: false,
        paymentMethod: 'scheme',
        onPaymentResult: (_) async {},
        initialViewHeight: 294,
      );

  testWidgets(
      'card reserves validation space only on Android',
      (tester) => checkLayout(tester, card(),
          reserveSpace: defaultTargetPlatform == TargetPlatform.android),
      variant: TargetPlatformVariant(
          <TargetPlatform>{TargetPlatform.android, TargetPlatform.iOS}));

  testWidgets(
      'taller initial measurement keeps the full validation reserve',
      (tester) =>
          checkLayout(tester, card(), reserveSpace: true, firstHeight: 370),
      variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets('BLIK follows the viewport without reserving space',
      (tester) async {
    final blik = BlikSessionComponent(
      session: session,
      blikComponentConfiguration: BlikComponentConfiguration(
        environment: Environment.test,
        clientKey: 'test_key',
        countryCode: 'PL',
      ).toDTO('1.0.0'),
      paymentMethod: 'blik',
      onPaymentResult: (_) async {},
      initialViewHeight: 294,
    );
    await checkLayout(tester, blik, reserveSpace: false);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));
}
