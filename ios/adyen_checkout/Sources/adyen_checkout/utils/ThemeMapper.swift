import AdyenUI
import UIKit

extension CheckoutThemeDTO {
    func toNativeTheme() -> CheckoutTheme {
        CheckoutTheme(colors: CheckoutColors(
            background: nativeColor(\.background, \.background),
            container: nativeColor(\.container, \.container),
            containerOutline: nativeColor(\.containerOutline, \.containerOutline),
            primary: nativeColor(\.primary, \.primary),
            textOnPrimary: nativeColor(\.textOnPrimary, \.textOnPrimary),
            highlight: nativeColor(\.highlight, \.highlight),
            destructive: nativeColor(\.destructive, \.destructive),
            textOnDestructive: nativeColor(\.textOnDestructive, \.textOnDestructive),
            disabled: nativeColor(\.disabled, \.disabled),
            textOnDisabled: nativeColor(\.textOnDisabled, \.textOnDisabled),
            separator: nativeColor(\.separator, \.separator),
            text: nativeColor(\.text, \.text),
            textSecondary: nativeColor(\.textSecondary, \.textSecondary)
        ))
    }

    /// Returns `nil` when neither side sets the color, so the native default applies.
    /// Without `darkColors` the light value is used in both modes. With `darkColors`, a side that
    /// does not set the color falls back to the native default for that appearance.
    private func nativeColor(
        _ dtoKey: KeyPath<CheckoutColorsDTO, Int64?>,
        _ defaultKey: KeyPath<CheckoutColors, UIColor>
    ) -> UIColor? {
        let light = colors[keyPath: dtoKey]
        guard let darkColors else {
            return light.map(UIColor.argb)
        }
        let dark = darkColors[keyPath: dtoKey]
        guard light != nil || dark != nil else { return nil }
        let defaultColor = CheckoutColors.default[keyPath: defaultKey]
        let lightColor = light.map(UIColor.argb)
            ?? defaultColor.resolvedColor(with: UITraitCollection(userInterfaceStyle: .light))
        let darkColor = dark.map(UIColor.argb)
            ?? defaultColor.resolvedColor(with: UITraitCollection(userInterfaceStyle: .dark))
        return UIColor { traitCollection in
            traitCollection.userInterfaceStyle == .dark ? darkColor : lightColor
        }
    }
}

private extension UIColor {
    static func argb(_ value: Int64) -> UIColor {
        UIColor(
            red: CGFloat((value >> 16) & 0xFF) / 255,
            green: CGFloat((value >> 8) & 0xFF) / 255,
            blue: CGFloat(value & 0xFF) / 255,
            alpha: CGFloat((value >> 24) & 0xFF) / 255
        )
    }
}
