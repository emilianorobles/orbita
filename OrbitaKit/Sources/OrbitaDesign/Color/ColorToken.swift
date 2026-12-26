/// Apariencia del sistema, sin depender de SwiftUI.
public enum Appearance: Sendable, CaseIterable {
    case light, dark
}

/// Color con nombre y su valor en claro y en oscuro (brief I.2).
public struct ColorToken: Sendable, Hashable, Identifiable {
    public let name: String
    public let light: RGB
    public let dark: RGB

    public var id: String { name }

    public init(_ name: String, light: UInt32, dark: UInt32) {
        self.name = name
        self.light = RGB(light)
        self.dark = RGB(dark)
    }

    /// Mismo valor en claro y oscuro.
    public init(_ name: String, both: UInt32) {
        self.init(name, light: both, dark: both)
    }

    /// Para dibujar sobre el cielo, que es oscuro también en modo claro:
    /// siempre el valor brillante, el de oscuro (D-081).
    public var onSky: ColorToken {
        ColorToken("\(name)OnSky", both: dark.hex)
    }

    public func value(in appearance: Appearance) -> RGB {
        appearance == .light ? light : dark
    }
}

// MARK: - Paleta de Órbita (brief I.2, tabla "Color")

extension ColorToken {
    /// Panel inferior ("suelo") de cada pantalla.
    public static let background = ColorToken("background", light: 0xF3F4F9, dark: 0x0B0D1A)
    /// Tarjetas.
    public static let surface = ColorToken("surface", light: 0xFFFFFF, dark: 0x151831)
    /// Pistas de barras, fondos de íconos y el componente Aviso.
    public static let surfaceRaised = ColorToken("surfaceRaised", light: 0xE7E9F3, dark: 0x1E2240)
    /// Texto principal.
    public static let ink = ColorToken("ink", light: 0x10132B, dark: 0xF3F2FA)
    /// Texto secundario y etiquetas. No va sobre `surfaceRaised` en claro (4.45:1).
    public static let inkSecondary = ColorToken("inkSecondary", light: 0x646985, dark: 0x9095B4)
    /// Borde de tarjetas, 1 pt.
    public static let hairline = ColorToken("hairline", light: 0xDCDFEC, dark: 0x252A4A)

    /// Ayuno, XP y acción principal.
    public static let fast = ColorToken("fast", light: 0x4B4FCF, dark: 0x8F94FF)
    /// Texto e íconos sobre un relleno `fast` (botón principal). En oscuro
    /// `fast` es claro y el blanco no se lee (2.6:1), por eso cambia (D-057).
    public static let onFast = ColorToken("onFast", light: 0xFFFFFF, dark: 0x0B0D1A)
    /// Extremo claro del degradado del arco de ayuno.
    public static let fastGlow = ColorToken("fastGlow", light: 0x8C7CF5, dark: 0xC3B8FF)
    /// Ventana de comida y todo lo de comer (mismo color, mismo significado).
    public static let window = ColorToken("window", light: 0xE59A2F, dark: 0xFFC46B)
    /// Agua.
    public static let water = ColorToken("water", light: 0x2A86D1, dark: 0x6CC8FF)
    /// Movimiento y ejercicio; también "sin déficit".
    public static let move = ColorToken("move", light: 0xE0613F, dark: 0xFF8A65)
    /// Déficit logrado y metas cumplidas.
    public static let good = ColorToken("good", light: 0x2E9C78, dark: 0x5FD3A6)

    /// Sol (hora actual) y estrellas de racha.
    public static let sun = ColorToken("sun", both: 0xFFD27A)
    /// Extremo claro del degradado dorado de estrellas y luna (`glow.star`).
    public static let starLight = ColorToken("starLight", both: 0xFFE8B0)
    /// Extremo profundo del degradado dorado (`glow.star`).
    public static let starDeep = ColorToken("starDeep", both: 0xFFC860)
    /// Tinte del vidrio sobre el cielo (`glass.control`), se usa al 45 %.
    public static let glassTint = ColorToken("glassTint", both: 0x3D3D9E)

    /// Comida: es el mismo token que `window` a propósito.
    public static var food: ColorToken { .window }

    /// Todos los tokens, en el orden del brief (catálogo y pruebas).
    public static let all: [ColorToken] = [
        .background, .surface, .surfaceRaised, .ink, .inkSecondary, .hairline,
        .fast, .onFast, .fastGlow, .window, .water, .move, .good,
        .sun, .starLight, .starDeep, .glassTint,
    ]
}
