import 'package:pigeon/pigeon.dart';

// dart run pigeon --input pigeons/platform_api.dart
@ConfigurePigeon(PigeonOptions(
  dartOut: 'lib/src/generated/platform_api.g.dart',
  dartOptions: DartOptions(),
  kotlinOut:
      'android/src/main/kotlin/com/adyen/checkout/flutter/generated/PlatformApi.kt',
  kotlinOptions: KotlinOptions(
    package: 'com.adyen.checkout.flutter.generated',
    errorClassName: 'AdyenPigeonError',
  ),
  swiftOut:
      'ios/adyen_checkout/Sources/adyen_checkout/generated/PlatformApi.swift',
  swiftOptions: SwiftOptions(errorClassName: 'AdyenPigeonError'),
  dartPackageName: 'adyen_checkout',
))
enum EnvironmentDTO {
  test,
  liveEurope,
  liveUnitedStates,
  liveAustralia,
  liveApse,
  liveIndia,
  liveNea,
}

enum BillingAddressModeTypeDTO {
  none,
  postalCode,
  full,
}

enum CheckoutLogLevelDTO {
  verbose,
  off,
}

enum CheckoutEncryptorFieldDTO {
  cardNumber,
  expiryMonth,
  expiryYear,
  securityCode,
  kcpPassword,
  bankAccountNumber,
  bankRoutingNumber,
}

enum CheckoutFieldVisibilityDTO {
  show,
  hide,
  auto,
}

enum GooglePayEnvironmentDTO {
  test,
  production,
}

enum TotalPriceStatusDTO {
  notCurrentlyKnown,
  estimated,
  finalPrice,
}

enum GooglePayButtonThemeDTO {
  light,
  dark,
}

enum GooglePayButtonTypeDTO {
  book,
  buy,
  checkout,
  donate,
  order,
  pay,
  plain,
  subscribe,
  pix,
  ewallet,
}

enum IssuerCountryCodesTypeDTO {
  allowed,
  blocked,
}

enum ApplePayShippingTypeDTO {
  shipping,
  delivery,
  storePickup,
  servicePickup,
}

enum ApplePayMerchantCapabilityDTO {
  debit,
  credit,
}

enum ApplePaySummaryItemTypeDTO {
  pending,
  definite,
}

enum ApplePayPaymentErrorTypeDTO {
  billingAddress,
  shippingAddress,
  contact,
  couponCode,
  shippingAddressUnserviceable,
  couponCodeExpired,
  unknown,
}

enum ApplePayPaymentMethodTypeDTO {
  unknown,
  debit,
  credit,
  prepaid,
  store,
  eMoney,
}

enum ApplePayButtonStyleDTO {
  black,
  white,
  whiteOutline,
  automatic,
}

enum ApplePayButtonTypeDTO {
  plain,
  buy,
  setUp,
  inStore,
  donate,
  checkout,
  book,
  subscribe,
  reload,
  addMoney,
  topUp,
  order,
  rent,
  support,
  contribute,
  tip,
}

enum CheckoutEventTypeDTO {
  componentReady,
  resize,
  binLookup,
  binValue,
  complete,
  failure,
}

class SessionResponseDTO {
  final String id;
  final String sessionData;

  SessionResponseDTO({
    required this.id,
    required this.sessionData,
  });
}

class AmountDTO {
  final String currency;
  final int value;

  AmountDTO({
    required this.currency,
    required this.value,
  });
}

class AnalyticsConfigurationDTO {
  final bool isEnabled;

  AnalyticsConfigurationDTO({
    required this.isEnabled,
  });
}

class CheckoutColorsDTO {
  final int? background;
  final int? container;
  final int? containerOutline;
  final int? primary;
  final int? textOnPrimary;
  final int? highlight;
  final int? destructive;
  final int? textOnDestructive;
  final int? disabled;
  final int? textOnDisabled;
  final int? separator;
  final int? text;
  final int? textSecondary;

  CheckoutColorsDTO({
    this.background,
    this.container,
    this.containerOutline,
    this.primary,
    this.textOnPrimary,
    this.highlight,
    this.destructive,
    this.textOnDestructive,
    this.disabled,
    this.textOnDisabled,
    this.separator,
    this.text,
    this.textSecondary,
  });
}

