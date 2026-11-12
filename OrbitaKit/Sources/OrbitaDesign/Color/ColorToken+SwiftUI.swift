import SwiftUI
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

extension RGB {
    /// Color constante en sRGB.
    public var color: Color {
        Color(.sRGB, red: red, green: green, blue: blue, opacity: 1)
    }
}

extension ColorToken {
    /// Color de SwiftUI que cambia solo entre claro y oscuro.
    ///
    /// - iOS: `UIColor(dynamicProvider:)` (iOS 13) [Docs Apple].
    /// - macOS (solo para `swift test` y previews): `NSColor(name:dynamicProvider:)`.
    /// - watchOS: siempre oscuro, y `UIColor(dynamicProvider:)` no existe ahí
    ///   [Docs Apple], así que usa el valor oscuro.
    public var color: Color {
        #if os(watchOS)
        dark.color
        #elseif canImport(UIKit)
        let light = light, dark = dark
        return Color(uiColor: UIColor { traits in
            let rgb = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: rgb.red, green: rgb.green, blue: rgb.blue, alpha: 1)
        })
        #else
        let light = light, dark = dark
        return Color(nsColor: NSColor(name: nil) { appearance in
            let isDark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            let rgb = isDark ? dark : light
            return NSColor(srgbRed: rgb.red, green: rgb.green, blue: rgb.blue, alpha: 1)
        })
        #endif
    }

    /// Relleno con degradado del mismo color (`fill.gradient`): unos tonos más
    /// oscuro abajo. Para barras, planetas, medallas y el botón principal.
    public var gradient: AnyGradient { color.gradient }
}

extension ShapeStyle where Self == Color {
    /// Atajo para usar un token: `.foregroundStyle(.orbita(.ink))`.
    public static func orbita(_ token: ColorToken) -> Color { token.color }
}

extension ShapeStyle where Self == AnyGradient {
    /// `fill.gradient`: `.fill(.orbitaGradient(.water))`. Nunca color plano.
    public static func orbitaGradient(_ token: ColorToken) -> AnyGradient { token.gradient }
}
