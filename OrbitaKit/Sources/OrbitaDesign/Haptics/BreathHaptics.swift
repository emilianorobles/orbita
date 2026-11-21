import Foundation

/// La vibración de "Respira con la luna" como datos puros (#19, D-071):
/// una sola vibración continua por ciclo cuya fuerza sube al inhalar, se
/// queda arriba al sostener y baja poco a poco al exhalar. Así "la vibración
/// respira" y no son golpes sueltos (requisito del usuario en #19).
///
/// Core Haptics interpola en línea recta entre puntos [Docs Apple:
/// `CHHapticParameterCurve`], así que cada fase lleva varios puntos sobre una
/// curva con entrada y salida suaves. `BreathHapticPlayer` los convierte en
/// un patrón; aquí solo están los números, para probarlos en la Mac.
public enum BreathHaptics {
    /// Un punto de la curva: segundos desde el inicio de su fase y fuerza (0 a 1).
    public struct Point: Hashable, Sendable {
        public var time: Double
        public var intensity: Double
    }

    /// La curva de una fase, que empieza en `start` segundos del ciclo.
    public struct PhaseCurve: Hashable, Sendable {
        public var phase: BreathCycle.Phase
        public var start: Double
        public var points: [Point]
    }

    /// Fuerza al empezar a inhalar y al terminar de exhalar: apenas se siente.
    public static let low = 0.12
    /// Fuerza al terminar de inhalar.
    public static let high = 1.0
    /// Al sostener baja apenas, para sentir que sigue lleno pero en calma.
    public static let holdEnd = 0.85
    /// Nitidez baja: la vibración se siente redonda, no como zumbido.
    public static let sharpness = 0.15
    /// Puntos por fase. Pocos a propósito: el límite de puntos por curva no
    /// está documentado [Por verificar].
    public static let samples = 8

    /// Las tres curvas de un ciclo de 14 s.
    public static var curves: [PhaseCurve] {
        var start = 0.0
        return BreathCycle.Phase.allCases.map { phase in
            let (from, to) = range(of: phase)
            let points = (0...samples).map { i -> Point in
                let t = Double(i) / Double(samples)
                return Point(time: t * phase.duration, intensity: from + (to - from) * eased(t))
            }
            defer { start += phase.duration }
            return PhaseCurve(phase: phase, start: start, points: points)
        }
    }

    /// Fuerza al inicio y al final de cada fase.
    static func range(of phase: BreathCycle.Phase) -> (Double, Double) {
        switch phase {
        case .inhale: (low, high)
        case .hold: (high, holdEnd)
        case .exhale: (holdEnd, low)
        }
    }

    /// Entrada y salida suaves (smoothstep): empieza y termina sin tirón.
    static func eased(_ t: Double) -> Double {
        let x = min(max(t, 0), 1)
        return x * x * (3 - 2 * x)
    }
}
