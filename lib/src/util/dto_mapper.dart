import 'dart:convert';

import '../common/model/action_component_data.dart';
import '../common/model/address.dart';
import '../common/model/amount.dart';
import '../common/model/analytics_configuration.dart';
import '../common/model/authentication_configuration.dart';
import '../common/model/before_submit.dart';
import '../common/model/billing_address_mode.dart';
import '../common/model/card_brand.dart';
import '../common/model/card_callbacks/bin_lookup_data.dart';
import '../common/model/card_callbacks/card_callbacks.dart';
import '../common/model/card_funding_source.dart';
import '../common/model/checkout_callbacks.dart';
import '../common/model/checkout_card.dart';
import '../common/model/checkout_configuration.dart';
import '../common/model/checkout_encrypted_card.dart';
import '../common/model/checkout_encryptor.dart';
import '../common/model/checkout_field_visibility.dart';
import '../common/model/checkout_log_level.dart';
import '../common/model/checkout_results.dart';
import '../common/model/checkout_theme.dart';
import '../common/model/drop_in_configuration.dart';
import '../common/model/environment.dart';
import '../common/model/google_pay_environment.dart';
import '../common/model/payment_method.dart';
import '../common/model/payment_method_configurations/apple_pay/apple_pay_authorization_result.dart';
import '../common/model/payment_method_configurations/apple_pay/apple_pay_authorized_payment.dart';
import '../common/model/payment_method_configurations/apple_pay/apple_pay_callbacks.dart';
import '../common/model/payment_method_configurations/apple_pay/apple_pay_configuration.dart';
import '../common/model/payment_method_configurations/apple_pay/apple_pay_contact.dart';
import '../common/model/payment_method_configurations/apple_pay/apple_pay_coupon_code_update.dart';
import '../common/model/payment_method_configurations/apple_pay/apple_pay_merchant_capability.dart';
import '../common/model/payment_method_configurations/apple_pay/apple_pay_payment_error.dart';
import '../common/model/payment_method_configurations/apple_pay/apple_pay_payment_error_type.dart';
import '../common/model/payment_method_configurations/apple_pay/apple_pay_payment_method.dart';
import '../common/model/payment_method_configurations/apple_pay/apple_pay_payment_method_type.dart';
import '../common/model/payment_method_configurations/apple_pay/apple_pay_payment_method_update.dart';
import '../common/model/payment_method_configurations/apple_pay/apple_pay_shipping_contact_update.dart';
import '../common/model/payment_method_configurations/apple_pay/apple_pay_shipping_method.dart';
import '../common/model/payment_method_configurations/apple_pay/apple_pay_shipping_method_update.dart';
import '../common/model/payment_method_configurations/apple_pay/apple_pay_shipping_type.dart';
import '../common/model/payment_method_configurations/apple_pay/apple_pay_summary_item.dart';
import '../common/model/payment_method_configurations/apple_pay/apple_pay_summary_item_type.dart';
import '../common/model/payment_method_configurations/card_configuration.dart';
import '../common/model/payment_method_configurations/google_pay/billing_address_parameters.dart';
import '../common/model/payment_method_configurations/google_pay/google_pay_allowed_payment_methods.dart';
import '../common/model/payment_method_configurations/google_pay/google_pay_button_appearance.dart';
import '../common/model/payment_method_configurations/google_pay/google_pay_button_theme.dart';
import '../common/model/payment_method_configurations/google_pay/google_pay_button_type.dart';
import '../common/model/payment_method_configurations/google_pay/google_pay_configuration.dart';
import '../common/model/payment_method_configurations/google_pay/issuer_country_codes.dart';
import '../common/model/payment_method_configurations/google_pay/merchant_info.dart';
import '../common/model/payment_method_configurations/google_pay/shipping_address_parameters.dart';
import '../common/model/payment_method_configurations/google_pay/software_info.dart';
import '../common/model/session_response.dart';
import '../common/model/shopper_name.dart';
import '../common/model/total_price_status.dart';
import '../components/apple_pay/model/apple_pay_button_appearance.dart';
import '../components/apple_pay/model/apple_pay_button_style.dart';
import '../components/apple_pay/model/apple_pay_button_type.dart';
import '../generated/platform_api.g.dart';

extension SessionResponseMapper on SessionResponse {
  SessionResponseDTO toDTO() => SessionResponseDTO(
        id: id,
        sessionData: sessionData,
      );
}

extension AmountMapper on Amount {
  AmountDTO toDTO() => AmountDTO(
        currency: currency,
        value: value,
      );
}

