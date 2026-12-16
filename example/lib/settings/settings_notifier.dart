import 'package:adyen_checkout_example/settings/settings.dart';
import 'package:flutter/foundation.dart';

class SettingsNotifier extends ValueNotifier<Settings> {
  SettingsNotifier([Settings? initial]) : super(initial ?? Settings.defaults());

  void update(Settings settings) => value = settings;

  void reset() => value = Settings.defaults();
}
