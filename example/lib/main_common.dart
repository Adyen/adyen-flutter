import 'package:adyen_checkout_example/network/service.dart';
import 'package:adyen_checkout_example/repositories/api_only_checkout_repository.dart';
import 'package:adyen_checkout_example/repositories/session_checkout_repository.dart';
import 'package:adyen_checkout_example/screens/api_only/card_state_notifier.dart';
import 'package:adyen_checkout_example/screens/api_only/custom_card_screen.dart';
import 'package:adyen_checkout_example/screens/component/component_navigation_screen.dart';
import 'package:adyen_checkout_example/screens/component/instant/instant_component_navigation_screen.dart';
import 'package:adyen_checkout_example/screens/component/multi_component/multi_component_navigation_screen.dart';
import 'package:adyen_checkout_example/screens/component/multi_component/multi_component_session_screen.dart';
import 'package:adyen_checkout_example/screens/components_drop_in/components_drop_in_screen.dart';
import 'package:adyen_checkout_example/screens/drop_in/drop_in_screen.dart';
import 'package:adyen_checkout_example/settings/settings_notifier.dart';
import 'package:adyen_checkout_example/settings/settings_screen.dart';
import 'package:adyen_checkout_example/utils/provider.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

void mainCommon(Service service) {
  final settingsNotifier = SettingsNotifier();
  runApp(
    CheckoutExample(service: service, settingsNotifier: settingsNotifier),
  );

  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    _logHcppStatus();
  }
}

Future<void> _logHcppStatus() async {
  // The engine can only report the status once its rendering context is set up.
  await WidgetsBinding.instance.waitUntilFirstFrameRasterized;
  // HybridAndroidViewController.checkIfSupported() is not available in Flutter
  // 3.27, so query the engine directly. Older engines return null.
  final isEnabled = await const OptionalMethodChannel(
    'flutter/platform_views_2',
  ).invokeMethod<bool>('isSurfaceControlEnabled', <String, Object?>{});
  debugPrint('HCPP: ${isEnabled == true ? 'on' : 'off'}');
}

class CheckoutExample extends StatelessWidget {
  final Service service;
  final SettingsNotifier settingsNotifier;

  const CheckoutExample({
    required this.service,
    required this.settingsNotifier,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final sessionRepository = SessionCheckoutRepository(
      service: service,
      settingsNotifier: settingsNotifier,
    );
    final apiOnlyRepository = ApiOnlyCheckoutRepository(
      service: service,
      settingsNotifier: settingsNotifier,
    );

    return Provider<SettingsNotifier>(
      notifier: settingsNotifier,
      child: MaterialApp(
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [
          Locale('en'),
          Locale('ar'),
        ],
        themeMode: ThemeMode.system,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF00112C),
            brightness: Brightness.light,
          ),
        ),
        darkTheme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFFEFEFEF),
            brightness: Brightness.dark,
          ),
        ),
        routes: {
          '/': (context) => const MyApp(),
          '/dropInScreen': (context) =>
              DropInScreen(repository: sessionRepository),
          '/cardComponentScreen': (context) => ComponentNavigationScreen(
                sessionRepository: sessionRepository,
                title: 'Card',
                txVariant: 'scheme',
                showCardBottomSheet: true,
              ),
          '/blikComponentNavigation': (context) => ComponentNavigationScreen(
                sessionRepository: sessionRepository,
                title: 'BLIK',
                txVariant: 'blik',
              ),
          '/googlePayNavigation': (context) => ComponentNavigationScreen(
                sessionRepository: sessionRepository,
                title: 'Google Pay',
                txVariant: 'googlepay',
              ),
          '/applePayNavigation': (context) => ComponentNavigationScreen(
                sessionRepository: sessionRepository,
                title: 'Apple Pay',
                txVariant: 'applepay',
              ),
          '/instantComponentNavigation': (context) =>
              InstantComponentNavigationScreen(
                sessionRepository: sessionRepository,
              ),
          '/multiComponentNavigationScreen': (context) =>
              const MultiComponentNavigationScreen(),
          '/multiComponentSessionScreen': (context) =>
              MultiComponentSessionScreen(repository: sessionRepository),
          '/componentsDropInScreen': (context) =>
              ComponentsDropInScreen(repository: sessionRepository),
          '/customCard': (context) => Provider(
                notifier: CardStateNotifier(
                  repository: apiOnlyRepository,
                  settingsNotifier: settingsNotifier,
                ),
                child: const CustomCardScreen(),
              ),
          '/settings': (context) => const SettingsScreen(),
        },
        initialRoute: '/',
      ),
    );
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = Provider.of<SettingsNotifier>(context).value;
    final isBlikSupported =
        settings.countryCode == 'PL' && settings.currency == 'PLN';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Checkout example app'),
        centerTitle: true,
        actions: [
          IconButton(
            key: const Key('Settings'),
            icon: const Icon(Icons.settings),
            tooltip: 'Settings',
            onPressed: () => Navigator.pushNamed(context, '/settings'),
          ),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TextButton(
                key: const Key('Drop-in'),
                onPressed: () => Navigator.pushNamed(context, '/dropInScreen'),
                child: const Text('Drop-in'),
              ),
              TextButton(
                key: const Key('Card component'),
                onPressed: () =>
                    Navigator.pushNamed(context, '/cardComponentScreen'),
                child: const Text('Card component'),
              ),
              if (isBlikSupported)
                TextButton(
                  key: const Key('BLIK component'),
                  onPressed: () =>
                      Navigator.pushNamed(context, '/blikComponentNavigation'),
                  child: const Text('BLIK component'),
                ),
              TextButton(
                key: const Key('Instant component'),
                onPressed: () => Navigator.pushNamed(
                  context,
                  '/instantComponentNavigation',
                ),
                child: const Text('Instant component'),
              ),
              _buildGoogleOrApplePayComponent(context),
              TextButton(
                key: const Key('Multi component'),
                onPressed: () => Navigator.pushNamed(
                    context, '/multiComponentNavigationScreen'),
                child: const Text('Multi component'),
              ),
              TextButton(
                key: const Key('Components and Drop-in'),
                onPressed: () =>
                    Navigator.pushNamed(context, '/componentsDropInScreen'),
                child: const Text('Components and Drop-in'),
              ),
              TextButton(
                key: const Key('Custom card (CSE)'),
                onPressed: () => Navigator.pushNamed(context, '/customCard'),
                child: const Text('Custom card (CSE)'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGoogleOrApplePayComponent(BuildContext context) {
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return TextButton(
          key: const Key('Google Pay component'),
          onPressed: () => Navigator.pushNamed(context, '/googlePayNavigation'),
          child: const Text('Google pay component'),
        );
      case TargetPlatform.iOS:
        return TextButton(
          key: const Key('Apple Pay component'),
          onPressed: () => Navigator.pushNamed(context, '/applePayNavigation'),
          child: const Text('Apple pay component'),
        );
      default:
        return const SizedBox.shrink();
    }
  }
}
