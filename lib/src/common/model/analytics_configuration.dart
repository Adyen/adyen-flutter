/// Controls the analytics data that the native SDKs send.
class AnalyticsConfiguration {
  /// Whether analytics data is sent. Defaults to true.
  final bool isEnabled;

  const AnalyticsConfiguration({this.isEnabled = true});

  @override
  String toString() => 'AnalyticsConfiguration(isEnabled: $isEnabled)';
}
