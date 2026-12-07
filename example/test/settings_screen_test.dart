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
const localeKey = Key("settingsShopperLocaleTile");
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

Future<void> selectFromDialog(
  WidgetTester tester,
  Key tileKey,
  String label,
) async {
  await tester.tap(find.byKey(tileKey));
  await tester.pumpAndSettle();
  final dialogScrollable = find.descendant(
    of: find.descendant(
      of: find.byType(Dialog),
      matching: find.byType(ListView),
    ),
    matching: find.byType(Scrollable),
  );
  final option = find.widgetWithText(ListTile, label);
  await tester.scrollUntilVisible(option, 100, scrollable: dialogScrollable);
  await tester.ensureVisible(option);
  await tester.pumpAndSettle();
  await tester.tap(option);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets("shows default settings and info values", (tester) async {
    final notifier = SettingsNotifier();
    addTearDown(notifier.dispose);

    await pumpSettingsScreen(tester, notifier);

    expect(textOf(tester, amountKey), "11295");
    expect(find.text("English (US) (en-US)"), findsOneWidget);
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

  testWidgets("info section is pinned to the bottom", (tester) async {
    final notifier = SettingsNotifier();
    addTearDown(notifier.dispose);
    await pumpSettingsScreen(tester, notifier);

    final screenBottom = tester.getBottomLeft(find.byType(Scaffold).last).dy;
    final infoBottom = tester
        .getBottomLeft(find.byKey(const Key("settingsInfoSdkVersion")))
        .dy;
    final localeBottom = tester.getBottomLeft(find.byKey(localeKey)).dy;
    final infoTop = tester.getTopLeft(find.text("Info")).dy;

    expect(screenBottom - infoBottom, lessThanOrEqualTo(16));
    expect(infoTop - localeBottom, greaterThan(32));
  });

  testWidgets("save applies draft to notifier and pops", (tester) async {
    final notifier = SettingsNotifier();
    addTearDown(notifier.dispose);
    await pumpSettingsScreen(tester, notifier);

    await tester.enterText(fieldOf(amountKey), "500");
    await selectFromDialog(tester, localeKey, "Dutch (nl-NL)");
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
    await selectFromDialog(tester, localeKey, "Dutch (nl-NL)");
    Navigator.of(tester.element(find.byType(SettingsScreen))).pop();
    await tester.pumpAndSettle();

    expect(notifier.value, initial);
    expect(find.byType(SettingsScreen), findsNothing);
  });

  testWidgets("country and shopper locale are selected independently",
      (tester) async {
    final notifier = SettingsNotifier();
    addTearDown(notifier.dispose);
    await pumpSettingsScreen(tester, notifier);

    await selectFromDialog(tester, countryKey, "Poland (PL) - PLN");
    expect(find.text("English (US) (en-US)"), findsOneWidget);

    await selectFromDialog(tester, localeKey, "Japanese (ja-JP)");
    expect(find.text("Poland (PL) - PLN"), findsOneWidget);

    await tester.tap(find.byKey(saveKey));
    await tester.pumpAndSettle();

    expect(notifier.value.region, IntegrationRegion.pl);
    expect(notifier.value.shopperLocale, "ja-JP");
  });

  testWidgets("shows unknown shopper locale tag as is", (tester) async {
    final notifier = SettingsNotifier(
      const Settings(
        amountMinorUnits: 1,
        region: IntegrationRegion.gb,
        shopperLocale: "en-GB",
      ),
    );
    addTearDown(notifier.dispose);
    await pumpSettingsScreen(tester, notifier);

    expect(
      find.descendant(of: find.byKey(localeKey), matching: find.text("en-GB")),
      findsOneWidget,
    );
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
    expect(find.text("German (de-DE)"), findsOneWidget);

    await tester.tap(find.byKey(defaultKey));
    await tester.pumpAndSettle();

    expect(textOf(tester, amountKey), "11295");
    expect(find.text("English (US) (en-US)"), findsOneWidget);
    expect(find.text("Netherlands (NL) - EUR"), findsOneWidget);

    await tester.tap(find.byKey(saveKey));
    await tester.pumpAndSettle();

    expect(notifier.value, Settings.defaults());
  });

  testWidgets("selects country from material dialog", (tester) async {
    final notifier = SettingsNotifier();
    addTearDown(notifier.dispose);
    await pumpSettingsScreen(tester, notifier);

    await selectFromDialog(tester, countryKey, "Poland (PL) - PLN");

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

    await tester.tap(find.byKey(localeKey));
    await tester.pumpAndSettle();

    expect(find.byType(CupertinoPicker), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(CupertinoPicker),
        matching: find.text("English (US) (en-US)"),
      ),
      findsOneWidget,
    );

    await tester.tap(find.text("Done"));
    await tester.pumpAndSettle();
  });
}
