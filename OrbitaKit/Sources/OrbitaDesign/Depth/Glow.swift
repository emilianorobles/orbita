/// Resplandor: una sombra del mismo color que el elemento (brief I.2,
/// "Profundidad y luz"). Con Increase Contrast baja a la mitad (D-055).
public struct GlowSpec: Sendable, Hashable {
    public let radius: Double
    public let opacity: Double

    public init(radius: Double, opacity: Double) {
        self.radius = radius
        self.opacity = opacity
    }

    /// Versión para Increase Contrast: misma forma, la mitad de opacidad.
    public func adjusted(increasedContrast: Bool) -> GlowSpec {
        increasedContrast ? GlowSpec(radius: radius, opacity: opacity * Glow.increasedContrastFactor) : self
    }
}

/// Tokens de resplandor (`glow.*`).
public enum Glow {
    /// `glow.arc`: arco de ayuno, radio 10 al 55 %.
    public static let arc = GlowSpec(radius: 10, opacity: 0.55)
    /// `glow.arc` en el editor de horarios: radio 10 al 45 %.
    public static let arcEditor = GlowSpec(radius: 10, opacity: 0.45)
    /// `glow.sun`: halo dorado del sol, radio 9 al 90 %.
    public static let sun = GlowSpec(radius: 9, opacity: 0.9)
    /// `glow.window`: línea de la ventana, radio 10 al 60 %.
    public static let window = GlowSpec(radius: 10, opacity: 0.6)
    /// Sin resplandor: widgets teñidos o "vibrant", donde iOS pinta todo de
    /// un color y la sombra solo ensucia (D-075).
    public static let none = GlowSpec(radius: 0, opacity: 0)

    /// `glow.star`: radio 4 a 6 y opacidad 70 a 80 %. Las estrellas recientes
    /// brillan más: `brightness` 0 es la más vieja, 1 la de anoche.
    public static func star(brightness: Double) -> GlowSpec {
        let b = min(max(brightness, 0), 1)
        return GlowSpec(radius: 4 + 2 * b, opacity: 0.7 + 0.1 * b)
    }

    /// `glow.moon`: la luna de la respiración. Crece con lo iluminado y llega
    /// al máximo al sostener (brief I.4).
    public static func moon(brightness: Double) -> GlowSpec {
        let b = min(max(brightness, 0), 1)
        return GlowSpec(radius: 8 + 22 * b, opacity: 0.25 + 0.45 * b)
    }

    /// Cuánto queda un resplandor con Increase Contrast (D-055).
    public static let increasedContrastFactor = 0.5
}

/// Medidas del dial que acompañan a `glow.arc` y `glow.sun`.
public enum ArcMetrics {
    /// Grosor del arco de ayuno.
    public static let thickness: Double = 22
    /// Grosor en el dial compacto (widgets).
    public static let compactThickness: Double = 14
    /// Grosor del aro del dial mini (Live Activity e isla) respecto a su
    /// lado: 6 pt en el de 48 pt de la maqueta.
    public static let miniThicknessRatio: Double = 0.125
    /// Lo que falta del ayuno: banda blanca sobre el cielo (D-081).
    public static let pendingOpacity: Double = 0.26
    /// Con Increase Contrast la banda llega a 3:1 también en claro.
    public static let pendingOpacityIncreasedContrast: Double = 0.45
    /// Lo que falta de la ventana: la línea ámbar, más tenue que la llena.
    public static let windowPendingOpacity: Double = 0.6
    /// Diámetro del sol respecto al grosor del arco.
    public static let sunDiameterRatio: Double = 0.78
    /// Borde blanco del sol.
    public static let sunBorderWidth: Double = 2
    public static let sunBorderOpacity: Double = 0.9
}

/// Texto e íconos sobre el cielo (`shadow.onSky` y opacidades).
public enum OnSky {
    /// `shadow.onSky`: negro al 12 %, radio 8, desplazamiento vertical 1.
    public static let shadowOpacity: Double = 0.12
    public static let shadowRadius: Double = 8
    public static let shadowY: Double = 1
    /// Texto secundario blanco sobre el cielo de noche en oscuro.
    public static let secondaryOpacity: Double = 0.75
    /// Con Increase Contrast (D-055).
    public static let secondaryOpacityIncreasedContrast: Double = 0.9
    /// Sobre un cielo más claro (de día, o en apariencia clara): blanco
    /// completo (D-081).
    public static let secondaryOpacityBrightSky: Double = 1

    /// La opacidad del texto secundario según el cielo que tiene detrás.
    public static func secondaryOpacity(on phase: SkyPhase?, appearance: Appearance, increasedContrast: Bool) -> Double {
        if phase?.isDay == true || appearance == .light { return secondaryOpacityBrightSky }
        return increasedContrast ? secondaryOpacityIncreasedContrast : secondaryOpacity
    }
    /// `glass.control` sobre el cielo: tinte índigo al 45 %.
    public static let glassTintOpacity: Double = 0.45
}