extension AnalyticsConfigurationMapper on AnalyticsConfiguration {
  AnalyticsConfigurationDTO toDTO() => AnalyticsConfigurationDTO(
        isEnabled: isEnabled,
      );
}

extension CheckoutConfigurationMapper on CheckoutConfiguration {
  CheckoutConfigurationDTO toDTO() => CheckoutConfigurationDTO(
        environment: environment.toDTO(),
        clientKey: clientKey,
        analyticsConfiguration: analyticsConfiguration.toDTO(),
        showSubmitButton: showSubmitButton,
        theme: theme?.toDTO(),
        card: card?.toDTO(),
        applePay: applePay?.toDTO(),
        googlePay: googlePay?.toDTO(),
        dropIn: dropIn?.toDTO(),
        authentication: authentication?.toDTO(),
      );
}

extension EnvironmentMapper on Environment {
  EnvironmentDTO toDTO() => switch (this) {
        Environment.test => EnvironmentDTO.test,
        Environment.liveEurope => EnvironmentDTO.liveEurope,
        Environment.liveUnitedStates => EnvironmentDTO.liveUnitedStates,
        Environment.liveAustralia => EnvironmentDTO.liveAustralia,
        Environment.liveApse => EnvironmentDTO.liveApse,
        Environment.liveIndia => EnvironmentDTO.liveIndia,
        Environment.liveNea => EnvironmentDTO.liveNea,
      };
}

extension CheckoutLogLevelMapper on CheckoutLogLevel {
  CheckoutLogLevelDTO toDTO() => switch (this) {
        CheckoutLogLevel.verbose => CheckoutLogLevelDTO.verbose,
        CheckoutLogLevel.off => CheckoutLogLevelDTO.off,
      };
}

extension CheckoutThemeMapper on CheckoutTheme {
  CheckoutThemeDTO toDTO() => CheckoutThemeDTO(
        colors: colors.toDTO(),
        darkColors: darkColors?.toDTO(),
      );
}

extension CheckoutColorsMapper on CheckoutColors {
  // Colors are sent as ARGB integers, which both native SDKs read directly.
  CheckoutColorsDTO toDTO() => CheckoutColorsDTO(
        background: background?.toARGB32(),
        container: container?.toARGB32(),
        containerOutline: containerOutline?.toARGB32(),
        primary: primary?.toARGB32(),
        textOnPrimary: textOnPrimary?.toARGB32(),
        highlight: highlight?.toARGB32(),
        destructive: destructive?.toARGB32(),
        textOnDestructive: textOnDestructive?.toARGB32(),
        disabled: disabled?.toARGB32(),
        textOnDisabled: textOnDisabled?.toARGB32(),
        separator: separator?.toARGB32(),
        text: text?.toARGB32(),
        textSecondary: textSecondary?.toARGB32(),
      );
}

extension DropInConfigurationMapper on DropInConfiguration {
  DropInConfigurationDTO toDTO() => DropInConfigurationDTO(
        hideStoredPaymentMethods: hideStoredPaymentMethods,
        startWithLastStoredPaymentMethod: startWithLastStoredPaymentMethod,
      );
}

extension AuthenticationConfigurationMapper on AuthenticationConfiguration {
  AuthenticationConfigurationDTO toDTO() => AuthenticationConfigurationDTO(
        threeDSRequestorAppURL: threeDSRequestorAppURL,
      );
}

extension CardConfigurationMapper on CardConfiguration {
  CardConfigurationDTO toDTO() => CardConfigurationDTO(
        billingAddressMode: billingAddressMode.toDTO(),
        koreanAuthenticationVisibility: koreanAuthenticationVisibility.toDTO(),
        showCardholderName: showCardholderName,
        showSecurityCode: showSecurityCode,
        showSecurityCodeForStoredCard: showSecurityCodeForStoredCard,
        showStorePaymentMethod: showStorePaymentMethod,
        showCardScanner: showCardScanner,
        socialSecurityNumberVisibility: socialSecurityNumberVisibility.toDTO(),
        supportedCardBrands: supportedCardBrands?.toTxVariants(),
      );
}

