package com.adyen.checkout.flutter.utils

import com.adyen.checkout.flutter.generated.CheckoutColorsDTO
import com.adyen.checkout.flutter.generated.CheckoutThemeDTO
import com.adyen.checkout.ui.theme.CheckoutColor
import com.adyen.checkout.ui.theme.CheckoutColors
import com.adyen.checkout.ui.theme.CheckoutTheme
import org.junit.jupiter.api.Assertions.assertEquals
import org.junit.jupiter.api.Test

internal class ThemeMapperTest {
    @Test
    fun `when light mode is used then light colors are overridden by colors`() {
        val theme =
            CheckoutThemeDTO(colors = CheckoutColorsDTO(primary = 0xFF112233L)).toNativeTheme(isDarkMode = false)

        assertEquals(CheckoutColor(0xFF112233L), theme.colors.primary)
        assertEquals(CheckoutColors.light().background, theme.colors.background)
    }

    @Test
    fun `when dark mode is used with dark colors then dark colors are overridden by dark colors`() {
        val theme =
            CheckoutThemeDTO(
                colors = CheckoutColorsDTO(primary = 0xFF112233L),
                darkColors = CheckoutColorsDTO(primary = 0xFF445566L),
            ).toNativeTheme(isDarkMode = true)

        assertEquals(CheckoutColor(0xFF445566L), theme.colors.primary)
        assertEquals(CheckoutColors.dark().background, theme.colors.background)
    }

    @Test
    fun `when dark mode is used without dark colors then light colors are used`() {
        val theme =
            CheckoutThemeDTO(colors = CheckoutColorsDTO(primary = 0xFF112233L)).toNativeTheme(isDarkMode = true)

        assertEquals(CheckoutColor(0xFF112233L), theme.colors.primary)
        assertEquals(CheckoutColors.light().background, theme.colors.background)
    }

    @Test
    fun `when light mode is used with dark colors then dark colors are ignored`() {
        val theme =
            CheckoutThemeDTO(
                colors = CheckoutColorsDTO(),
                darkColors = CheckoutColorsDTO(primary = 0xFF445566L),
            ).toNativeTheme(isDarkMode = false)

        assertEquals(CheckoutColors.light(), theme.colors)
    }

    @Test
    fun `when colors are null then native defaults are kept`() {
        val theme = CheckoutThemeDTO(colors = CheckoutColorsDTO()).toNativeTheme(isDarkMode = false)

        assertEquals(CheckoutTheme(colors = CheckoutColors.light()), theme)
    }

    @Test
    fun `when dark colors are null in dark mode then native dark defaults are kept`() {
        val theme =
            CheckoutThemeDTO(
                colors = CheckoutColorsDTO(),
                darkColors = CheckoutColorsDTO(text = 0xFFABCDEFL),
            ).toNativeTheme(isDarkMode = true)

        assertEquals(CheckoutColor(0xFFABCDEFL), theme.colors.text)
        assertEquals(CheckoutColors.dark().background, theme.colors.background)
    }

    @Test
    fun `when color is sent as a signed long then it is mapped to an unsigned argb value`() {
        val theme = CheckoutThemeDTO(colors = CheckoutColorsDTO(text = -16777216L)).toNativeTheme(isDarkMode = false)

        assertEquals(CheckoutColor(0xFF000000L), theme.colors.text)
    }

    @Test
    fun `when color is sent as an unsigned long then it is kept as is`() {
        val theme = CheckoutThemeDTO(colors = CheckoutColorsDTO(text = 0xFF000000L)).toNativeTheme(isDarkMode = false)

        assertEquals(CheckoutColor(0xFF000000L), theme.colors.text)
    }
}
