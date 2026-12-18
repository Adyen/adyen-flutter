import 'package:adyen_checkout/src/components/component_flutter_api.dart';
import 'package:adyen_checkout/src/components/platform/android_platform_view.dart';
import 'package:adyen_checkout/src/components/platform/base_platform_view_component.dart';
import 'package:adyen_checkout/src/components/platform/component_container.dart';
import 'package:adyen_checkout/src/generated/platform_api.g.dart';
import 'package:adyen_checkout/src/util/constants.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'utils/component_channel_mock.dart';

void main() {
  testWidgets('validation resizes the viewport without stretching the card',
      (tester) async {
    const update =
        'dev.flutter.pigeon.adyen_checkout.ComponentPlatformInterface.updateViewHeight';
    mockPigeonChannel(update);
    mockPigeonChannel(ComponentChannels.dispose);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform_views, (_) async => null);
    addTearDown(() {
      unmockPigeonChannel(update);
      unmockPigeonChannel(ComponentChannels.dispose);
    });

    final card = _CardView();
    await tester.pumpWidget(Directionality(
      textDirection: TextDirection.ltr,
      child: SingleChildScrollView(child: card),
    ));
    final surface = find.byType(AndroidPlatformView);
    final initialSize = tester.getSize(surface);
    final origin = tester.getTopLeft(surface);

    Future<void> resize(int height) async {
      ComponentFlutterApi.instance.onComponentCommunication(
        ComponentCommunicationModel(
          componentId: card.componentId,
          type: ComponentCommunicationType.resize,
          data: height,
        ),
      );
      await tester.pumpAndSettle();
      expect(
          tester.getSize(find.byType(ComponentContainer)).height, height + 8);
      expect(tester.getTopLeft(surface), origin);
      expect(tester.getSize(surface).height, greaterThanOrEqualTo(height));
    }

    await resize(290);
    expect(tester.getSize(surface), initialSize);
    await resize(350);
    expect(tester.getSize(surface), initialSize);
    await resize(290);
    expect(tester.getSize(surface), initialSize);
    await resize(520);
    await resize(290);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));
}

class _CardView extends BasePlatformViewComponent {
  _CardView()
      : super(
          paymentMethod: 'scheme',
          onPaymentResult: (_) async {},
          initialViewHeight: 294,
        );

  @override
  final String componentId = 'test-card';
  @override
  final String viewType = Constants.cardComponentAdvancedKey;
  @override
  final Map<String, dynamic> creationParams = {};
  @override
  void onFinished(PaymentResultDTO? paymentResultDTO) {}
}