extension BillingAddressModeMapper on BillingAddressMode {
  BillingAddressModeDTO toDTO() => switch (this) {
        BillingAddressModeNone() => BillingAddressModeDTO(
            type: BillingAddressModeTypeDTO.none,
            supportedCountryCodes: const [],
            hideForCardBrands: const [],
          ),
        BillingAddressModePostalCode(:final hideForCardBrands) =>
          BillingAddressModeDTO(
            type: BillingAddressModeTypeDTO.postalCode,
            supportedCountryCodes: const [],
            hideForCardBrands: hideForCardBrands.toTxVariants(),
          ),
        BillingAddressModeFull(
          :final supportedCountryCodes,
          :final hideForCardBrands,
        ) =>
          BillingAddressModeDTO(
            type: BillingAddressModeTypeDTO.full,
            supportedCountryCodes:
                _normalizeCountryCodes(supportedCountryCodes),
            hideForCardBrands: hideForCardBrands.toTxVariants(),
          ),
      };
}

extension CheckoutFieldVisibilityMapper on CheckoutFieldVisibility {
  CheckoutFieldVisibilityDTO toDTO() => switch (this) {
        CheckoutFieldVisibility.show => CheckoutFieldVisibilityDTO.show,
        CheckoutFieldVisibility.hide => CheckoutFieldVisibilityDTO.hide,
        CheckoutFieldVisibility.auto => CheckoutFieldVisibilityDTO.auto,
      };
}

extension CardBrandsMapper on Iterable<CardBrand> {
  List<String> toTxVariants() => map((brand) => brand.txVariant).toList();
}

extension CheckoutCallbacksMapper on CheckoutCallbacks {
  CheckoutCallbacksDTO toDTO() => CheckoutCallbacksDTO(
        applePay: applePay?.toDTO(),
        card: card?.toDTO(),
      );
}

extension ApplePayCallbacksMapper on ApplePayCallbacks {
  ApplePayCallbacksDTO toDTO() => ApplePayCallbacksDTO(
        hasOnSelectShippingMethod: onSelectShippingMethod != null,
        hasOnSelectShippingContact: onSelectShippingContact != null,
        hasOnChangeCouponCode: onChangeCouponCode != null,
        hasOnAuthorize: onAuthorize != null,
        hasOnSelectPaymentMethod: onSelectPaymentMethod != null,
      );
}

extension CardCallbacksMapper on CardCallbacks {
  CardCallbacksDTO toDTO() => CardCallbacksDTO(
        hasOnBinChange: onBinChange != null,
        hasOnBinLookup: onBinLookup != null,
      );
}

extension GooglePayConfigurationMapper on GooglePayConfiguration {
  GooglePayConfigurationDTO toDTO() => GooglePayConfigurationDTO(
        googlePayEnvironment: switch (googlePayEnvironment) {
          GooglePayEnvironment.test => GooglePayEnvironmentDTO.test,
          GooglePayEnvironment.production => GooglePayEnvironmentDTO.production,
        },
        countryCode: _normalizeCountryCode(countryCode),
        merchantAccount: merchantAccount,
        merchantInfo: merchantInfo?.toDTO(),
        totalPriceStatus: totalPriceStatus?.toDTO(),
        isEmailRequired: isEmailRequired,
        isExistingPaymentMethodRequired: isExistingPaymentMethodRequired,
        isShippingAddressRequired: isShippingAddressRequired,
        shippingAddressParameters: shippingAddressParameters?.toDTO(),
        allowedPaymentMethods: allowedPaymentMethods?.toDTO(),
        checkoutOption: checkoutOption,
        appearance: appearance?.toDTO(),
      );
}

extension GooglePayAllowedPaymentMethodsMapper
    on GooglePayAllowedPaymentMethods {
  GooglePayAllowedPaymentMethodsDTO toDTO() =>
      GooglePayAllowedPaymentMethodsDTO(
        card: card?.toDTO(),
      );
}

extension GooglePayAllowedCardMapper on GooglePayAllowedCard {
  GooglePayAllowedCardDTO toDTO() => GooglePayAllowedCardDTO(
        allowedAuthMethods: allowedAuthMethods,
        allowedCardNetworks: allowedCardNetworks,
        allowPrepaidCards: allowPrepaidCards,
        allowCreditCards: allowCreditCards,
        issuerCountryCodes: issuerCountryCodes?.toDTO(),
        assuranceDetailsRequired: assuranceDetailsRequired,
        billingAddressRequired: billingAddressRequired,
        billingAddressParameters: billingAddressParameters?.toDTO(),
      );
}

