/// Colores del mar de Respira (D-083): índigos del cielo de noche, más oscuros
/// hacia el fondo para que el texto blanco se lea encima.
enum SeaPalette {
    /// Las tres olas, de atrás hacia adelante.
    static func waves(_ appearance: Appearance) -> [RGB] {
        appearance == .dark
            ? [RGB(0x4A46A8), RGB(0x2C2B7C), RGB(0x15184C)]
            : [RGB(0x7D74DC), RGB(0x5650BC), RGB(0x383A98)]
    }

    static func deep(_ appearance: Appearance) -> RGB {
        appearance == .dark ? RGB(0x0A0D2C) : RGB(0x25297A)
    }

    /// Luz en la cresta de cada ola.
    static let crest = RGB(0xC9C8FF)
}
