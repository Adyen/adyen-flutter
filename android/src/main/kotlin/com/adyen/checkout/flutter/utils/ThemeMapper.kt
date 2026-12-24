package com.adyen.checkout.flutter.utils

import com.adyen.checkout.flutter.generated.CheckoutColorsDTO
import com.adyen.checkout.flutter.generated.CheckoutThemeDTO
import com.adyen.checkout.ui.theme.CheckoutColor
import com.adyen.checkout.ui.theme.CheckoutColors
import com.adyen.checkout.ui.theme.CheckoutTheme

private const val UNSIGNED_INT_MASK = 0xFFFFFFFFL

internal fun CheckoutThemeDTO.toNativeTheme(isDarkMode: Boolean): CheckoutTheme {
    val darkOverrides = darkColors
    return if (isDarkMode && darkOverrides != null) {
        CheckoutTheme(colors = CheckoutColors.dark().withOverrides(darkOverrides))
    } else {
        CheckoutTheme(colors = CheckoutColors.light().withOverrides(colors))
    }
}

private fun CheckoutColors.withOverrides(overrides: CheckoutColorsDTO): CheckoutColors =
    copy(
        background = overrides.background.toCheckoutColorOr(background),
        container = overrides.container.toCheckoutColorOr(container),
        containerOutline = overrides.containerOutline.toCheckoutColorOr(containerOutline),
        primary = overrides.primary.toCheckoutColorOr(primary),
        textOnPrimary = overrides.textOnPrimary.toCheckoutColorOr(textOnPrimary),
        highlight = overrides.highlight.toCheckoutColorOr(highlight),
        destructive = overrides.destructive.toCheckoutColorOr(destructive),
        textOnDestructive = overrides.textOnDestructive.toCheckoutColorOr(textOnDestructive),
        disabled = overrides.disabled.toCheckoutColorOr(disabled),
        textOnDisabled = overrides.textOnDisabled.toCheckoutColorOr(textOnDisabled),
        separator = overrides.separator.toCheckoutColorOr(separator),
        text = overrides.text.toCheckoutColorOr(text),
        textSecondary = overrides.textSecondary.toCheckoutColorOr(textSecondary),
    )

private fun Long?.toCheckoutColorOr(default: CheckoutColor): CheckoutColor =
    this?.let { CheckoutColor(it and UNSIGNED_INT_MASK) } ?: default
