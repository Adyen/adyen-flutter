import 'dart:convert';

import 'package:adyen_checkout/adyen_checkout.dart';
import 'package:adyen_checkout_example/config.dart';
import 'package:adyen_checkout_example/settings/integration_region.dart';
import 'package:adyen_checkout_example/settings/sdk_version_loader.dart';
import 'package:adyen_checkout_example/settings/settings.dart';
import 'package:adyen_checkout_example/settings/settings_notifier.dart';
import 'package:adyen_checkout_example/settings/shopper_locale.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeBundle extends CachingAssetBundle {
  _FakeBundle(this.content, {this.error});

  final String content;
  final Object? error;

  @override
  Future<ByteData> load(String key) async {
    if (error != null) throw error!;
    return ByteData.sublistView(utf8.encode(content));
  }

  @override
  Future<String> loadString(String key, {bool cache = true}) async {
    if (error != null) throw error!;
    return content;
  }
}

void main() {
  group("Settings", () {
    test("defaults match Config", () {
      final settings = Settings.defaults();

      expect(settings.amountMinorUnits, Config.amount.value);
      expect(settings.currency, Config.amount.currency);
      expect(settings.countryCode, Config.countryCode);
      expect(settings.shopperLocale, Config.shopperLocale);
      expect(settings.region, IntegrationRegion.nl);
    });

    test("copyWith changes only the given field", () {
      final original = Settings.defaults();

      final changed = original.copyWith(shopperLocale: "nl-NL");

      expect(changed.shopperLocale, "nl-NL");
      expect(changed.amountMinorUnits, original.amountMinorUnits);
      expect(changed.region, original.region);
      expect(changed, isNot(original));
    });

    test("amount uses the region currency", () {
      const settings = Settings(
        amountMinorUnits: 500,
        region: IntegrationRegion.pl,
        shopperLocale: "pl-PL",
      );

      final amount = settings.amount;

      expect(amount, isA<Amount>());
      expect(amount.value, 500);
      expect(amount.currency, "PLN");
    });
  });

  group("IntegrationRegion", () {
    test("fromCodes returns matching region", () {
      final region = IntegrationRegion.fromCodes(
        countryCode: "PL",
        currency: "PLN",
      );

      expect(region, IntegrationRegion.pl);
    });

    test("fromCodes falls back for unknown codes", () {
      expect(
        IntegrationRegion.fromCodes(countryCode: "XX", currency: "ZZZ"),
        IntegrationRegion.nl,
      );
      expect(
        IntegrationRegion.fromCodes(
          countryCode: "XX",
          currency: "ZZZ",
          fallback: IntegrationRegion.de,
        ),
        IntegrationRegion.de,
      );
    });

    test("label combines country name, code and currency", () {
      expect(IntegrationRegion.nl.label, "Netherlands (NL) - EUR");
      expect(IntegrationRegion.pl.label, "Poland (PL) - PLN");
    });
  });

  group("ShopperLocale", () {
    test("tags are unique and include the configured default", () {
      final tags = ShopperLocale.values.map((locale) => locale.tag);

      expect(tags.toSet().length, ShopperLocale.values.length);
      expect(tags, contains(Config.shopperLocale));
    });

    test("labelFor returns label for known tag and tag for unknown", () {
      expect(ShopperLocale.labelFor("nl-NL"), "Dutch (nl-NL)");
      expect(ShopperLocale.labelFor("en-GB"), "en-GB");
    });
  });

  group("SettingsNotifier", () {
    test("update notifies listeners and sets value", () {
      final notifier = SettingsNotifier();
      addTearDown(notifier.dispose);
      var notifications = 0;
      notifier.addListener(() => notifications++);
      final next = notifier.value.copyWith(amountMinorUnits: 500);

      notifier.update(next);

      expect(notifications, 1);
      expect(notifier.value, next);
    });

    test("reset restores defaults", () {
      final notifier = SettingsNotifier(
        const Settings(
          amountMinorUnits: 1,
          region: IntegrationRegion.de,
          shopperLocale: "de-DE",
        ),
      );
      addTearDown(notifier.dispose);

      notifier.reset();

      expect(notifier.value, Settings.defaults());
    });
  });

  group("loadAdyenSdkVersion", () {
    test("parses version from pubspec content", () async {
      final version = await loadAdyenSdkVersion(
        bundle: _FakeBundle("name: adyen_checkout\nversion: 1.2.3\n"),
      );

      expect(version, "1.2.3");
    });

    test("returns dash when loading throws", () async {
      final version = await loadAdyenSdkVersion(
        bundle: _FakeBundle("", error: Exception("missing asset")),
      );

      expect(version, "-");
    });

    test("returns dash when version is missing", () async {
      final version = await loadAdyenSdkVersion(
        bundle: _FakeBundle("name: adyen_checkout\n"),
      );

      expect(version, "-");
    });
  });
}
