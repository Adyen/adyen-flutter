/// Restricts Google Pay cards by the country of their issuer.
///
/// Use [IssuerCountryCodes.allowed] to accept only cards from [codes], or [IssuerCountryCodes.blocked] to reject them.
sealed class IssuerCountryCodes {
  /// The ISO 3166-1 alpha-2 country codes. Codes are trimmed and uppercased.
  final List<String> codes;

  const IssuerCountryCodes(this.codes);

  /// Accepts only cards issued in [codes].
  const factory IssuerCountryCodes.allowed(List<String> codes) =
      AllowedIssuerCountryCodes;

  /// Rejects cards issued in [codes].
  const factory IssuerCountryCodes.blocked(List<String> codes) =
      BlockedIssuerCountryCodes;
}

/// The [IssuerCountryCodes.allowed] restriction.
final class AllowedIssuerCountryCodes extends IssuerCountryCodes {
  const AllowedIssuerCountryCodes(super.codes);

  @override
  String toString() => 'IssuerCountryCodes.allowed($codes)';
}

/// The [IssuerCountryCodes.blocked] restriction.
final class BlockedIssuerCountryCodes extends IssuerCountryCodes {
  const BlockedIssuerCountryCodes(super.codes);

  @override
  String toString() => 'IssuerCountryCodes.blocked($codes)';
}
