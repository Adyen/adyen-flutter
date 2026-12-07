import 'package:adyen_checkout_example/settings/integration_region.dart';
import 'package:adyen_checkout_example/settings/settings.dart';
import 'package:adyen_checkout_example/settings/settings_notifier.dart';
import 'package:adyen_checkout_example/settings/settings_screen.dart';
import 'package:adyen_checkout_example/utils/provider.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const amountKey = Key("settingsAmountField");
const localeKey = Key("settingsShopperLocaleField");
const saveKey = Key("settingsSaveButton");
const defaultKey = Key("settingsDefaultButton");
const countryKey = Key("settingsCountryTile");

Future<void> pumpSettingsScreen(
  WidgetTester tester,
  SettingsNotifier notifier,
) async {
  await tester.pumpWidget(
    Provider<SettingsNotifier>(
      notifier: notifier,
      child: MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
            child: const Text("open"),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text("open"));
  await tester.pumpAndSettle();
}

Finder fieldOf(Key key) => find.descendant(
      of: find.byKey(key),
      matching: find.byType(EditableText),
    );

String textOf(WidgetTester tester, Key key) =>
    tester.widget<EditableText>(fieldOf(key)).controller.text;

Finder infoValue(Key key, String value) => find.descendant(
      of: find.byKey(key),
      matching: find.text(value),
    );

void main() {
  testWidgets("shows default settings and info values", (tester) async {
    final notifier = SettingsNotifier();
    addTearDown(notifier.dispose);

    await pumpSettingsScreen(tester, notifier);

    expect(textOf(tester, amountKey), "11295");
    expect(textOf(tester, localeKey), "en-US");
    expect(find.text("Netherlands (NL) - EUR"), findsOneWidget);
    expect(
        infoValue(const Key("settingsInfoApiVersion"), "v72"), findsOneWidget);
    expect(
      infoValue(const Key("settingsInfoBaseUrl"), "checkout-test.adyen.com"),
      findsOneWidget,
    );
    expect(infoValue(const Key("settingsInfoEnvironment"), "test"),
        findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key("settingsInfoSdkVersion")),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Text &&
              RegExp(r"^v\d+\.\d+\.\d+").hasMatch(widget.data ?? ""),
        ),
      ),
      findsOneWidget,
    );
  });

  testWidgets("save applies draft to notifier and pops", (tester) async {
    final notifier = SettingsNotifier();
    addTearDown(notifier.dispose);
    await pumpSettingsScreen(tester, notifier);

    await tester.enterText(fieldOf(amountKey), "500");
    await tester.enterText(fieldOf(localeKey), "nl-NL");
    await tester.tap(find.byKey(saveKey));
    await tester.pumpAndSettle();

    expect(
      notifier.value,
      const Settings(
        amountMinorUnits: 500,
        region: IntegrationRegion.nl,
        shopperLocale: "nl-NL",
      ),
    );
    expect(find.byType(SettingsScreen), findsNothing);
  });

  testWidgets("leaving without save keeps notifier unchanged", (tester) async {
    final notifier = SettingsNotifier();
    addTearDown(notifier.dispose);
    final initial = notifier.value;
    await pumpSettingsScreen(tester, notifier);

    await tester.enterText(fieldOf(amountKey), "500");
    await tester.enterText(fieldOf(localeKey), "nl-NL");
    Navigator.of(tester.element(find.byType(SettingsScreen))).pop();
    await tester.pumpAndSettle();

    expect(notifier.value, initial);
    expect(find.byType(SettingsScreen), findsNothing);
  });

  testWidgets("invalid locale shows error and does not update", (tester) async {
    final notifier = SettingsNotifier();
    addTearDown(notifier.dispose);
    final initial = notifier.value;
    await pumpSettingsScreen(tester, notifier);

    await tester.enterText(fieldOf(localeKey), "x");
    await tester.tap(find.byKey(saveKey));
    await tester.pumpAndSettle();

    expect(find.text("Enter a locale like en-US"), findsOneWidget);
    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(notifier.value, initial);
  });

  testWidgets("empty amount shows error and does not update", (tester) async {
    final notifier = SettingsNotifier();
    addTearDown(notifier.dispose);
    final initial = notifier.value;
    await pumpSettingsScreen(tester, notifier);

    await tester.enterText(fieldOf(amountKey), "");
    await tester.tap(find.byKey(saveKey));
    await tester.pumpAndSettle();

    expect(find.text("Enter an amount in minor units"), findsOneWidget);
    expect(notifier.value, initial);
  });

  testWidgets("default button resets draft to defaults", (tester) async {
    final notifier = SettingsNotifier(
      const Settings(
        amountMinorUnits: 1,
        region: IntegrationRegion.de,
        shopperLocale: "de-DE",
      ),
    );
    addTearDown(notifier.dispose);
    await pumpSettingsScreen(tester, notifier);

    expect(textOf(tester, amountKey), "1");
    expect(find.text("Germany (DE) - EUR"), findsOneWidget);

    await tester.tap(find.byKey(defaultKey));
    await tester.pumpAndSettle();

    expect(textOf(tester, amountKey), "11295");
    expect(textOf(tester, localeKey), "en-US");
    expect(find.text("Netherlands (NL) - EUR"), findsOneWidget);

    await tester.tap(find.byKey(saveKey));
    await tester.pumpAndSettle();

    expect(notifier.value, Settings.defaults());
  });

  testWidgets("selects country from material dialog", (tester) async {
    final notifier = SettingsNotifier();
    addTearDown(notifier.dispose);
    await pumpSettingsScreen(tester, notifier);

    await tester.tap(find.byKey(countryKey));
    await tester.pumpAndSettle();

    final dialogList = find.descendant(
      of: find.byType(Dialog),
      matching: find.byType(ListView),
    );
    final dialogScrollable = find.descendant(
      of: dialogList,
      matching: find.byType(Scrollable),
    );
    final poland = find.widgetWithText(ListTile, "Poland (PL) - PLN");
    await tester.scrollUntilVisible(poland, 100, scrollable: dialogScrollable);
    await tester.ensureVisible(poland);
    await tester.pumpAndSettle();
    await tester.tap(poland);
    await tester.pumpAndSettle();

    expect(find.text("Poland (PL) - PLN"), findsOneWidget);

    await tester.tap(find.byKey(saveKey));
    await tester.pumpAndSettle();

    expect(notifier.value.region, IntegrationRegion.pl);
  });

  testWidgets("shows cupertino picker on iOS", (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final notifier = SettingsNotifier();
    addTearDown(notifier.dispose);
    await pumpSettingsScreen(tester, notifier);

    await tester.tap(find.byKey(countryKey));
    await tester.pumpAndSettle();

    expect(find.byType(CupertinoPicker), findsOneWidget);
    expect(find.byType(SimpleDialog), findsNothing);

    await tester.tap(find.text("Done"));
    await tester.pumpAndSettle();

    expect(find.byType(CupertinoPicker), findsNothing);
  });
}