class CheckoutThemeDTO {
  final CheckoutColorsDTO colors;
  final CheckoutColorsDTO? darkColors;

  CheckoutThemeDTO({
    required this.colors,
    this.darkColors,
  });
}

class DropInConfigurationDTO {
  final bool hideStoredPaymentMethods;
  final bool startWithLastStoredPaymentMethod;

  DropInConfigurationDTO({
    required this.hideStoredPaymentMethods,
    required this.startWithLastStoredPaymentMethod,
  });
}

class AuthenticationConfigurationDTO {
  final String? threeDSRequestorAppURL;

  AuthenticationConfigurationDTO({
    this.threeDSRequestorAppURL,
  });
}

class BillingAddressModeDTO {
  final BillingAddressModeTypeDTO type;
  final List<String> supportedCountryCodes;
  final List<String> hideForCardBrands;

  BillingAddressModeDTO({
    required this.type,
    required this.supportedCountryCodes,
    required this.hideForCardBrands,
  });
}

class CardConfigurationDTO {
  final BillingAddressModeDTO billingAddressMode;
  final CheckoutFieldVisibilityDTO koreanAuthenticationVisibility;
  final bool showCardholderName;
  final bool showSecurityCode;
  final bool showSecurityCodeForStoredCard;
  final bool showStorePaymentMethod;
  final bool showCardScanner;
  final CheckoutFieldVisibilityDTO socialSecurityNumberVisibility;
  final List<String>? supportedCardBrands;

  CardConfigurationDTO({
    required this.billingAddressMode,
    required this.koreanAuthenticationVisibility,
    required this.showCardholderName,
    required this.showSecurityCode,
    required this.showSecurityCodeForStoredCard,
    required this.showStorePaymentMethod,
    required this.showCardScanner,
    required this.socialSecurityNumberVisibility,
    this.supportedCardBrands,
  });
}

class SoftwareInfoDTO {
  final String id;
  final String version;

  SoftwareInfoDTO({
    required this.id,
    required this.version,
  });
}

class MerchantInfoDTO {
  final String? merchantName;
  final SoftwareInfoDTO? softwareInfo;

  MerchantInfoDTO({
    this.merchantName,
    this.softwareInfo,
  });
}

class BillingAddressParametersDTO {
  final String? format;
  final bool isPhoneNumberRequired;

  BillingAddressParametersDTO({
    this.format,
    required this.isPhoneNumberRequired,
  });
}

class IssuerCountryCodesDTO {
  final IssuerCountryCodesTypeDTO type;
  final List<String> codes;

  IssuerCountryCodesDTO({
    required this.type,
    required this.codes,
  });
}

class GooglePayAllowedCardDTO {
  final List<String>? allowedAuthMethods;
  final List<String>? allowedCardNetworks;
  final bool? allowPrepaidCards;
  final bool? allowCreditCards;
  final IssuerCountryCodesDTO? issuerCountryCodes;
  final bool? assuranceDetailsRequired;
  final bool? billingAddressRequired;
  final BillingAddressParametersDTO? billingAddressParameters;

  GooglePayAllowedCardDTO({
    this.allowedAuthMethods,
    this.allowedCardNetworks,
    this.allowPrepaidCards,
    this.allowCreditCards,
    this.issuerCountryCodes,
    this.assuranceDetailsRequired,
    this.billingAddressRequired,
    this.billingAddressParameters,
  });
}

class GooglePayAllowedPaymentMethodsDTO {
  final GooglePayAllowedCardDTO? card;

  GooglePayAllowedPaymentMethodsDTO({
    this.card,
  });
}

class GooglePayButtonAppearanceDTO {
  final GooglePayButtonThemeDTO? theme;
  final GooglePayButtonTypeDTO? type;
  final int? cornerRadius;

  GooglePayButtonAppearanceDTO({
    this.theme,
    this.type,
    this.cornerRadius,
  });
}

class ShippingAddressParametersDTO {
  final List<String>? allowedCountryCodes;
  final bool isPhoneNumberRequired;

  ShippingAddressParametersDTO({
    this.allowedCountryCodes,
    required this.isPhoneNumberRequired,
  });
}

