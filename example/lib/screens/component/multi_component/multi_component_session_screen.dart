import 'package:adyen_checkout/adyen_checkout.dart';
import 'package:adyen_checkout_example/repositories/session_checkout_repository.dart';
import 'package:adyen_checkout_example/screens/component/multi_component/multi_component_view.dart';
import 'package:adyen_checkout_example/settings/settings_notifier.dart';
import 'package:adyen_checkout_example/utils/dialog_builder.dart';
import 'package:adyen_checkout_example/utils/provider.dart';
import 'package:collection/collection.dart';
import 'package:flutter/material.dart';

class MultiComponentSessionScreen extends StatefulWidget {
  final SessionCheckoutRepository repository;

  const MultiComponentSessionScreen({required this.repository, super.key});

  @override
  State<MultiComponentSessionScreen> createState() =>
      _MultiComponentSessionScreenState();
}

class _MultiComponentSessionScreenState
    extends State<MultiComponentSessionScreen> {
  Checkout? _checkout;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _setupCheckout();
  }

  @override
  void dispose() {
    _checkout?.dispose();
    super.dispose();
  }

  Future<void> _setupCheckout() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final checkout = await widget.repository.setupCheckout(
        callbacks: CheckoutCallbacks(
          onComplete: _onComplete,
          onFailure: _onFailure,
          onBeforeSubmit: (data) async =>
              BeforeSubmitResult.proceed(data: data),
        ),
      );
      if (!mounted) {
        checkout.dispose();
        return;
      }
      setState(() {
        _checkout = checkout;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  void _onComplete(CheckoutResult result) {
    if (!mounted) return;
    DialogBuilder.showPaymentResultDialog(
      'Payment Result',
      'Result code: ${result.resultCode.value}',
      context,
    );
  }

  void _onFailure(CheckoutError error) {
    if (!mounted) return;
    DialogBuilder.showPaymentResultDialog(
      'Payment Failed',
      '${error.code}: ${error.message ?? 'Unknown error'}',
      context,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Multi component session')),
      body: SafeArea(
        child: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error case final error?) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                error,
                textAlign: TextAlign.center,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _setupCheckout,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    final checkout = _checkout;
    if (checkout == null) {
      return const Center(child: Text('Checkout not available'));
    }

    final settings = Provider.of<SettingsNotifier>(context).value;
    final isBlikSupported =
        settings.countryCode == 'PL' && settings.currency == 'PLN';

    final regularMethods = checkout.paymentMethods.regular;
    final cardMethod = regularMethods.firstWhereOrNull(
      (m) => m.type == PaymentMethodTypes.scheme,
    );
    final storedCards = checkout.paymentMethods.stored
        .where((m) => m.type == PaymentMethodTypes.scheme)
        .toList();
    final blikMethod = regularMethods.firstWhereOrNull(
      (m) => m.type == PaymentMethodTypes.blik,
    );
    final googlePayMethod = regularMethods.firstWhereOrNull(
      (method) => method.type == PaymentMethodTypes.googlepay,
    );
    final applePayMethod = regularMethods.firstWhereOrNull(
      (m) => m.type == PaymentMethodTypes.applepay,
    );

    return MultiComponentView(
      checkout: checkout,
      cardMethod: cardMethod,
      storedCards: storedCards,
      blikMethod: blikMethod,
      googlePayMethod: googlePayMethod,
      applePayMethod: applePayMethod,
      isBlikSupported: isBlikSupported,
    );
  }
}
