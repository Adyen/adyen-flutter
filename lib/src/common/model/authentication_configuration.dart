/// Configures 3D Secure 2 authentication.
class AuthenticationConfiguration {
  /// The URL of your app, which the issuer uses to return the shopper after an app-to-app challenge.
  final String? threeDSRequestorAppURL;

  const AuthenticationConfiguration({this.threeDSRequestorAppURL});

  @override
  String toString() =>
      'AuthenticationConfiguration(threeDSRequestorAppURL: $threeDSRequestorAppURL)';
}
