import 'package:flutter/foundation.dart';

class ShopperLocale {
  const ShopperLocale(this.tag, this.name, {this.iosTag});

  final String tag;
  final String name;
  final String? iosTag;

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
    ShopperLocale("fi-FI", "Finnish", iosTag: "fi"),
    ShopperLocale("fr-FR", "French"),
    ShopperLocale("de-DE", "German"),
    ShopperLocale("el-GR", "Greek"),
    ShopperLocale("hu-HU", "Hungarian"),
    ShopperLocale("is-IS", "Icelandic"),
    ShopperLocale("it-IT", "Italian"),
    ShopperLocale("ja-JP", "Japanese"),
    ShopperLocale("ko-KR", "Korean", iosTag: "ko"),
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

  static String sdkTagFor(String tag) {
    if (defaultTargetPlatform != TargetPlatform.iOS) {
      return tag;
    }
    for (final locale in values) {
      if (locale.tag == tag) {
        return locale.iosTag ?? tag;
      }
    }
    return tag;
  }
}
