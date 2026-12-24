import 'software_info.dart';

class MerchantInfo {
  final String? merchantName;

  /// The software that integrates Google Pay, reported to Google.
  final SoftwareInfo? softwareInfo;

  const MerchantInfo({
    this.merchantName,
    this.softwareInfo,
  });

  @override
  String toString() =>
      'MerchantInfo(merchantName: $merchantName, softwareInfo: $softwareInfo)';
}
