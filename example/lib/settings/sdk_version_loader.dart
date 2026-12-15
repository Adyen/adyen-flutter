import 'package:flutter/services.dart';

Future<String> loadAdyenSdkVersion() async {
  try {
    final pubspec =
        await rootBundle.loadString("packages/adyen_checkout/pubspec.yaml");
    final match =
        RegExp(r"^version:\s*(\S+)", multiLine: true).firstMatch(pubspec);
    return match?.group(1) ?? "-";
  } catch (_) {
    return "-";
  }
}