class GooglePayConfigurationDTO {
  final GooglePayEnvironmentDTO googlePayEnvironment;
  final String countryCode;
  final String? merchantAccount;
  final MerchantInfoDTO? merchantInfo;
  final TotalPriceStatusDTO? totalPriceStatus;
  final bool? isEmailRequired;
  final bool? isExistingPaymentMethodRequired;
  final bool? isShippingAddressRequired;
  final ShippingAddressParametersDTO? shippingAddressParameters;
  final GooglePayAllowedPaymentMethodsDTO? allowedPaymentMethods;
  final String? checkoutOption;
  final GooglePayButtonAppearanceDTO? appearance;

  GooglePayConfigurationDTO({
    required this.googlePayEnvironment,
    required this.countryCode,
    this.merchantAccount,
    this.merchantInfo,
    this.totalPriceStatus,
    this.isEmailRequired,
    this.isExistingPaymentMethodRequired,
    this.isShippingAddressRequired,
    this.shippingAddressParameters,
    this.allowedPaymentMethods,
    this.checkoutOption,
    this.appearance,
  });
}

class ApplePayContactDTO {
  final String? phoneNumber;
  final String? emailAddress;
  final String? givenName;
  final String? familyName;
  final String? phoneticGivenName;
  final String? phoneticFamilyName;
  final List<String>? addressLines;
  final String? subLocality;
  final String? city;
  final String? postalCode;
  final String? subAdministrativeArea;
  final String? administrativeArea;
  final String? country;
  final String? countryCode;

  ApplePayContactDTO({
    this.phoneNumber,
    this.emailAddress,
    this.givenName,
    this.familyName,
    this.phoneticGivenName,
    this.phoneticFamilyName,
    this.addressLines,
    this.subLocality,
    this.city,
    this.postalCode,
    this.subAdministrativeArea,
    this.administrativeArea,
    this.country,
    this.countryCode,
  });
}

class ApplePaySummaryItemDTO {
  final String label;
  final AmountDTO amount;
  final ApplePaySummaryItemTypeDTO type;

  ApplePaySummaryItemDTO({
    required this.label,
    required this.amount,
    required this.type,
  });
}

class ApplePayShippingMethodDTO {
  final String label;
  final String detail;
  final AmountDTO amount;
  final String identifier;
  final String? startDate;
  final String? endDate;

  ApplePayShippingMethodDTO({
    required this.label,
    required this.detail,
    required this.amount,
    required this.identifier,
    this.startDate,
    this.endDate,
  });
}

class ApplePayPaymentErrorDTO {
  final ApplePayPaymentErrorTypeDTO type;
  final String? field;
  final String localizedDescription;

  ApplePayPaymentErrorDTO({
    required this.type,
    this.field,
    required this.localizedDescription,
  });
}

class ApplePayAuthorizedPaymentDTO {
  final String token;
  final String network;
  final ApplePayContactDTO? billingContact;
  final ApplePayContactDTO? shippingContact;
  final ApplePayShippingMethodDTO? shippingMethod;

  ApplePayAuthorizedPaymentDTO({
    required this.token,
    required this.network,
    this.billingContact,
    this.shippingContact,
    this.shippingMethod,
  });
}

class ApplePayAuthorizationResultDTO {
  final bool isSuccess;
  final List<ApplePayPaymentErrorDTO>? errors;

  ApplePayAuthorizationResultDTO({
    required this.isSuccess,
    this.errors,
  });
}

class ApplePayShippingMethodUpdateDTO {
  final List<ApplePaySummaryItemDTO> summaryItems;

  ApplePayShippingMethodUpdateDTO({
    required this.summaryItems,
  });
}

class ApplePayShippingContactUpdateDTO {
  final List<ApplePaySummaryItemDTO> summaryItems;
  final List<ApplePayShippingMethodDTO>? shippingMethods;
  final List<ApplePayPaymentErrorDTO>? errors;

  ApplePayShippingContactUpdateDTO({
    required this.summaryItems,
    this.shippingMethods,
    this.errors,
  });
}

class ApplePayCouponCodeUpdateDTO {
  final List<ApplePaySummaryItemDTO> summaryItems;
  final List<ApplePayShippingMethodDTO>? shippingMethods;
  final List<ApplePayPaymentErrorDTO>? errors;