extension IssuerCountryCodesMapper on IssuerCountryCodes {
  IssuerCountryCodesDTO toDTO() => switch (this) {
        AllowedIssuerCountryCodes() => IssuerCountryCodesDTO(
            type: IssuerCountryCodesTypeDTO.allowed,
            codes: _normalizeCountryCodes(codes),
          ),
        BlockedIssuerCountryCodes() => IssuerCountryCodesDTO(
            type: IssuerCountryCodesTypeDTO.blocked,
            codes: _normalizeCountryCodes(codes),
          ),
      };
}

extension BillingAddressParametersMapper on BillingAddressParameters {
  BillingAddressParametersDTO toDTO() => BillingAddressParametersDTO(
        format: format,
        isPhoneNumberRequired: isPhoneNumberRequired,
      );
}

extension MerchantInfoMapper on MerchantInfo {
  MerchantInfoDTO toDTO() => MerchantInfoDTO(
        merchantName: merchantName,
        softwareInfo: softwareInfo?.toDTO(),
      );
}

extension SoftwareInfoMapper on SoftwareInfo {
  SoftwareInfoDTO toDTO() => SoftwareInfoDTO(
        id: id,
        version: version,
      );
}

extension GooglePayButtonAppearanceMapper on GooglePayButtonAppearance {
  GooglePayButtonAppearanceDTO toDTO() => GooglePayButtonAppearanceDTO(
        theme: switch (theme) {
          GooglePayButtonTheme.light => GooglePayButtonThemeDTO.light,
          GooglePayButtonTheme.dark => GooglePayButtonThemeDTO.dark,
          null => null,
        },
        type: switch (type) {
          GooglePayButtonType.book => GooglePayButtonTypeDTO.book,
          GooglePayButtonType.buy => GooglePayButtonTypeDTO.buy,
          GooglePayButtonType.checkout => GooglePayButtonTypeDTO.checkout,
          GooglePayButtonType.donate => GooglePayButtonTypeDTO.donate,
          GooglePayButtonType.order => GooglePayButtonTypeDTO.order,
          GooglePayButtonType.pay => GooglePayButtonTypeDTO.pay,
          GooglePayButtonType.plain => GooglePayButtonTypeDTO.plain,
          GooglePayButtonType.subscribe => GooglePayButtonTypeDTO.subscribe,
          GooglePayButtonType.pix => GooglePayButtonTypeDTO.pix,
          GooglePayButtonType.ewallet => GooglePayButtonTypeDTO.ewallet,
          null => null,
        },
        cornerRadius: cornerRadius,
      );
}

extension ShippingAddressParametersMapper on ShippingAddressParameters {
  ShippingAddressParametersDTO toDTO() => ShippingAddressParametersDTO(
        allowedCountryCodes:
            _normalizeNullableCountryCodes(allowedCountryCodes),
        isPhoneNumberRequired: isPhoneNumberRequired,
      );
}

extension TotalPriceStatusMapper on TotalPriceStatus {
  TotalPriceStatusDTO toDTO() => switch (this) {
        TotalPriceStatus.notCurrentlyKnown =>
          TotalPriceStatusDTO.notCurrentlyKnown,
        TotalPriceStatus.estimated => TotalPriceStatusDTO.estimated,
        TotalPriceStatus.finalPrice => TotalPriceStatusDTO.finalPrice,
      };
}

extension ApplePayConfigurationMapper on ApplePayConfiguration {
  ApplePayConfigurationDTO toDTO() => ApplePayConfigurationDTO(
        merchantId: merchantId,
        merchantName: merchantName,
        amount: amount.toDTO(),
        countryCode: _normalizeCountryCode(countryCode),
        allowOnboarding: allowOnboarding,
        summaryItems: applePaySummaryItems
            ?.map((summaryItem) => summaryItem.toDTO())
            .toList(),
        requiredBillingContactFields:
            requiredBillingContactFields?.map((field) => field.name).toList(),
        billingContact: billingContact?.toDTO(),
        requiredShippingContactFields:
            requiredShippingContactFields?.map((field) => field.name).toList(),
        shippingContact: shippingContact?.toDTO(),
        shippingType: applePayShippingType?.toDTO(),
        allowShippingContactEditing: allowShippingContactEditing,
        shippingMethods: shippingMethods
            ?.map((shippingMethod) => shippingMethod.toDTO())
            .toList(),
        applicationData: applicationData,
        supportedCountries: supportedCountries,
        merchantCapability: merchantCapability?.toDTO(),
        supportsCouponCode: supportsCouponCode,
        couponCode: couponCode,
        buttonAppearance: buttonAppearance?.toDTO(),
      );
}

