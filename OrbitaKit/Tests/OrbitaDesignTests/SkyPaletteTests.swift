import Testing
@testable import OrbitaDesign

@Suite("Cielo")
struct SkyPaletteTests {
    static let cases: [(SkyPhase, Appearance)] = Appearance.allCases.flatMap { appearance in
        [SkyPhase.fasting(progress: 0), .fasting(progress: 0.5), .fasting(progress: 1), .window].map { ($0, appearance) }
    }

    @Test("Siempre da 9 colores (malla de 3×3)", arguments: cases)
    func nineColors(phase: SkyPhase, appearance: Appearance) {
        #expect(SkyPalette.colors(for: phase, appearance: appearance).count == 9)
    }

    @Test("Al empezar el ayuno, la fila de abajo es igual a la del medio", arguments: Appearance.allCases)
    func fastingStart(appearance: Appearance) {
        let c = SkyPalette.colors(for: .fasting(progress: 0), appearance: appearance)
        #expect(Array(c[6...8]) == Array(c[3...5]))
    }

    @Test("Al terminar el ayuno, la fila de abajo es el amanecer del brief")
    func fastingEnd() {
        let dark = SkyPalette.colors(for: .fasting(progress: 1), appearance: .dark)
        #expect(Array(dark[6...8]) == [RGB(0x5A3570), RGB(0xB8655E), RGB(0xE8A062)])
        let light = SkyPalette.colors(for: .fasting(progress: 1), appearance: .light)
        #expect(Array(light[6...8]) == [RGB(0xC97FA0), RGB(0xF2A08A), RGB(0xFFC48A)])
    }

    @Test("El progreso fuera de 0...1 se recorta")
    func clamped() {
        #expect(SkyPalette.colors(for: .fasting(progress: -0.3), appearance: .dark)
            == SkyPalette.colors(for: .fasting(progress: 0), appearance: .dark))
        #expect(SkyPalette.colors(for: .fasting(progress: 1.7), appearance: .dark)
            == SkyPalette.colors(for: .fasting(progress: 1), appearance: .dark))
    }

    @Test("Las filas de arriba no cambian con el progreso", arguments: Appearance.allCases)
    func topRowsFixed(appearance: Appearance) {
        let a = SkyPalette.colors(for: .fasting(progress: 0), appearance: appearance)
        let b = SkyPalette.colors(for: .fasting(progress: 0.8), appearance: appearance)
        #expect(Array(a[0...5]) == Array(b[0...5]))
    }

    @Test("La ventana empieza con el azul del brief")
    func windowColors() {
        #expect(SkyPalette.colors(for: .window, appearance: .light).first == RGB(0x1F6CC8))
        #expect(SkyPalette.colors(for: .window, appearance: .dark).first == RGB(0x0E2445))
    }
}