  ApplePayCouponCodeUpdateDTO({
    required this.summaryItems,
    this.shippingMethods,
    this.errors,
  });
}

class ApplePayPaymentMethodDTO {
  final ApplePayPaymentMethodTypeDTO type;
  final String? displayName;
  final String? network;

  ApplePayPaymentMethodDTO({
    required this.type,
    this.displayName,
    this.network,
  });
}

class ApplePayPaymentMethodUpdateDTO {
  final List<ApplePaySummaryItemDTO> summaryItems;
  final List<ApplePayPaymentErrorDTO>? errors;

  ApplePayPaymentMethodUpdateDTO({
    required this.summaryItems,
    this.errors,
  });
}

class ApplePayButtonAppearanceDTO {
  final ApplePayButtonTypeDTO buttonType;
  final ApplePayButtonStyleDTO buttonStyle;
  final double? cornerRadius;

  ApplePayButtonAppearanceDTO({
    required this.buttonType,
    required this.buttonStyle,
    this.cornerRadius,
  });
}

class ApplePayConfigurationDTO {
  final String merchantId;
  final String merchantName;
  final AmountDTO amount;
  final String countryCode;
  final bool? allowOnboarding;
  final List<ApplePaySummaryItemDTO>? summaryItems;
  final List<String>? requiredBillingContactFields;
  final ApplePayContactDTO? billingContact;
  final List<String>? requiredShippingContactFields;
  final ApplePayContactDTO? shippingContact;
  final ApplePayShippingTypeDTO? shippingType;
  final bool? allowShippingContactEditing;
  final List<ApplePayShippingMethodDTO>? shippingMethods;
  final String? applicationData;
  final List<String>? supportedCountries;
  final ApplePayMerchantCapabilityDTO? merchantCapability;
  final bool? supportsCouponCode;
  final String? couponCode;
  final ApplePayButtonAppearanceDTO? buttonAppearance;

  ApplePayConfigurationDTO({
    required this.merchantId,
    required this.merchantName,
    required this.amount,
    required this.countryCode,
    this.allowOnboarding,
    this.summaryItems,
    this.requiredBillingContactFields,
    this.billingContact,
    this.requiredShippingContactFields,
    this.shippingContact,
    this.shippingType,
    this.allowShippingContactEditing,
    this.shippingMethods,
    this.applicationData,
    this.supportedCountries,
    this.merchantCapability,
    this.supportsCouponCode,
    this.couponCode,
    this.buttonAppearance,
  });
}

class ApplePayCallbacksDTO {
  final bool hasOnSelectShippingMethod;
  final bool hasOnSelectShippingContact;
  final bool hasOnChangeCouponCode;
  final bool hasOnAuthorize;
  final bool hasOnSelectPaymentMethod;

  ApplePayCallbacksDTO({
    required this.hasOnSelectShippingMethod,
    required this.hasOnSelectShippingContact,
    required this.hasOnChangeCouponCode,
    required this.hasOnAuthorize,
    required this.hasOnSelectPaymentMethod,
  });
}

class CardCallbacksDTO {
  final bool hasOnBinChange;
  final bool hasOnBinLookup;

  CardCallbacksDTO({
    required this.hasOnBinChange,
    required this.hasOnBinLookup,
  });
}

class CheckoutCallbacksDTO {
  final ApplePayCallbacksDTO? applePay;
  final CardCallbacksDTO? card;

  CheckoutCallbacksDTO({
    this.applePay,
    this.card,
  });
}

class CheckoutConfigurationDTO {
  final EnvironmentDTO environment;
  final String clientKey;
  final AnalyticsConfigurationDTO analyticsConfiguration;
  final bool showSubmitButton;
  final CheckoutThemeDTO? theme;
  final CardConfigurationDTO? card;
  final ApplePayConfigurationDTO? applePay;
  final GooglePayConfigurationDTO? googlePay;
  final DropInConfigurationDTO? dropIn;
  final AuthenticationConfigurationDTO? authentication;

  CheckoutConfigurationDTO({
    required this.environment,
    required this.clientKey,
    required this.analyticsConfiguration,
    required this.showSubmitButton,
    this.theme,
    this.card,
    this.applePay,
    this.googlePay,
    this.dropIn,
    this.authentication,
  });
}

class CardPaymentMethodDetailsDTO {
  final List<String> brands;
  final String? fundingSource;

