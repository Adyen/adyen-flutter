import 'package:flutter/foundation.dart';

class ShopperLocale {
  const ShopperLocale(this.tag, this.name);

  final String tag;
  final String name;

  String get label => "$name ($tag)";

  static const List<ShopperLocale> values = [
    ShopperLocale("ar", "Arabic"),
    ShopperLocale("bg-BG", "Bulgarian"),
    ShopperLocale("ca-ES", "Catalan"),
    ShopperLocale("zh-CN", "Chinese (Simplified)"),
    ShopperLocale("zh-TW", "Chinese (Traditional)"),
    ShopperLocale("hr-HR", "Croatian"),
    ShopperLocale("cs-CZ", "Czech"),
    ShopperLocale("da-DK", "Danish"),
    ShopperLocale("nl-NL", "Dutch"),
    ShopperLocale("en-US", "English (US)"),
    ShopperLocale("et-EE", "Estonian"),
    ShopperLocale("fi-FI", "Finnish"),
    ShopperLocale("fr-FR", "French"),
    ShopperLocale("de-DE", "German"),
    ShopperLocale("el-GR", "Greek"),
    ShopperLocale("hu-HU", "Hungarian"),
    ShopperLocale("is-IS", "Icelandic"),
    ShopperLocale("it-IT", "Italian"),
    ShopperLocale("ja-JP", "Japanese"),
    ShopperLocale("ko-KR", "Korean"),
    ShopperLocale("lv-LV", "Latvian"),
    ShopperLocale("lt-LT", "Lithuanian"),
    ShopperLocale("nb-NO", "Norwegian"),
    ShopperLocale("pl-PL", "Polish"),
    ShopperLocale("pt-BR", "Portuguese (Brazil)"),
    ShopperLocale("pt-PT", "Portuguese (Portugal)"),
    ShopperLocale("ro-RO", "Romanian"),
    ShopperLocale("ru-RU", "Russian"),
    ShopperLocale("sk-SK", "Slovak"),
    ShopperLocale("sl-SI", "Slovenian"),
    ShopperLocale("es-ES", "Spanish"),
    ShopperLocale("sv-SE", "Swedish"),
  ];

  static String labelFor(String tag) {
    for (final locale in values) {
      if (locale.tag == tag) {
        return locale.label;
      }
    }
    return tag;
  }

  static const Map<String, String> _iosTags = {
    "fi-FI": "fi",
    "ko-KR": "ko",
  };

  // The iOS SDK resolves an enforced locale by its exact `.lproj` name and
  // ships Finnish and Korean as `fi.lproj` and `ko.lproj`. Passing `fi-FI` or
  // `ko-KR` would silently fall back to English, so iOS gets the language-only
  // tag. Android and API requests keep the full tag.
  static String sdkTagFor(String tag) =>
      defaultTargetPlatform == TargetPlatform.iOS ? _iosTags[tag] ?? tag : tag;
}
