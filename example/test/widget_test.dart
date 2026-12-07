// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:adyen_checkout_example/main_common.dart';
import 'package:adyen_checkout_example/settings/integration_region.dart';
import 'package:adyen_checkout_example/settings/settings_notifier.dart';
import 'package:adyen_checkout_example/utils/provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Home screen shows Drop-in and Settings entries',
      (WidgetTester tester) async {
    final notifier = SettingsNotifier();
    await tester.pumpWidget(
      Provider<SettingsNotifier>(
        notifier: notifier,
        child: const MaterialApp(home: MyApp()),
      ),
    );

    expect(find.byKey(const Key('Drop-in')), findsOneWidget);
    expect(find.byKey(const Key('Settings')), findsOneWidget);
  });

  testWidgets('BLIK component is shown only after switching to PL region',
      (WidgetTester tester) async {
    final notifier = SettingsNotifier();
    await tester.pumpWidget(
      Provider<SettingsNotifier>(
        notifier: notifier,
        child: const MaterialApp(home: MyApp()),
      ),
    );

    expect(find.text('BLIK component'), findsNothing);

    notifier.update(notifier.value.copyWith(region: IntegrationRegion.pl));
    await tester.pump();

    expect(find.text('BLIK component'), findsOneWidget);
  });
}
