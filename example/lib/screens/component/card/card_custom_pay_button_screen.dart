import 'package:adyen_checkout/adyen_checkout.dart';
import 'package:adyen_checkout_example/config.dart';
import 'package:adyen_checkout_example/repositories/adyen_card_component_repository.dart';
import 'package:adyen_checkout_example/settings/settings.dart';
import 'package:adyen_checkout_example/settings/settings_notifier.dart';
import 'package:adyen_checkout_example/utils/dialog_builder.dart';
import 'package:adyen_checkout_example/utils/provider.dart';
import 'package:collection/collection.dart';
import 'package:flutter/material.dart';

class CardCustomPayButtonScreen extends StatefulWidget {
  const CardCustomPayButtonScreen({
    required this.repository,
    super.key,
  });

  final AdyenCardComponentRepository repository;

  @override
  State<CardCustomPayButtonScreen> createState() =>
      _CardCustomPayButtonScreenState();
}

class _CardCustomPayButtonScreenState extends State<CardCustomPayButtonScreen> {
  final CheckoutController _controller = CheckoutController();
  Future<_CustomPayButtonCardData>? _cardDataFuture;
  bool _isSubmitting = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_cardDataFuture == null) {
      final settings = Provider.read<SettingsNotifier>(context).value;
      _cardDataFuture = _loadCardData(settings);
    }
  }

  Future<_CustomPayButtonCardData> _loadCardData(Settings settings) async {
    final cardComponentConfiguration = CardComponentConfiguration(
      environment: Config.environment,
      clientKey: Config.clientKey,
      countryCode: settings.countryCode,
      shopperLocale: settings.sdkShopperLocale,
      showSubmitButton: false,
      cardConfiguration: const CardConfiguration(
        holderNameRequired: true,
      ),
    );
    final paymentMethods = await widget.repository.fetchPaymentMethods();
    final paymentMethod = _extractPaymentMethod(paymentMethods);
    final advancedCheckout = AdvancedCheckout(
      onSubmit: (data, [extra]) async {
        if (mounted) {
          setState(() => _isSubmitting = true);
        }
        return widget.repository.onSubmit(data, extra);
      },
      onAdditionalDetails: widget.repository.onAdditionalDetails,
    );
    return _CustomPayButtonCardData(
      configuration: cardComponentConfiguration,
      checkout: advancedCheckout,
      paymentMethod: paymentMethod,
      amount: settings.amount,
    );
  }

  String _formatAmount(Amount amount) {
    const zeroDecimalCurrencies = {'JPY', 'KRW', 'VND'};
    final formattedValue = zeroDecimalCurrencies.contains(amount.currency)
        ? amount.value.toString()
        : (amount.value / 100).toStringAsFixed(2);
    return '${amount.currency} $formattedValue';
  }

  Map<String, dynamic> _extractPaymentMethod(
    Map<String, dynamic> paymentMethods,
  ) {
    if (paymentMethods.isEmpty) {
      return <String, dynamic>{};
    }
    final paymentMethodList =
        paymentMethods['paymentMethods'] as List<dynamic>? ?? <dynamic>[];
    final paymentMethod = paymentMethodList.firstWhereOrNull(
      (paymentMethod) =>
          paymentMethod is Map<String, dynamic> &&
          paymentMethod['type'] == 'scheme',
    );
    return paymentMethod as Map<String, dynamic>? ?? <String, dynamic>{};
  }

  Future<void> _onPayPressed() async {
    if (_isSubmitting) {
      return;
    }
    await _controller.submit();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Card custom pay button (advanced)')),
      body: SafeArea(
        child: FutureBuilder<_CustomPayButtonCardData>(
          future: _cardDataFuture,
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final data = snapshot.data!;
            return Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    physics: const ClampingScrollPhysics(),
                    child: AdyenCardComponent(
                      configuration: data.configuration,
                      paymentMethod: data.paymentMethod,
                      checkout: data.checkout,
                      controller: _controller,
                      onPaymentResult: (paymentResult) async {
                        if (!context.mounted) {
                          return;
                        }
                        setState(() => _isSubmitting = false);
                        Navigator.pop(context);
                        DialogBuilder.showPaymentResultDialog(
                          paymentResult,
                          context,
                        );
                      },
                    ),
                  ),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    border: Border(
                      top: BorderSide(
                        color: Theme.of(context).colorScheme.outlineVariant,
                      ),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Total',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                  ),
                            ),
                            Text(
                              _formatAmount(data.amount),
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: FilledButton.icon(
                            key: const ValueKey('custom_pay_button'),
                            onPressed: _isSubmitting ? null : _onPayPressed,
                            style: FilledButton.styleFrom(
                              backgroundColor: Colors.black,
                              foregroundColor: Colors.white,
                              disabledBackgroundColor: Colors.black87,
                              disabledForegroundColor: Colors.white70,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              textStyle: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.3,
                              ),
                            ),
                            icon: _isSubmitting
                                ? const SizedBox(
                                    height: 18,
                                    width: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.credit_card_outlined,
                                    size: 20),
                            label: Text(
                                _isSubmitting ? 'Processing...' : 'Secure pay'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _CustomPayButtonCardData {
  const _CustomPayButtonCardData({
    required this.configuration,
    required this.checkout,
    required this.paymentMethod,
    required this.amount,
  });

  final CardComponentConfiguration configuration;
  final AdvancedCheckout checkout;
  final Map<String, dynamic> paymentMethod;
  final Amount amount;
}
