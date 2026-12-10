import 'package:adyen_checkout/src/logging/adyen_logger.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class SdkVersionNumberProvider {
  static SdkVersionNumberProvider? _instance;

  SdkVersionNumberProvider._init();

  static SdkVersionNumberProvider get instance =>
      _instance ??= SdkVersionNumberProvider._init();

  Future<String>? _inFlightFuture;
  String? _cachedSdkVersion;

  String? get cachedSdkVersion => _cachedSdkVersion;

  @visibleForTesting
  void resetCache() {
    _inFlightFuture = null;
    _cachedSdkVersion = null;
  }

  Future<String> getSdkVersionNumber() {
    final cached = _cachedSdkVersion;
    if (cached != null) {
      return Future<String>.value(cached);
    }
    return _inFlightFuture ??= _loadSdkVersionNumber();
  }

  Future<String> _loadSdkVersionNumber() async {
    try {
      final pubspecContent =
          await rootBundle.loadString("packages/adyen_checkout/pubspec.yaml");
      final RegExp regex = RegExp('version:s*(.*?)s*\\n');
      final match = regex.firstMatch(pubspecContent);
      final versionNumber = (match?.group(1) ?? "").trim();
      _cachedSdkVersion = versionNumber;
      return versionNumber;
    } catch (exception) {
      AdyenLogger.instance.print(
          "Could not find adyen checkout pubspec file for reading the SDK version number");
      return "";
    } finally {
      _inFlightFuture = null;
    }
  }
}
