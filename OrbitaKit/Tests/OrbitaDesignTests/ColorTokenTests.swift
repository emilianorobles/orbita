import Testing
@testable import OrbitaDesign

@Suite("RGB")
struct RGBTests {
    @Test("Se escribe en hexadecimal")
    func description() {
        #expect(RGB(0x4B4FCF).description == "#4B4FCF")
        #expect(RGB(0x00000A).description == "#00000A")
    }

    @Test("Luminancia de blanco y negro")
    func luminance() {
        #expect(RGB(0xFFFFFF).relativeLuminance == 1)
        #expect(RGB(0x000000).relativeLuminance == 0)
    }

    @Test("Contraste máximo es 21 y es simétrico")
    func contrast() {
        let black = RGB(0x000000), white = RGB(0xFFFFFF)
        #expect(abs(black.contrast(with: white) - 21) < 0.0001)
        #expect(black.contrast(with: white) == white.contrast(with: black))
    }

    @Test("Mezcla en los extremos, a la mitad y recortada")
    func mixed() {
        let a = RGB(0x000000), b = RGB(0xFF8000)
        #expect(a.mixed(with: b, amount: 0) == a)
        #expect(a.mixed(with: b, amount: 1) == b)
        #expect(a.mixed(with: b, amount: 0.5) == RGB(0x804000))
        #expect(a.mixed(with: b, amount: -1) == a)
        #expect(a.mixed(with: b, amount: 2) == b)
    }
}

@Suite("Paleta")
struct PaletteTests {
    @Test("Cada token tiene nombre único")
    func uniqueNames() {
        let names = ColorToken.all.map(\.name)
        #expect(Set(names).count == names.count)
    }

    @Test("Comida y ventana son el mismo color (brief I.2)")
    func foodIsWindow() {
        #expect(ColorToken.food == ColorToken.window)
    }

    /// Texto normal pide 4.5:1 (WCAG AA). Estas combinaciones son las que usa la app.
    @Test("El texto cumple 4.5:1 sobre sus fondos", arguments: Appearance.allCases)
    func textContrast(appearance: Appearance) {
        let pairs: [(ColorToken, ColorToken)] = [
            (.ink, .background), (.ink, .surface), (.ink, .surfaceRaised),
            (.inkSecondary, .background), (.inkSecondary, .surface),
            (.fast, .background), (.fast, .surface),
        ]
        for (text, background) in pairs {
            let ratio = text.value(in: appearance).contrast(with: background.value(in: appearance))
            #expect(ratio >= 4.5, "\(text.name) sobre \(background.name) en \(appearance): \(ratio)")
        }
    }

    /// El botón principal se lee en ambos modos, sobre el color y su degradado.
    @Test("onFast sobre fast cumple 4.5:1", arguments: Appearance.allCases)
    func onFastContrast(appearance: Appearance) {
        let ratio = ColorToken.onFast.value(in: appearance).contrast(with: ColorToken.fast.value(in: appearance))
        #expect(ratio >= 4.5, "\(appearance): \(ratio)")
    }

    /// En oscuro los acentos pueden ser texto; en claro no (D-055).
    @Test("En oscuro los acentos cumplen 4.5:1 sobre surface")
    func darkAccentsAsText() {
        for token in [ColorToken.window, .water, .move, .good] {
            let ratio = token.dark.contrast(with: ColorToken.surface.dark)
            #expect(ratio >= 4.5, "\(token.name): \(ratio)")
        }
    }

    /// Registro de la excepción conocida: si alguien cambia la paleta y ya pasa,
    /// esta prueba avisa para quitar la regla del Aviso.
    @Test("inkSecondary sobre surfaceRaised en claro queda bajo 4.5:1")
    func knownException() {
        let ratio = ColorToken.inkSecondary.light.contrast(with: ColorToken.surfaceRaised.light)
        #expect(ratio < 4.5)
    }
}

@Suite("Resplandores")
struct GlowTests {
    @Test("Increase Contrast baja la opacidad a la mitad y conserva el radio")
    func increasedContrast() {
        let adjusted = Glow.arc.adjusted(increasedContrast: true)
        #expect(adjusted.radius == Glow.arc.radius)
        #expect(adjusted.opacity == Glow.arc.opacity * 0.5)
        #expect(Glow.arc.adjusted(increasedContrast: false) == Glow.arc)
    }

    /// Con tolerancia: en punto flotante 0.7 + 0.1 da 0.7999999999999999.
    @Test("glow.star va de radio 4 al 70 % a radio 6 al 80 %")
    func star() {
        let oldest = Glow.star(brightness: 0), newest = Glow.star(brightness: 1)
        #expect(abs(oldest.radius - 4) < 1e-9 && abs(oldest.opacity - 0.7) < 1e-9)
        #expect(abs(newest.radius - 6) < 1e-9 && abs(newest.opacity - 0.8) < 1e-9)
        #expect(Glow.star(brightness: 5) == newest)
    }
}