extension ApplePayButtonAppearanceMapper on ApplePayButtonAppearance {
  ApplePayButtonAppearanceDTO toDTO() => ApplePayButtonAppearanceDTO(
        buttonType: buttonType.toDTO(),
        buttonStyle: buttonStyle.toDTO(),
        cornerRadius: cornerRadius,
      );
}

extension ApplePayButtonStyleMapper on ApplePayButtonStyle {
  ApplePayButtonStyleDTO toDTO() => switch (this) {
        ApplePayButtonStyle.black => ApplePayButtonStyleDTO.black,
        ApplePayButtonStyle.white => ApplePayButtonStyleDTO.white,
        ApplePayButtonStyle.whiteOutline => ApplePayButtonStyleDTO.whiteOutline,
        ApplePayButtonStyle.automatic => ApplePayButtonStyleDTO.automatic,
      };
}

extension ApplePayButtonTypeMapper on ApplePayButtonType {
  ApplePayButtonTypeDTO toDTO() => ApplePayButtonTypeDTO.values[index];
}

extension ApplePaySummaryItemMapper on ApplePaySummaryItem {
  ApplePaySummaryItemDTO toDTO() => ApplePaySummaryItemDTO(
        label: label,
        amount: amount.toDTO(),
        type: switch (type) {
          ApplePaySummaryItemType.pending => ApplePaySummaryItemTypeDTO.pending,
          ApplePaySummaryItemType.definite =>
            ApplePaySummaryItemTypeDTO.definite,
        },
      );
}

extension ApplePayContactMapper on ApplePayContact {
  ApplePayContactDTO toDTO() => ApplePayContactDTO(
        phoneNumber: phoneNumber,
        emailAddress: emailAddress,
        givenName: givenName,
        familyName: familyName,
        phoneticGivenName: phoneticGivenName,
        phoneticFamilyName: phoneticFamilyName,
        addressLines: addressLines,
        subLocality: subLocality,
        city: city,
        postalCode: postalCode,
        subAdministrativeArea: subAdministrativeArea,
        administrativeArea: administrativeArea,
        country: country,
        countryCode: countryCode,
      );
}

extension ApplePayShippingMethodMapper on ApplePayShippingMethod {
  ApplePayShippingMethodDTO toDTO() => ApplePayShippingMethodDTO(
        label: label,
        detail: detail,
        amount: amount.toDTO(),
        identifier: identifier,
        startDate: startDate?.toUtc().toIso8601String(),
        endDate: endDate?.toUtc().toIso8601String(),
      );
}

extension ApplePayShippingTypeMapper on ApplePayShippingType {
  ApplePayShippingTypeDTO toDTO() => switch (this) {
        ApplePayShippingType.shipping => ApplePayShippingTypeDTO.shipping,
        ApplePayShippingType.delivery => ApplePayShippingTypeDTO.delivery,
        ApplePayShippingType.storePickup => ApplePayShippingTypeDTO.storePickup,
        ApplePayShippingType.servicePickup =>
          ApplePayShippingTypeDTO.servicePickup,
      };
}

extension ApplePayMerchantCapabilityMapper on ApplePayMerchantCapability {
  ApplePayMerchantCapabilityDTO toDTO() => switch (this) {
        ApplePayMerchantCapability.debit => ApplePayMerchantCapabilityDTO.debit,
        ApplePayMerchantCapability.credit =>
          ApplePayMerchantCapabilityDTO.credit,
      };
}

extension BeforeSubmitDataMapper on BeforeSubmitData {
  BeforeSubmitDataDTO toDTO() => BeforeSubmitDataDTO(
        billingAddress: billingAddress?.toDTO(),
        deliveryAddress: deliveryAddress?.toDTO(),
        shopperName: shopperName?.toDTO(),
        shopperEmail: shopperEmail,
      );
}

extension BeforeSubmitResultMapper on BeforeSubmitResult {
  BeforeSubmitResultDTO toDTO() => switch (this) {
        BeforeSubmitProceed(data: final data, sessionData: final sessionData) =>
          BeforeSubmitResultDTO(
            isAborted: false,
            data: data.toDTO(),
            sessionData: sessionData,
          ),
        BeforeSubmitAbort() => BeforeSubmitResultDTO(isAborted: true),
      };
}

extension BeforeSubmitDataDTOMapper on BeforeSubmitDataDTO {
  BeforeSubmitData toModel() => BeforeSubmitData(
        billingAddress: billingAddress?.toModel(),
        deliveryAddress: deliveryAddress?.toModel(),
        shopperName: shopperName?.toModel(),
        shopperEmail: shopperEmail,
      );
}