  CardPaymentMethodDetailsDTO({
    required this.brands,
    this.fundingSource,
  });
}

/// [card] is only set when the native SDK returned its dedicated card type.
class RegularPaymentMethodDTO {
  final String id;
  final String type;
  final String name;
  final CardPaymentMethodDetailsDTO? card;

  RegularPaymentMethodDTO({
    required this.id,
    required this.type,
    required this.name,
    this.card,
  });
}

class StoredCardPaymentMethodDetailsDTO {
  final String brand;
  final String lastFour;
  final String expiryMonth;
  final String expiryYear;

  StoredCardPaymentMethodDetailsDTO({
    required this.brand,
    required this.lastFour,
    required this.expiryMonth,
    required this.expiryYear,
  });
}

/// [card] is only set when the native SDK returned its dedicated card type.
class StoredPaymentMethodDTO {
  final String id;
  final String type;
  final String name;
  final StoredCardPaymentMethodDetailsDTO? card;

  StoredPaymentMethodDTO({
    required this.id,
    required this.type,
    required this.name,
    this.card,
  });
}

class CheckoutSetupResultDTO {
  final String checkoutId;
  final List<RegularPaymentMethodDTO> regularPaymentMethods;
  final List<StoredPaymentMethodDTO> storedPaymentMethods;

  CheckoutSetupResultDTO({
    required this.checkoutId,
    required this.regularPaymentMethods,
    required this.storedPaymentMethods,
  });
}

class BeforeSubmitDataDTO {
  final AddressDTO? billingAddress;
  final AddressDTO? deliveryAddress;
  final ShopperNameDTO? shopperName;
  final String? shopperEmail;

  BeforeSubmitDataDTO({
    this.billingAddress,
    this.deliveryAddress,
    this.shopperName,
    this.shopperEmail,
  });
}

class BeforeSubmitResultDTO {
  final bool isAborted;
  final BeforeSubmitDataDTO? data;
  final String? sessionData;

  BeforeSubmitResultDTO({
    required this.isAborted,
    this.data,
    this.sessionData,
  });
}

class AddressDTO {
  final String? city;
  final String? country;
  final String? houseNumberOrName;
  final String? postalCode;
  final String? stateOrProvince;
  final String? street;

  AddressDTO({
    this.city,
    this.country,
    this.houseNumberOrName,
    this.postalCode,
    this.stateOrProvince,
    this.street,
  });
}

class ShopperNameDTO {
  final String? firstName;
  final String? lastName;
  final String? infix;
  final String? gender;

  ShopperNameDTO({
    this.firstName,
    this.lastName,
    this.infix,
    this.gender,
  });
}

class ActionComponentDataDTO {
  final String dataJson;

  ActionComponentDataDTO({
    required this.dataJson,
  });
}

class AdditionalDetailsResultDTO {
  final String resultCode;

  AdditionalDetailsResultDTO({
    required this.resultCode,
  });
}

class AdvancedCheckoutResultDTO {
  final String resultCode;

  AdvancedCheckoutResultDTO({
    required this.resultCode,
  });
}

class CheckoutCardDTO {
  final String? number;
  final String? expiryMonth;
  final String? expiryYear;
  final String? securityCode;

  CheckoutCardDTO({
    this.number,
    this.expiryMonth,
    this.expiryYear,
    this.securityCode,
  });
}

class CheckoutEncryptedCardDTO {
  final String? encryptedCardNumber;
  final String? encryptedExpiryMonth;
  final String? encryptedExpiryYear;
  final String? encryptedSecurityCode;

  CheckoutEncryptedCardDTO({
    this.encryptedCardNumber,
    this.encryptedExpiryMonth,
    this.encryptedExpiryYear,
    this.encryptedSecurityCode,
  });
}

class BinLookupBrandDTO {
  final String brand;
  final bool supported;
  final String? paymentMethodVariant;

  BinLookupBrandDTO({
    required this.brand,
    required this.supported,
    this.paymentMethodVariant,
  });
}

class BinLookupDataDTO {
  final String? issuingCountryCode;
  final List<BinLookupBrandDTO> brands;

  BinLookupDataDTO({
    this.issuingCountryCode,
    required this.brands,
  });
}

