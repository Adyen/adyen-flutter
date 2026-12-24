/// The software that integrates Google Pay, reported to Google.
class SoftwareInfo {
  /// The identifier of the software.
  final String id;

  /// The version of the software.
  final String version;

  const SoftwareInfo({
    required this.id,
    required this.version,
  });

  @override
  String toString() => 'SoftwareInfo(id: $id, version: $version)';
}
