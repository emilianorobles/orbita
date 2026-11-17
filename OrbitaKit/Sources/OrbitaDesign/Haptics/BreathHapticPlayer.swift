#if os(iOS)
import CoreHaptics
import Foundation

/// Toca la vibración de "Respira con la luna" con Core Haptics (#19, D-071).
/// Es la única parte de la app que no usa `sensoryFeedback` (PLAN §9.2):
/// `sensoryFeedback` solo da toques, no una vibración que sube y baja.
///
/// - Cada ciclo es un evento continuo de 14 s (el máximo es 30 s) con una
///   curva de intensidad por fase [Docs Apple: `CHHapticEvent`,
///   `CHHapticParameterCurve`, `hapticIntensityControl`].
/// - La vista llama `playCycle()` al empezar cada ciclo, así la vibración va
///   con la luna aunque algún ciclo se retrase.
/// - El motor se arranca al entrar y se detiene al salir. Si el sistema lo
///   reinicia o lo detiene, se vuelve a arrancar en el siguiente ciclo.
/// - Sin soporte de háptica o sin poder arrancar, `isAvailable` es `false` y
///   la vista usa los toques de `breathInhale` y `breathExhale` de respaldo.
@MainActor
public final class BreathHapticPlayer {
    private var engine: CHHapticEngine?
    private var player: (any CHHapticPatternPlayer)?
    private var needsStart = true

    /// `true` si este iPhone puede tocar la vibración continua.
    public private(set) var isAvailable = false

    public init() {}

    /// Prepara el motor. Llamar al entrar a la pantalla.
    public func prepare() {
        // [Docs Apple: `capabilitiesForHardware()`, `supportsHaptics`].
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }
        do {
            let engine = try CHHapticEngine()
            engine.playsHapticsOnly = true
            // La pantalla dura unos minutos y se detiene al salir: no hace
            // falta que el sistema lo apague solo.
            engine.isAutoShutdownEnabled = false
            engine.resetHandler = { [weak self] in
                Task { @MainActor in self?.needsStart = true }
            }
            engine.stoppedHandler = { [weak self] _ in
                Task { @MainActor in self?.needsStart = true }
            }
            self.engine = engine
            player = try engine.makePlayer(with: Self.pattern())
            try start()
            isAvailable = true
        } catch {
            isAvailable = false
        }
    }

    /// Toca un ciclo completo desde el principio.
    public func playCycle() {
        guard isAvailable, let engine else { return }
        do {
            try start()
            // Un patrón nuevo cada ciclo: si el motor se reinició, el
            // reproductor anterior ya no sirve.
            let player = try engine.makePlayer(with: Self.pattern())
            try self.player?.stop(atTime: CHHapticTimeImmediate)
            try player.start(atTime: CHHapticTimeImmediate)
            self.player = player
        } catch {
            needsStart = true
        }
    }

    /// Detiene la vibración y el motor. Llamar al salir de la pantalla.
    public func stop() {
        try? player?.stop(atTime: CHHapticTimeImmediate)
        player = nil
        engine?.stop(completionHandler: nil)
        needsStart = true
    }

    private func start() throws {
        guard needsStart, let engine else { return }
        try engine.start()
        needsStart = false
    }

    /// Un evento continuo de un ciclo y las tres curvas de intensidad.
    static func pattern() throws -> CHHapticPattern {
        let event = CHHapticEvent(
            eventType: .hapticContinuous,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: 1),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: Float(BreathHaptics.sharpness)),
            ],
            relativeTime: 0,
            duration: BreathCycle.cycleDuration
        )
        let curves = BreathHaptics.curves.map { curve in
            CHHapticParameterCurve(
                parameterID: .hapticIntensityControl,
                controlPoints: curve.points.map {
                    CHHapticParameterCurve.ControlPoint(relativeTime: $0.time, value: Float($0.intensity))
                },
                relativeTime: curve.start
            )
        }
        return try CHHapticPattern(events: [event], parameterCurves: curves)
    }
}
#endif