extension AddressMapper on Address {
  AddressDTO toDTO() => AddressDTO(
        city: city,
        country: country,
        houseNumberOrName: _joinNonEmpty(houseNumberOrName, apartment),
        postalCode: postalCode,
        stateOrProvince: stateOrProvince,
        street: street,
      );
}

extension AddressDTOMapper on AddressDTO {
  Address toModel() => Address(
        city: city,
        country: country,
        houseNumberOrName: houseNumberOrName,
        postalCode: postalCode,
        stateOrProvince: stateOrProvince,
        street: street,
      );
}

extension ShopperNameMapper on ShopperName {
  ShopperNameDTO toDTO() => ShopperNameDTO(
        firstName: firstName,
        lastName: lastName,
        infix: infix,
        gender: gender,
      );
}

extension ShopperNameDTOMapper on ShopperNameDTO {
  ShopperName toModel() => ShopperName(
        firstName: firstName,
        lastName: lastName,
        infix: infix,
        gender: gender,
      );
}

extension ApplePaySummaryItemDTOMapper on ApplePaySummaryItemDTO {
  ApplePaySummaryItem toModel() => ApplePaySummaryItem(
        label: label,
        amount: Amount(value: amount.value, currency: amount.currency),
        type: switch (type) {
          ApplePaySummaryItemTypeDTO.pending => ApplePaySummaryItemType.pending,
          ApplePaySummaryItemTypeDTO.definite =>
            ApplePaySummaryItemType.definite,
        },
      );
}

extension ApplePayShippingMethodDTOMapper on ApplePayShippingMethodDTO {
  ApplePayShippingMethod toModel() {
    final start = startDate;
    final end = endDate;
    return ApplePayShippingMethod(
      label: label,
      detail: detail,
      amount: Amount(value: amount.value, currency: amount.currency),
      identifier: identifier,
      startDate: start == null ? null : DateTime.tryParse(start),
      endDate: end == null ? null : DateTime.tryParse(end),
    );
  }
}

extension ApplePayContactDTOMapper on ApplePayContactDTO {
  ApplePayContact toModel() => ApplePayContact(
        phoneNumber: phoneNumber,
        emailAddress: emailAddress,
        givenName: givenName,
        familyName: familyName,
        phoneticGivenName: phoneticGivenName,
        phoneticFamilyName: phoneticFamilyName,
        addressLines: addressLines,
        subLocality: subLocality,
        city: city,
        postalCode: postalCode,
        subAdministrativeArea: subAdministrativeArea,
        administrativeArea: administrativeArea,
        country: country,
        countryCode: countryCode,
      );
}

extension ApplePayAuthorizedPaymentDTOMapper on ApplePayAuthorizedPaymentDTO {
  ApplePayAuthorizedPayment toModel() => ApplePayAuthorizedPayment(
        token: token,
        network: network,
        billingContact: billingContact?.toModel(),
        shippingContact: shippingContact?.toModel(),
        shippingMethod: shippingMethod?.toModel(),
      );
}

extension ApplePayPaymentMethodDTOMapper on ApplePayPaymentMethodDTO {
  ApplePayPaymentMethod toModel() => ApplePayPaymentMethod(
        type: switch (type) {
          ApplePayPaymentMethodTypeDTO.unknown =>
            ApplePayPaymentMethodType.unknown,
          ApplePayPaymentMethodTypeDTO.debit => ApplePayPaymentMethodType.debit,
          ApplePayPaymentMethodTypeDTO.credit =>
            ApplePayPaymentMethodType.credit,
          ApplePayPaymentMethodTypeDTO.prepaid =>
            ApplePayPaymentMethodType.prepaid,
          ApplePayPaymentMethodTypeDTO.store => ApplePayPaymentMethodType.store,
          ApplePayPaymentMethodTypeDTO.eMoney =>
            ApplePayPaymentMethodType.eMoney,
        },
        displayName: displayName,
        network: network,
      );
}

extension ApplePayShippingMethodUpdateMapper on ApplePayShippingMethodUpdate {
  ApplePayShippingMethodUpdateDTO toDTO() => ApplePayShippingMethodUpdateDTO(
        summaryItems: summaryItems.map((item) => item.toDTO()).toList(),
      );
}

