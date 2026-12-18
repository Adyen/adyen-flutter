import 'package:adyen_checkout/adyen_checkout.dart';
import 'package:adyen_checkout_example/config.dart';
import 'package:adyen_checkout_example/repositories/adyen_card_component_repository.dart';
import 'package:adyen_checkout_example/settings/settings_notifier.dart';
import 'package:adyen_checkout_example/utils/dialog_builder.dart';
import 'package:adyen_checkout_example/utils/provider.dart';
import 'package:collection/collection.dart';
import 'package:flutter/material.dart';

class CardCustomPayButtonScreen extends StatefulWidget {
  const CardCustomPayButtonScreen({
    required this.repository,
    this.useSessions = false,
    super.key,
  });

  final AdyenCardComponentRepository repository;
  final bool useSessions;

  @override
  State<CardCustomPayButtonScreen> createState() =>
      _CardCustomPayButtonScreenState();
}

class _CardCustomPayButtonScreenState extends State<CardCustomPayButtonScreen> {
  final CheckoutController _controller = CheckoutController();
  late final Future<_CardData> _cardDataFuture = _loadCardData();
  bool _isLoading = false;

  Future<_CardData> _loadCardData() async {
    final settings = Provider.read<SettingsNotifier>(context).value;
    final configuration = CardComponentConfiguration(
      environment: Config.environment,
      clientKey: Config.clientKey,
      countryCode: settings.countryCode,
      shopperLocale: settings.sdkShopperLocale,
      showSubmitButton: false,
      cardConfiguration: const CardConfiguration(holderNameRequired: true),
    );

    final (checkout, paymentMethods) = await _createCheckout(configuration);

    return _CardData(
      configuration: configuration,
      checkout: checkout,
      paymentMethod: _extractCardPaymentMethod(paymentMethods),
      amount: settings.amount,
    );
  }

  Future<(Checkout, Map<String, dynamic>)> _createCheckout(
    CardComponentConfiguration configuration,
  ) async {
    if (widget.useSessions) {
      final session =
          await widget.repository.createSessionCheckout(configuration);
      return (session, session.paymentMethods);
    }

    final paymentMethods = await widget.repository.fetchPaymentMethods();
    final advanced = AdvancedCheckout(
      onSubmit: widget.repository.onSubmit,
      onAdditionalDetails: widget.repository.onAdditionalDetails,
    );
    return (advanced, paymentMethods);
  }

  Map<String, dynamic> _extractCardPaymentMethod(
    Map<String, dynamic> paymentMethods,
  ) {
    final list = paymentMethods['paymentMethods'] as List<dynamic>? ?? const [];
    final card = list.whereType<Map<String, dynamic>>().firstWhereOrNull(
          (pm) => pm['type'] == 'scheme',
        );
    return card ?? <String, dynamic>{};
  }

  void _onPaymentStarted() {
    if (mounted) {
      setState(() => _isLoading = true);
    }
  }

  Future<void> _onPaymentResult(PaymentResult paymentResult) async {
    if (!mounted) {
      return;
    }
    setState(() => _isLoading = false);
    Navigator.pop(context);
    DialogBuilder.showPaymentResultDialog(paymentResult, context);
  }

  @override
  Widget build(BuildContext context) {
    final flow = widget.useSessions ? 'sessions' : 'advanced';
    return Scaffold(
      appBar: AppBar(title: Text('Card custom pay button ($flow)')),
      body: SafeArea(
        child: FutureBuilder<_CardData>(
          future: _cardDataFuture,
          builder: (context, snapshot) {
            final data = snapshot.data;
            if (data == null) {
              return const Center(child: CircularProgressIndicator());
            }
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
                      onPaymentStarted: _onPaymentStarted,
                      onPaymentResult: _onPaymentResult,
                    ),
                  ),
                ),
                _PayButtonFooter(
                  amount: data.amount,
                  isLoading: _isLoading,
                  onPressed: _controller.submit,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _CardData {
  const _CardData({
    required this.configuration,
    required this.checkout,
    required this.paymentMethod,
    required this.amount,
  });

  final CardComponentConfiguration configuration;
  final Checkout checkout;
  final Map<String, dynamic> paymentMethod;
  final Amount amount;
}

class _PayButtonFooter extends StatelessWidget {
  const _PayButtonFooter({
    required this.amount,
    required this.isLoading,
    required this.onPressed,
  });

  final Amount amount;
  final bool isLoading;
  final VoidCallback onPressed;

  static const _zeroDecimalCurrencies = {'JPY', 'KRW', 'VND'};

  String _formatAmount(Amount amount) {
    final value = _zeroDecimalCurrencies.contains(amount.currency)
        ? amount.value.toString()
        : (amount.value / 100).toStringAsFixed(2);
    return '${amount.currency} $value';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(
          top: BorderSide(color: theme.colorScheme.outlineVariant),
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
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                Text(
                  _formatAmount(amount),
                  style: theme.textTheme.titleMedium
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
                onPressed: isLoading ? null : onPressed,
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
                icon: isLoading
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.credit_card_outlined, size: 20),
                label: Text(isLoading ? 'Processing...' : 'Pay'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
