import CoreGraphics
@testable import OrbitaDesign
import Testing

@Suite("Horizonte del encabezado")
struct SkyHorizonTests {
    @Test("El texto queda entero sobre el azul y el panel, sobre lo cálido")
    func rows() {
        let horizon = SkyHorizon(textBottom: 300)
        #expect(horizon.start == 300)
        #expect(horizon.end == 300 + OrbitaSpace.dawn + OrbitaSpace.floorRadius)
        #expect(horizon.rows(in: 1000) == [0, 0.3, Double(horizon.end / 1000), 1])
    }

    @Test("Con un encabezado más alto que la pantalla, las filas siguen en orden", arguments: [200.0, 800, 874, 1500])
    func ordered(textBottom: Double) {
        let horizon = SkyHorizon(textBottom: textBottom)
        let rows = horizon.rows(in: 874)
        #expect(rows == rows.sorted())
        #expect(Set(rows).count == 4)
        #expect(rows.last == 1)
        // La fila del texto cae donde termina el texto, en puntos.
        #expect(abs(rows[1] * horizon.drawnHeight(in: 874) - textBottom) < 0.001)
    }
}