extension ApplePayShippingContactUpdateMapper on ApplePayShippingContactUpdate {
  ApplePayShippingContactUpdateDTO toDTO() => ApplePayShippingContactUpdateDTO(
        summaryItems: summaryItems.map((item) => item.toDTO()).toList(),
        shippingMethods:
            shippingMethods?.map((method) => method.toDTO()).toList(),
        errors: errors?.map((error) => error.toDTO()).toList(),
      );
}

extension ApplePayCouponCodeUpdateMapper on ApplePayCouponCodeUpdate {
  ApplePayCouponCodeUpdateDTO toDTO() => ApplePayCouponCodeUpdateDTO(
        summaryItems: summaryItems.map((item) => item.toDTO()).toList(),
        shippingMethods:
            shippingMethods?.map((method) => method.toDTO()).toList(),
        errors: errors?.map((error) => error.toDTO()).toList(),
      );
}

extension ApplePayPaymentMethodUpdateMapper on ApplePayPaymentMethodUpdate {
  ApplePayPaymentMethodUpdateDTO toDTO() => ApplePayPaymentMethodUpdateDTO(
        summaryItems: summaryItems.map((item) => item.toDTO()).toList(),
        errors: errors?.map((error) => error.toDTO()).toList(),
      );
}

extension ApplePayAuthorizationResultMapper on ApplePayAuthorizationResult {
  ApplePayAuthorizationResultDTO toDTO() => switch (this) {
        ApplePayAuthorizationSuccess() =>
          ApplePayAuthorizationResultDTO(isSuccess: true),
        ApplePayAuthorizationFailure(errors: final errors) =>
          ApplePayAuthorizationResultDTO(
            isSuccess: false,
            errors: errors.map((error) => error.toDTO()).toList(),
          ),
      };
}

extension ApplePayPaymentErrorMapper on ApplePayPaymentError {
  ApplePayPaymentErrorDTO toDTO() => ApplePayPaymentErrorDTO(
        type: switch (type) {
          ApplePayPaymentErrorType.billingAddress =>
            ApplePayPaymentErrorTypeDTO.billingAddress,
          ApplePayPaymentErrorType.shippingAddress =>
            ApplePayPaymentErrorTypeDTO.shippingAddress,
          ApplePayPaymentErrorType.contact =>
            ApplePayPaymentErrorTypeDTO.contact,
          ApplePayPaymentErrorType.couponCode =>
            ApplePayPaymentErrorTypeDTO.couponCode,
          ApplePayPaymentErrorType.shippingAddressUnserviceable =>
            ApplePayPaymentErrorTypeDTO.shippingAddressUnserviceable,
          ApplePayPaymentErrorType.couponCodeExpired =>
            ApplePayPaymentErrorTypeDTO.couponCodeExpired,
          ApplePayPaymentErrorType.unknown =>
            ApplePayPaymentErrorTypeDTO.unknown,
        },
        field: field?.name,
        localizedDescription: localizedDescription,
      );
}

extension ActionComponentDataDTOMapper on ActionComponentDataDTO {
  ActionComponentData fromDTO() => ActionComponentData.fromJson(
        _decodeObject(dataJson, 'ActionComponentData'),
      );
}

extension AdditionalDetailsResultMapper on AdditionalDetailsResult {
  AdditionalDetailsResultDTO toDTO() => switch (this) {
        AdditionalDetailsCompletion(resultCode: final resultCode) =>
          AdditionalDetailsResultDTO(resultCode: resultCode),
      };
}

extension CheckoutEventMapper on CheckoutEventDTO {
  BinLookupData? get mappedBinLookupData =>
      binLookupData?.isEmpty == true ? null : binLookupData?.first.toModel();
}

extension BinLookupDataDTOMapper on BinLookupDataDTO {
  BinLookupData toModel() => BinLookupData(
        issuingCountryCode: issuingCountryCode,
        brands: brands.map((brand) => brand.toModel()).toList(),
      );
}

extension BinLookupBrandDTOMapper on BinLookupBrandDTO {
  BinLookupBrand toModel() => BinLookupBrand(
        brand: brand,
        supported: supported,
        paymentMethodVariant: paymentMethodVariant,
      );
}

extension CheckoutSetupResultMapper on CheckoutSetupResultDTO {
  PaymentMethods toPaymentMethods() => createPaymentMethods(
        regular:
            regularPaymentMethods.map((method) => method.toModel()).toList(),
        stored: storedPaymentMethods.map((method) => method.toModel()).toList(),
      );
}

