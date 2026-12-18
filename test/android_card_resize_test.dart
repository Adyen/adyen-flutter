import 'package:adyen_checkout/adyen_checkout.dart';
import 'package:adyen_checkout/src/components/blik/blik_session_component.dart';
import 'package:adyen_checkout/src/components/card/card_session_component.dart';
import 'package:adyen_checkout/src/components/component_flutter_api.dart';
import 'package:adyen_checkout/src/components/platform/android_platform_view.dart';
import 'package:adyen_checkout/src/components/platform/base_platform_view_component.dart';
import 'package:adyen_checkout/src/components/platform/component_container.dart';
import 'package:adyen_checkout/src/components/platform/ios_platform_view.dart';
import 'package:adyen_checkout/src/generated/platform_api.g.dart';
import 'package:adyen_checkout/src/util/constants.dart';
import 'package:adyen_checkout/src/util/dto_mapper.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'utils/component_channel_mock.dart';

void main() {
  final textureHeights = <double>[];
  setUp(() {
    textureHeights.clear();
    const update =
        'dev.flutter.pigeon.adyen_checkout.ComponentPlatformInterface.updateViewHeight';
    mockPigeonChannel(update);
    mockPigeonChannel(ComponentChannels.dispose);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform_views, (call) async {
      if (defaultTargetPlatform != TargetPlatform.android) return null;
      if (call.method == 'create' || call.method == 'resize') {
        final args = call.arguments as Map;
        textureHeights.add(args['height'] as double);
        if (call.method == 'create') {
          expect(args['hybrid'], isNot(true));
          return args['id'] as int;
        }
        return {'width': args['width'], 'height': args['height']};
      }
      return null;
    });
    addTearDown(() {
      unmockPigeonChannel(update);
      unmockPigeonChannel(ComponentChannels.dispose);
    });
  });

  Future<void> checkLayout(
      WidgetTester tester, BasePlatformViewComponent component,
      {required bool reserveSpace, int firstHeight = 290}) async {
    var taps = 0;
    const button = Key('below-component');
    await tester.pumpWidget(Directionality(
      textDirection: TextDirection.ltr,
      child: SingleChildScrollView(
        child: Column(children: [
          component,
          GestureDetector(
            key: button,
            behavior: HitTestBehavior.opaque,
            onTap: () => taps++,
            child: const SizedBox(height: 48, width: 240),
          ),
        ]),
      ),
    ));
    final surface = find.byType(defaultTargetPlatform == TargetPlatform.android
        ? AndroidPlatformView
        : IosPlatformView);
    final origin = tester.getTopLeft(surface);
    final resizeId = defaultTargetPlatform == TargetPlatform.android
        ? tester
            .widget<AndroidPlatformView>(surface)
            .creationParams[Constants.resizeIdKey] as String
        : component.componentId;

    Future<void> resize(int height, double expectedSurface) async {
      ComponentFlutterApi.instance.onComponentCommunication(
        ComponentCommunicationModel(
          componentId: resizeId,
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
      final previousTaps = taps;
      await tester.tap(find.byKey(button));
      expect(taps, previousTaps + 1);
    }

    final reserved = firstHeight > 294 ? firstHeight + 96.0 : 390.0;
    await resize(firstHeight, reserved);
    if (reserveSpace) {
      expect(textureHeights.last, reserved);
      textureHeights.clear();
    }
    await resize(firstHeight + 60, reserved);
    await resize(firstHeight, reserved);
    // Dynamic fields expand the form, then validation adds another row.
    await resize(490, 586);
    await resize(550, 586);
    await resize(firstHeight, 586);
    if (reserveSpace) {
      expect(textureHeights, [586.0]);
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
      'two cards in the same flow receive independent Android measurements',
      (tester) async {
    await tester.pumpWidget(Directionality(
      textDirection: TextDirection.ltr,
      child: SingleChildScrollView(child: Column(children: [card(), card()])),
    ));
    final views = tester
        .widgetList<AndroidPlatformView>(find.byType(AndroidPlatformView));
    final ids = views
        .map((view) => view.creationParams[Constants.resizeIdKey] as String)
        .toList();
    expect(ids.toSet(), hasLength(2));
    for (final (index, id) in ids.indexed) {
      ComponentFlutterApi.instance.onComponentCommunication(
        ComponentCommunicationModel(
            componentId: id,
            type: ComponentCommunicationType.resize,
            data: 250 + index * 50),
      );
    }
    await tester.pumpAndSettle();
    final containers =
        tester.widgetList<ComponentContainer>(find.byType(ComponentContainer));
    expect(containers.map((view) => view.viewportHeight), [250, 300]);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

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
