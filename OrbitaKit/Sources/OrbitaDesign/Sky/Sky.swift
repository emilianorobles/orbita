/// Fase que pinta el cielo. El cielo es información, no decoración (D-019).
public enum SkyPhase: Sendable, Hashable {
    /// Ayunando; `progress` de 0 a 1 entibia la fila de abajo hacia el amanecer.
    case fasting(progress: Double)
    /// Ventana de comida abierta.
    case window

    /// ¿Es el cielo de día?
    public var isDay: Bool { self == .window }
}

/// Colores del cielo: malla de 3×3, por filas de arriba abajo y de izquierda a
/// derecha (brief I.2, "Cielo").
public enum SkyPalette {
    /// Los 9 colores de la malla para una fase y apariencia.
    public static func colors(for phase: SkyPhase, appearance: Appearance) -> [RGB] {
        switch phase {
        case .window:
            let rows = appearance == .light ? windowLight : windowDark
            return rows.flatMap { $0 }
        case .fasting(let progress):
            let rows = appearance == .light ? fastingLight : fastingDark
            let bottom = zip(rows.middle, rows.dawn).map { $0.mixed(with: $1, amount: progress) }
            return rows.top + rows.middle + bottom
        }
    }

    /// Altura de la fila de en medio de la malla (0 arriba, 1 abajo). Donde el
    /// horizonte es claro, el azul baja más antes de aclararse, para que el
    /// texto que va debajo del dial no quede sobre el horizonte. Solo la noche
    /// en oscuro sigue pareja: ahí el texto ya se lee (D-081).
    public static func middleRow(for phase: SkyPhase, appearance: Appearance) -> Double {
        phase.isDay || appearance == .light ? 0.64 : 0.5
    }

    /// Cuánto se estira el cielo hacia abajo para sacar el horizonte de la
    /// pantalla: con la fila de en medio al 64 %, 1.6 la deja justo en el borde.
    public static let loweredHorizonScale: Double = 1.6

    struct FastingRows {
        let top: [RGB]
        let middle: [RGB]
        /// Fila de abajo al 100 % del ayuno; al 0 % es igual a `middle`.
        let dawn: [RGB]
    }

    static let fastingDark = FastingRows(
        top: [RGB(0x070A1E), RGB(0x0C1030), RGB(0x161A48)],
        middle: [RGB(0x141A45), RGB(0x241F5E), RGB(0x2B2370)],
        dawn: [RGB(0x5A3570), RGB(0xB8655E), RGB(0xE8A062)]
    )
    static let fastingLight = FastingRows(
        top: [RGB(0x1E2A6B), RGB(0x2B3384), RGB(0x3C3F9E)],
        middle: [RGB(0x3C3F9E), RGB(0x5A4CB8), RGB(0x6E5BC7)],
        dawn: [RGB(0xC97FA0), RGB(0xF2A08A), RGB(0xFFC48A)]
    )
    static let windowDark: [[RGB]] = [
        [RGB(0x0E2445), RGB(0x123058), RGB(0x1A3D6E)],
        [RGB(0x1D4E86), RGB(0x2A5F98), RGB(0x3A6FA6)],
        [RGB(0x6E6A7A), RGB(0xB5875A), RGB(0xD99A55)],
    ]
    /// Azul profundo: el blanco pasa 4.5:1 en las dos filas de arriba (D-081).
    static let windowLight: [[RGB]] = [
        [RGB(0x174F9C), RGB(0x1C5CB0), RGB(0x2468BE)],
        [RGB(0x1F5FB4), RGB(0x2565BA), RGB(0x2D6DC0)],
        [RGB(0xBFDDF5), RGB(0xFFE3B0), RGB(0xFFD08A)],
    ]
}
