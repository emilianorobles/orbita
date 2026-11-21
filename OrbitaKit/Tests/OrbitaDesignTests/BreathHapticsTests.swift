import Testing
@testable import OrbitaDesign

@Suite("Háptica de la respiración")
struct BreathHapticsTests {
    let curves = BreathHaptics.curves

    @Test("Tres fases seguidas: 0, 4 y 8 s, y cada curva dura su fase")
    func timing() {
        #expect(curves.map(\.phase) == [.inhale, .hold, .exhale])
        #expect(curves.map(\.start) == [0, 4, 8])
        for curve in curves {
            #expect(curve.points.first?.time == 0)
            #expect(curve.points.last?.time == curve.phase.duration)
        }
    }

    @Test("Sin saltos: cada fase empieza donde terminó la anterior y el ciclo se cierra")
    func continuity() {
        for (previous, next) in zip(curves, curves.dropFirst()) {
            #expect(previous.points.last?.intensity == next.points.first?.intensity)
        }
        #expect(curves.last?.points.last?.intensity == curves.first?.points.first?.intensity)
    }

    @Test("Sube al inhalar, baja apenas al sostener y baja al exhalar")
    func shape() {
        let values = curves.map { $0.points.map(\.intensity) }
        #expect(zip(values[0], values[0].dropFirst()).allSatisfy { $0 <= $1 })
        #expect(zip(values[2], values[2].dropFirst()).allSatisfy { $0 >= $1 })
        #expect(values[0].last == BreathHaptics.high)
        #expect(values[1].last == BreathHaptics.holdEnd)
        #expect(values[2].last == BreathHaptics.low)
        #expect(values.joined().allSatisfy { $0 >= 0 && $0 <= 1 })
    }

    @Test("Entrada y salida suaves: los primeros y últimos pasos son los más chicos")
    func easing() {
        let inhale = curves[0].points.map(\.intensity)
        let steps = zip(inhale, inhale.dropFirst()).map { $1 - $0 }
        #expect(steps.first! < steps[steps.count / 2])
        #expect(steps.last! < steps[steps.count / 2])
    }
}