extension RegularPaymentMethodDTOMapper on RegularPaymentMethodDTO {
  RegularPaymentMethod toModel() {
    final details = card;
    if (details == null) {
      return createRegularPaymentMethod(
        id: _requireText(id, 'RegularPaymentMethod.id'),
        type: _requireText(type, 'RegularPaymentMethod.type'),
        name: _requireText(name, 'RegularPaymentMethod.name'),
      );
    }
    final fundingSource = details.fundingSource;
    return createCardPaymentMethod(
      id: _requireText(id, 'CardPaymentMethod.id'),
      type: _requireText(type, 'CardPaymentMethod.type'),
      name: _requireText(name, 'CardPaymentMethod.name'),
      brands: details.brands.map(CardBrand.new).toList(),
      fundingSource:
          fundingSource == null ? null : CardFundingSource(fundingSource),
    );
  }
}

extension StoredPaymentMethodDTOMapper on StoredPaymentMethodDTO {
  StoredPaymentMethod toModel() {
    final details = card;
    if (details == null) {
      return createStoredPaymentMethod(
        id: _requireText(id, 'StoredPaymentMethod.id'),
        type: _requireText(type, 'StoredPaymentMethod.type'),
        name: _requireText(name, 'StoredPaymentMethod.name'),
      );
    }
    return createStoredCardPaymentMethod(
      id: _requireText(id, 'StoredCardPaymentMethod.id'),
      type: _requireText(type, 'StoredCardPaymentMethod.type'),
      name: _requireText(name, 'StoredCardPaymentMethod.name'),
      brand: CardBrand(
        _requireText(details.brand, 'StoredCardPaymentMethod.brand'),
      ),
      lastFour: details.lastFour,
      expiryMonth: details.expiryMonth,
      expiryYear: details.expiryYear,
    );
  }
}

extension CheckoutCardMapper on CheckoutCard {
  CheckoutCardDTO toDTO() => CheckoutCardDTO(
        number: number,
        expiryMonth: expiryMonth,
        expiryYear: expiryYear,
        securityCode: securityCode,
      );
}

extension CheckoutEncryptedCardDTOMapper on CheckoutEncryptedCardDTO {
  CheckoutEncryptedCard toModel() => CheckoutEncryptedCard(
        encryptedCardNumber: encryptedCardNumber,
        encryptedExpiryMonth: encryptedExpiryMonth,
        encryptedExpiryYear: encryptedExpiryYear,
        encryptedSecurityCode: encryptedSecurityCode,
      );
}

extension CheckoutEncryptorFieldMapper on CheckoutEncryptorField {
  CheckoutEncryptorFieldDTO toDTO() => switch (this) {
        CheckoutEncryptorField.cardNumber =>
          CheckoutEncryptorFieldDTO.cardNumber,
        CheckoutEncryptorField.expiryMonth =>
          CheckoutEncryptorFieldDTO.expiryMonth,
        CheckoutEncryptorField.expiryYear =>
          CheckoutEncryptorFieldDTO.expiryYear,
        CheckoutEncryptorField.securityCode =>
          CheckoutEncryptorFieldDTO.securityCode,
        CheckoutEncryptorField.kcpPassword =>
          CheckoutEncryptorFieldDTO.kcpPassword,
        CheckoutEncryptorField.bankAccountNumber =>
          CheckoutEncryptorFieldDTO.bankAccountNumber,
        CheckoutEncryptorField.bankRoutingNumber =>
          CheckoutEncryptorFieldDTO.bankRoutingNumber,
      };
}

Map<String, dynamic> _decodeObject(String json, String name) {
  final decoded = jsonDecode(json);
  if (decoded is! Map) {
    throw FormatException('$name must be a JSON object.');
  }
  return Map<String, dynamic>.from(decoded);
}

/// Country codes are trimmed and uppercased before they are sent to the native SDKs.
String _normalizeCountryCode(String code) => code.trim().toUpperCase();

List<String> _normalizeCountryCodes(Iterable<String> codes) =>
    codes.map(_normalizeCountryCode).toList();

List<String>? _normalizeNullableCountryCodes(List<String>? codes) =>
    codes == null ? null : _normalizeCountryCodes(codes);

String _requireText(String value, String name) {
  if (value.isEmpty) {
    throw FormatException('$name must not be empty.');
  }
  return value;
}

String? _joinNonEmpty(String? first, String? second) {
  final values = [first, second]
      .whereType<String>()
      .where((value) => value.isNotEmpty)
      .toList();
  return values.isEmpty ? null : values.join(' ');
}
