import Testing
@testable import OrbitaDesign

@Suite("De la órbita de descanso al dial")
struct DialMorphTests {
    @Test("Al 0 es la órbita punteada y al 1 el dial completo")
    func ends() {
        let rest = DialMorph(progress: 0)
        #expect([rest.ring, rest.face, rest.fast, rest.window] == [0, 0, 0, 0])
        #expect(rest.ringWidth(thickness: 22) == DialMetrics.restDot)
        #expect(rest.ringDash(radius: 160) == DialMetrics.restDash(radius: 160))
        let full = DialMorph.complete
        #expect([full.ring, full.face, full.fast, full.window] == [1, 1, 1, 1])
        #expect(full.ringWidth(thickness: 22) == 22)
    }

    @Test("Nada retrocede y la vuelta siempre cierra pareja")
    func monotonic() {
        let step = DialMetrics.restDash(radius: 160).reduce(0, +)
        var last = DialMorph(progress: 0)
        for i in 1...100 {
            let next = DialMorph(progress: Double(i) / 100)
            #expect(next.ring >= last.ring && next.face >= last.face && next.fast >= last.fast && next.window >= last.window)
            #expect(abs(next.ringDash(radius: 160).reduce(0, +) - step) < 0.0001)
            last = next
        }
    }

    @Test("Los puntos ya son aro antes de que el arco cierre, y la ventana va al final")
    func order() {
        #expect(DialMorph.ringSpan.upperBound < DialMorph.fastSpan.upperBound)
        #expect(DialMorph.windowSpan.upperBound == 1)
        #expect(DialMorph(progress: 0.5).window == 0)
    }

    @Test("Fuera de rango se queda en los extremos")
    func clamped() {
        #expect(DialMorph(progress: -1) == DialMorph(progress: 0))
        #expect(DialMorph(progress: 2) == .complete)
    }
}
