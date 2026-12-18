import 'dart:async';

import 'package:adyen_checkout/src/common/model/payment_result.dart';
import 'package:adyen_checkout/src/components/component_flutter_api.dart';
import 'package:adyen_checkout/src/components/component_platform_api.dart';
import 'package:adyen_checkout/src/components/platform/android_platform_view.dart';
import 'package:adyen_checkout/src/components/platform/component_container.dart';
import 'package:adyen_checkout/src/components/platform/ios_platform_view.dart';
import 'package:adyen_checkout/src/generated/platform_api.g.dart';
import 'package:adyen_checkout/src/logging/adyen_logger.dart';
import 'package:adyen_checkout/src/util/constants.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

abstract class BasePlatformViewComponent extends StatefulWidget {
  final String paymentMethod;
  final Future<void> Function(PaymentResult) onPaymentResult;
  final double initialViewHeight;
  final AdyenLogger adyenLogger;
  abstract final String componentId;
  abstract final Map<String, dynamic> creationParams;
  abstract final String viewType;

  BasePlatformViewComponent({
    super.key,
    required this.paymentMethod,
    required this.onPaymentResult,
    required this.initialViewHeight,
    AdyenLogger? adyenLogger,
  }) : adyenLogger = adyenLogger ?? AdyenLogger.instance;

  void handleComponentCommunication(ComponentCommunicationModel event) {}

  void onFinished(PaymentResultDTO? paymentResultDTO);

  void onResult(ComponentCommunicationModel event) {
    final paymentResult = event.paymentResult;
    if (paymentResult == null) {
      throw Exception('Payment result handling failed');
    }

    switch (paymentResult.type) {
      case PaymentResultEnum.finished:
        onFinished(event.paymentResult);
      case PaymentResultEnum.error:
        _onError(event.paymentResult);
      case PaymentResultEnum.cancelledByUser:
        _onCancelledByUser();
    }
  }

  /// Extension point for subclasses to intercept additional communication
  /// types (e.g. binLookup, binValue) before falling through to
  /// [handleComponentCommunication]. Default delegates directly.
  void handleAdditionalCommunication(ComponentCommunicationModel event) =>
      handleComponentCommunication(event);

  /// Override to provide gesture recognizers for the platform view.
  /// Defaults to null (no extra recognizers).
  Set<Factory<OneSequenceGestureRecognizer>>? get gestureRecognizers => null;

  /// Extra Android surface height clipped outside the visible component.
  double get androidSurfaceHeightReserve => 0;

  void _onError(PaymentResultDTO? paymentResultDTO) =>
      onPaymentResult(PaymentError(reason: paymentResultDTO?.reason));

  void _onCancelledByUser() => onPaymentResult(PaymentCancelledByUser());

  @override
  State<BasePlatformViewComponent> createState() =>
      _BasePlatformViewComponentState();
}

class _BasePlatformViewComponentState extends State<BasePlatformViewComponent> {
  // Payment IDs identify flows, but each Android view measures independently.
  static int _nextResizeId = 0;
  late final String _resizeId = defaultTargetPlatform == TargetPlatform.android
      ? '${widget.componentId}:resize:${_nextResizeId++}'
      : widget.componentId;
  final MessageCodec<Object?> _codec =
      ComponentFlutterInterface.pigeonChannelCodec;
  final ComponentPlatformApi _componentPlatformApi =
      ComponentPlatformApi.instance;
  final GlobalKey _widgetKey = GlobalKey();
  late Widget _platformWidget;
  final ComponentFlutterApi _componentFlutterApi = ComponentFlutterApi.instance;
  late StreamSubscription<ComponentCommunicationModel>
      _componentCommunicationStream;
  double? _androidSurfaceHeight;
  int? viewportHeight;

  @override
  void initState() {
    super.initState();

    _platformWidget = _buildPlatformWidget();
    if (defaultTargetPlatform == TargetPlatform.android &&
        widget.androidSurfaceHeightReserve > 0) {
      _androidSurfaceHeight =
          widget.initialViewHeight + widget.androidSurfaceHeightReserve;
    }
    _componentCommunicationStream = _componentFlutterApi
        .componentCommunicationStream.stream
        .where((event) =>
            event.componentId ==
            (event.type == ComponentCommunicationType.resize
                ? _resizeId
                : widget.componentId))
        .listen(_onComponentCommunication);
  }

  @override
  Widget build(BuildContext context) {
    return ComponentContainer(
      componentWidgetKey: _widgetKey,
      initialViewPortHeight: widget.initialViewHeight,
      viewportHeight: viewportHeight,
      componentWidget: switch (_androidSurfaceHeight) {
        final height? => ClipRect(
            child: OverflowBox(
              alignment: Alignment.topLeft,
              minHeight: height,
              maxHeight: height,
              child: _platformWidget,
            ),
          ),
        null => _platformWidget,
      },
    );
  }

  @override
  void dispose() {
    _componentPlatformApi.onDispose(widget.componentId);
    _componentCommunicationStream.cancel();
    _componentFlutterApi.dispose();
    super.dispose();
  }

  Widget _buildPlatformWidget() {
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return AndroidPlatformView(
          key: UniqueKey(),
          viewType: widget.viewType,
          codec: _codec,
          creationParams: {
            ...widget.creationParams,
            Constants.resizeIdKey: _resizeId
          },
          gestureRecognizers: widget.gestureRecognizers,
          onPlatformViewCreated: _componentPlatformApi.updateViewHeight,
        );
      case TargetPlatform.iOS:
        return IosPlatformView(
          key: UniqueKey(),
          viewType: widget.viewType,
          codec: _codec,
          creationParams: widget.creationParams,
          gestureRecognizers: widget.gestureRecognizers,
          onPlatformViewCreated: _componentPlatformApi.updateViewHeight,
          componentWidgetKey: _widgetKey,
        );
      default:
        throw UnsupportedError('Unsupported platform');
    }
  }

  void _onComponentCommunication(ComponentCommunicationModel event) {
    if (event.type case ComponentCommunicationType.resize) {
      _resizeViewport(event);
    } else if (event.type case ComponentCommunicationType.result) {
      widget.onResult(event);
    } else {
      widget.handleAdditionalCommunication(event);
    }
  }

  void _resizeViewport(ComponentCommunicationModel event) {
    final int? newViewportHeight = event.data is int ? event.data as int : null;
    if (newViewportHeight != null &&
        newViewportHeight > 0 &&
        newViewportHeight != viewportHeight) {
      setState(() {
        final surfaceHeight = _androidSurfaceHeight;
        if (surfaceHeight != null &&
            (viewportHeight == null || newViewportHeight > surfaceHeight)) {
          // Restore validation space when new fields outgrow the texture.
          final requiredHeight =
              newViewportHeight + widget.androidSurfaceHeightReserve;
          if (requiredHeight > surfaceHeight) {
            _androidSurfaceHeight = requiredHeight;
          }
        }
        viewportHeight = newViewportHeight;
      });
    }
  }
}
