import Testing
@testable import OrbitaDesign

@Suite("Movimiento")
struct MotionTokenTests {
    @Test("Los valores coinciden con PLAN §9.1")
    func planValues() {
        #expect(MotionToken.tap.spec.full == .snappy(duration: 0.25))
        #expect(MotionToken.reveal.spec.full == .smooth(duration: 0.45))
        #expect(MotionToken.reveal.spec.reduced == .easeInOut(duration: 0.2))
        #expect(MotionToken.phase.spec.full == .easeInOut(duration: 1.5))
        #expect(MotionToken.phase.spec.reduced == .easeInOut(duration: 0.4))
        #expect(MotionToken.dialPreset.spec.full == .spring(duration: 0.35, bounce: 0.1))
        #expect(MotionToken.starBirth.spec.full == .spring(duration: 0.6, bounce: 0.3))
        #expect(MotionToken.celebrate.spec.full == .spring(duration: 2.2, bounce: 0.15))
        #expect(MotionToken.celebrate.spec.reduced == .easeInOut(duration: 0.4))
    }

    @Test("Con Reduce Motion: sin rebote y como máximo 0.4 s", arguments: MotionToken.allCases)
    func reducedIsCalm(token: MotionToken) {
        let reduced = token.spec.reduced
        #expect(reduced.bounce == 0, "\(token) rebota con Reduce Motion")
        #expect(reduced.duration <= 0.4, "\(token) dura \(reduced.duration) s con Reduce Motion")
        #expect(reduced.duration <= token.spec.full.duration)
    }

    @Test("Movimiento corto: nada pasa de 2.2 s", arguments: MotionToken.allCases)
    func short(token: MotionToken) {
        #expect(token.spec.full.duration > 0)
        #expect(token.spec.full.duration <= 2.2)
    }

    @Test("Los números y el dial cambian directo con Reduce Motion")
    func directChanges() {
        #expect(MotionToken.numeric.spec.reduced == .none)
        #expect(MotionToken.dialPreset.spec.reduced == .none)
    }

    @Test("stagger: 0.04 s por índice; 0 con Reduce Motion")
    func stagger() {
        #expect(MotionMetrics.staggerDelay(index: 0, reduceMotion: false) == 0)
        #expect(abs(MotionMetrics.staggerDelay(index: 5, reduceMotion: false) - 0.2) < 1e-9)
        #expect(MotionMetrics.staggerDelay(index: 5, reduceMotion: true) == 0)
        #expect(MotionMetrics.staggerDelay(index: -3, reduceMotion: false) == 0)
    }
}

@Suite("Respiración")
struct BreathCycleTests {
    @Test("Un ciclo dura 14 s: 4 inhala, 4 sostén, 6 exhala")
    func cycle() {
        #expect(BreathCycle.cycleDuration == 14)
        #expect(BreathCycle.Phase.allCases.map(\.duration) == [4, 4, 6])
    }

    @Test(
        "Fase y avance en cada momento",
        arguments: [
            (0.0, BreathCycle.Phase.inhale, 0.0),
            (2.0, .inhale, 0.5),
            (3.999, .inhale, 0.99975),
            (4.0, .hold, 0.0),
            (8.0, .exhale, 0.0),
            (11.0, .exhale, 0.5),
            (14.0, .inhale, 0.0),
            (30.0, .inhale, 0.5),
            (-5.0, .inhale, 0.0),
        ]
    )
    func phaseAt(elapsed: Double, phase: BreathCycle.Phase, progress: Double) {
        let result = BreathCycle.phase(at: elapsed)
        #expect(result.phase == phase)
        #expect(abs(result.progress - progress) < 1e-9)
    }

    @Test("Lunas completas")
    func completed() {
        #expect(BreathCycle.completedCycles(at: 13.9) == 0)
        #expect(BreathCycle.completedCycles(at: 14) == 1)
        #expect(BreathCycle.completedCycles(at: 28) == 2)
        #expect(BreathCycle.completedCycles(at: -1) == 0)
    }

    @Test("Con Reduce Motion la luna no se anima", arguments: BreathCycle.Phase.allCases)
    func reduced(phase: BreathCycle.Phase) {
        #expect(phase.curve(reduceMotion: true) == .none)
        #expect(phase.curve(reduceMotion: false) == .easeInOut(duration: phase.duration))
    }
}

@Suite("Háptica")
struct HapticTokenTests {
    @Test("iPhone: tabla de PLAN §9.2")
    func phone() {
        let p = HapticPlatform.phone
        #expect(HapticToken.dialStep.pattern(on: p) == .selection)
        #expect(HapticToken.logged.pattern(on: p) == .impactSoft)
        #expect(HapticToken.goalReached.pattern(on: p) == .success)
        #expect(HapticToken.phaseStart.pattern(on: p) == nil)
        #expect(HapticToken.phaseEnd.pattern(on: p) == nil)
        #expect(HapticToken.breathInhale.pattern(on: p) == .impactSoft)
        #expect(HapticToken.breathExhale.pattern(on: p) == .impactSoft)
        #expect(HapticToken.levelUp.pattern(on: p) == .success)
        #expect(HapticToken.error.pattern(on: p) == .error)
    }

    @Test("Watch: tabla de PLAN §9.2 con sensoryFeedback (D-056)")
    func watch() {
        let w = HapticPlatform.watch
        #expect(HapticToken.dialStep.pattern(on: w) == .selection)
        #expect(HapticToken.logged.pattern(on: w) == .selection)
        #expect(HapticToken.goalReached.pattern(on: w) == .increase)
        #expect(HapticToken.phaseStart.pattern(on: w) == .start)
        #expect(HapticToken.phaseEnd.pattern(on: w) == .stop)
        #expect(HapticToken.breathInhale.pattern(on: w) == .increase)
        #expect(HapticToken.breathExhale.pattern(on: w) == .decrease)
        #expect(HapticToken.levelUp.pattern(on: w) == .success)
        #expect(HapticToken.error.pattern(on: w) == .error)
    }

    @Test("En el watch todo vibra (no hay aviso del sistema que lo sustituya)", arguments: HapticToken.allCases)
    func watchAlwaysVibrates(token: HapticToken) {
        #expect(token.pattern(on: .watch) != nil)
    }

    @Test("La háptica arranca encendida")
    func defaultOn() {
        #expect(HapticsPreference.defaultValue)
    }
}
