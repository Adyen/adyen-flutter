import 'package:adyen_checkout/adyen_checkout.dart';
import 'package:adyen_checkout_example/repositories/session_checkout_repository.dart';
import 'package:adyen_checkout_example/screens/component/instant/instant_payment_method_section.dart';
import 'package:adyen_checkout_example/utils/dialog_builder.dart';
import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Combines the Apple Pay or Google Pay component and the iDEAL component with
/// Drop-in on one page.
///
/// All of them use the same [Checkout], so they share one session, one configuration
/// and one set of callbacks.
class ComponentsDropInScreen extends StatefulWidget {
  final SessionCheckoutRepository repository;

  const ComponentsDropInScreen({required this.repository, super.key});

  @override
  State<ComponentsDropInScreen> createState() => _ComponentsDropInScreenState();
}

class _ComponentsDropInScreenState extends State<ComponentsDropInScreen> {
  Checkout? _checkout;
  List<PaymentMethod> _componentMethods = const [];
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
    _checkout?.dispose();
    setState(() {
      _checkout = null;
      _componentMethods = const [];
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
      _checkout = checkout;
      final componentMethods = await _findComponentMethods(checkout);
      if (!mounted) return;
      setState(() {
        _componentMethods = componentMethods;
        _loading = false;
      });
    } catch (error, stackTrace) {
      debugPrint('Failed to set up components and Drop-in session: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  // Rendering an unavailable component fails the shared checkout, which would
  // also make Drop-in unusable.
  Future<List<PaymentMethod>> _findComponentMethods(Checkout checkout) async {
    final types = [
      defaultTargetPlatform == TargetPlatform.iOS
          ? PaymentMethodTypes.applepay
          : PaymentMethodTypes.googlepay,
      PaymentMethodTypes.ideal,
    ];
    final methods = <PaymentMethod>[];
    for (final type in types) {
      final method = checkout.paymentMethods.regular
          .firstWhereOrNull((method) => method.type == type);
      if (method != null && await checkout.isPaymentMethodAvailable(method)) {
        methods.add(method);
      }
    }
    return methods;
  }

  Future<void> _startDropIn() async {
    try {
      await _checkout?.startDropIn();
    } catch (error, stackTrace) {
      debugPrint('Failed to start Drop-in: $error');
      debugPrintStack(stackTrace: stackTrace);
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

  // A failure ends the checkout, also when the shopper only dismisses Drop-in.
  // Set up a new session so that both payment options stay usable.
  Future<void> _onFailure(CheckoutError error) async {
    if (!mounted) return;
    if (error.code != CheckoutError.cancelledCode) {
      await DialogBuilder.showPaymentResultDialog(
        'Payment Failed',
        '${error.code}: ${error.message ?? 'Unknown error'}',
        context,
        popOnDismiss: false,
      );
      if (!mounted) return;
    }
    await _setupCheckout();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Components and Drop-in')),
      body: SafeArea(child: _buildBody()),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    final checkout = _checkout;
    if (_error != null || checkout == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _error ?? 'Checkout not available',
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

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final method in _componentMethods)
            // The SDK's iDEAL button only shows the amount, so it needs a label.
            if (method.type == PaymentMethodTypes.ideal)
              InstantPaymentMethodSection(
                checkout: checkout,
                paymentMethod: method,
              )
            else
              CheckoutPaymentComponent(
                key: ValueKey(method.id),
                checkout: checkout,
                paymentMethod: method,
              ),
          if (_componentMethods.isNotEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Row(
                children: [
                  Expanded(child: Divider()),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: Text('or'),
                  ),
                  Expanded(child: Divider()),
                ],
              ),
            ),
          OutlinedButton(
            onPressed: _startDropIn,
            child: Text(
              _componentMethods.isEmpty
                  ? 'Payment options'
                  : 'More payment options',
            ),
          ),
        ],
      ),
    );
  }
}
