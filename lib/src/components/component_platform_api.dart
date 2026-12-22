import 'package:adyen_checkout/src/generated/platform_api.g.dart';

class ComponentPlatformApi implements ComponentPlatformInterface {
  ComponentPlatformApi._init();

  static ComponentPlatformApi? _instance;

  static ComponentPlatformApi get instance =>
      _instance ??= ComponentPlatformApi._init();

  final ComponentPlatformInterface _componentPlatformInterface =
      ComponentPlatformInterface();

  @override
  Future<void> updateViewHeight(int viewId) async =>
      _componentPlatformInterface.updateViewHeight(viewId);

  @override
  Future<void> submitComponent(int viewId) async =>
      _componentPlatformInterface.submitComponent(viewId);

  @override
  Future<void> onPaymentsResult(
    String componentId,
    PaymentEventDTO paymentEventDTO,
  ) async {
    _componentPlatformInterface.onPaymentsResult(componentId, paymentEventDTO);
  }

  @override
  Future<void> onPaymentsDetailsResult(
    String componentId,
    PaymentEventDTO paymentEventDTO,
  ) async =>
      _componentPlatformInterface.onPaymentsDetailsResult(
        componentId,
        paymentEventDTO,
      );

  @override
  Future<InstantPaymentSetupResultDTO> isInstantPaymentSupportedByPlatform(
    InstantPaymentConfigurationDTO instantPaymentConfigurationDTO,
    String paymentMethodResponse,
    String componentId,
  ) async =>
      _componentPlatformInterface.isInstantPaymentSupportedByPlatform(
        instantPaymentConfigurationDTO,
        paymentMethodResponse,
        componentId,
      );

  @override
  Future<void> onInstantPaymentPressed(
    InstantPaymentConfigurationDTO instantPaymentConfigurationDTO,
    String encodedPaymentMethod,
    String componentId,
  ) async =>
      _componentPlatformInterface.onInstantPaymentPressed(
        instantPaymentConfigurationDTO,
        encodedPaymentMethod,
        componentId,
      );

  @override
  Future<void> onDispose(String componentId, [int? viewId]) async =>
      _componentPlatformInterface.onDispose(componentId, viewId);

  @override
  Future<void> handleAction(
    ActionComponentConfigurationDTO actionComponentConfiguration,
    String componentId,
    Map<String?, Object?>? action,
  ) async =>
      _componentPlatformInterface.handleAction(
        actionComponentConfiguration,
        componentId,
        action,
      );
}