class CheckoutEventDTO {
  final CheckoutEventTypeDTO type;
  final String checkoutId;
  final String? componentId;
  final bool? requiresUserInteraction;
  final int? height;
  final List<BinLookupDataDTO>? binLookupData;
  final String? binValue;
  final String? resultCode;
  final String? sessionId;
  final String? sessionResult;
  final String? errorCode;
  final String? errorMessage;

  CheckoutEventDTO({
    required this.type,
    required this.checkoutId,
    this.componentId,
    this.requiresUserInteraction,
    this.height,
    this.binLookupData,
    this.binValue,
    this.resultCode,
    this.sessionId,
    this.sessionResult,
    this.errorCode,
    this.errorMessage,
  });
}

class CheckoutPaymentViewParamsDTO {
  final String checkoutId;
  final String componentId;
  final String paymentMethodId;

  CheckoutPaymentViewParamsDTO({
    required this.checkoutId,
    required this.componentId,
    required this.paymentMethodId,
  });
}

@HostApi()
abstract class CheckoutHostApi {
  @async
  CheckoutSetupResultDTO setupSession(
    SessionResponseDTO sessionResponse,
    CheckoutConfigurationDTO configuration,
    CheckoutCallbacksDTO callbacks,
  );

  void disposeCheckout(String checkoutId);

  /// Clears all native checkout state without a checkout id. Used to recover
  /// when Dart tracks no active checkout but the platform still holds one
  /// (for example after a hot restart or an interrupted action flow).
  void clearActiveCheckout();

  @async
  bool isPaymentMethodAvailable(String checkoutId, String paymentMethodId);

  @async
  void startDropIn(String checkoutId);

  @async
  AdvancedCheckoutResultDTO handleAction(
    String actionId,
    String actionJson,
    CheckoutConfigurationDTO configuration,
  );

  void setLogLevel(CheckoutLogLevelDTO level);

  @async
  CheckoutEncryptedCardDTO encryptCard(
    CheckoutCardDTO card,
    String publicKey,
  );

  @async
  String encryptField(
    CheckoutEncryptorFieldDTO field,
    String value,
    String publicKey,
  );

  bool validateCardNumber(String cardNumber, bool enableLuhnCheck);

  bool validateCardExpiryDate(String expiryMonth, String expiryYear);

  bool validateCardSecurityCode(String securityCode, String? cardBrand);

  String getThreeDS2SdkVersion();
}

@HostApi()
abstract class ComponentHostApi {
  @async
  void submit(String checkoutId, String componentId);

  void dispose(String checkoutId, String componentId);
}

@FlutterApi()
abstract class CheckoutCallbacksFlutterApi {
  @async
  BeforeSubmitResultDTO onBeforeSubmit(
    String checkoutId,
    BeforeSubmitDataDTO data,
  );

  @async
  ApplePayShippingMethodUpdateDTO onApplePaySelectShippingMethod(
    String checkoutId,
    ApplePayShippingMethodDTO shippingMethod,
    List<ApplePaySummaryItemDTO> currentSummaryItems,
  );

  @async
  ApplePayShippingContactUpdateDTO onApplePaySelectShippingContact(
    String checkoutId,
    ApplePayContactDTO contact,
    List<ApplePaySummaryItemDTO> currentSummaryItems,
  );

  @async
  ApplePayCouponCodeUpdateDTO onApplePayChangeCouponCode(
    String checkoutId,
    String couponCode,
    List<ApplePaySummaryItemDTO> currentSummaryItems,
  );

  @async
  ApplePayPaymentMethodUpdateDTO onApplePaySelectPaymentMethod(
    String checkoutId,
    ApplePayPaymentMethodDTO paymentMethod,
    List<ApplePaySummaryItemDTO> currentSummaryItems,
  );

  @async
  ApplePayAuthorizationResultDTO onApplePayAuthorize(
    String checkoutId,
    ApplePayAuthorizedPaymentDTO payment,
  );
}

@FlutterApi()
abstract class ActionOnlyFlutterApi {
  @async
  AdditionalDetailsResultDTO onAdditionalDetails(
    String actionId,
    ActionComponentDataDTO data,
  );
}

@EventChannelApi()
abstract class CheckoutEvents {
  CheckoutEventDTO events();
}
