import 'dart:async';

import 'package:adyen_checkout/src/checkout_controller.dart';
import 'package:adyen_checkout/src/common/model/payment_result.dart';
import 'package:adyen_checkout/src/components/component_flutter_api.dart';
import 'package:adyen_checkout/src/components/component_platform_api.dart';
import 'package:adyen_checkout/src/components/platform/android_platform_view.dart';
import 'package:adyen_checkout/src/components/platform/component_container.dart';
import 'package:adyen_checkout/src/components/platform/ios_platform_view.dart';
import 'package:adyen_checkout/src/generated/platform_api.g.dart';
import 'package:adyen_checkout/src/logging/adyen_logger.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

abstract class BasePlatformViewComponent extends StatefulWidget {
  final String paymentMethod;
  final Future<void> Function(PaymentResult) onPaymentResult;
  final double initialViewHeight;
  final CheckoutController? controller;
  final AdyenLogger adyenLogger;
  abstract final String componentId;
  abstract final Map<String, dynamic> creationParams;
  abstract final String viewType;

  BasePlatformViewComponent({
    super.key,
    required this.paymentMethod,
    required this.onPaymentResult,
    required this.initialViewHeight,
    this.controller,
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

  void _onError(PaymentResultDTO? paymentResultDTO) =>
      onPaymentResult(PaymentError(reason: paymentResultDTO?.reason));

  void _onCancelledByUser() => onPaymentResult(PaymentCancelledByUser());

  @override
  State<BasePlatformViewComponent> createState() =>
      _BasePlatformViewComponentState();
}

class _BasePlatformViewComponentState extends State<BasePlatformViewComponent> {
  final MessageCodec<Object?> _codec =
      ComponentFlutterInterface.pigeonChannelCodec;
  final ComponentPlatformApi _componentPlatformApi =
      ComponentPlatformApi.instance;
  final GlobalKey _widgetKey = GlobalKey();
  late Widget _platformWidget;
  final ComponentFlutterApi _componentFlutterApi = ComponentFlutterApi.instance;
  late StreamSubscription<ComponentCommunicationModel>
      _componentCommunicationStream;
  int? viewportHeight;
  int? _viewId;

  @override
  void initState() {
    super.initState();

    final controller = widget.controller;
    if (controller != null) {
      attachCheckoutController(controller, this, _submitComponent);
    }

    _platformWidget = _buildPlatformWidget();
    _componentCommunicationStream = _componentFlutterApi
        .componentCommunicationStream.stream
        .where((communicationModel) =>
            communicationModel.componentId == widget.componentId)
        .listen(_onComponentCommunication);
  }

  @override
  void didUpdateWidget(covariant BasePlatformViewComponent oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.controller != widget.controller) {
      final oldController = oldWidget.controller;
      if (oldController != null) {
        detachCheckoutController(oldController, this);
      }
      final newController = widget.controller;
      if (newController != null) {
        attachCheckoutController(newController, this, _submitComponent);
      }
    }
  }

  @override
  void deactivate() {
    final controller = widget.controller;
    if (controller != null) {
      detachCheckoutController(controller, this);
    }
    super.deactivate();
  }

  @override
  void activate() {
    super.activate();
    final controller = widget.controller;
    if (controller != null) {
      attachCheckoutController(controller, this, _submitComponent);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ComponentContainer(
      componentWidgetKey: _widgetKey,
      initialViewPortHeight: widget.initialViewHeight,
      viewportHeight: viewportHeight,
      componentWidget: _platformWidget,
    );
  }

  @override
  void dispose() {
    final controller = widget.controller;
    if (controller != null) {
      detachCheckoutController(controller, this);
    }
    _componentPlatformApi.onDispose(widget.componentId, _viewId);
    _viewId = null;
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
          creationParams: widget.creationParams,
          gestureRecognizers: widget.gestureRecognizers,
          onPlatformViewCreated: _onPlatformViewCreated,
        );
      case TargetPlatform.iOS:
        return IosPlatformView(
          key: UniqueKey(),
          viewType: widget.viewType,
          codec: _codec,
          creationParams: widget.creationParams,
          gestureRecognizers: widget.gestureRecognizers,
          onPlatformViewCreated: _onPlatformViewCreated,
          componentWidgetKey: _widgetKey,
        );
      default:
        throw UnsupportedError('Unsupported platform');
    }
  }

  void _onPlatformViewCreated(int viewId) {
    _viewId = viewId;
    _componentPlatformApi.updateViewHeight(viewId);
  }

  Future<void> _submitComponent() async {
    final viewId = _viewId;
    if (viewId == null) {
      throw StateError('Cannot submit before the platform view is created.');
    }
    await _componentPlatformApi.submitComponent(viewId);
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
        viewportHeight = newViewportHeight;
      });
    }
  }
}
