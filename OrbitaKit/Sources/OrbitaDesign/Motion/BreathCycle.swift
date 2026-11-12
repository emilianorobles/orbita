/// `breath`: ciclo de "Respira con la luna" (brief I.4). 4 s inhala, 4 s
/// sostén, 6 s exhala; curvas con entrada y salida suaves. Con Reduce Motion
/// la luna queda llena y fija, y solo cambia el texto de la fase.
public enum BreathCycle {
    public enum Phase: String, Sendable, CaseIterable {
        case inhale, hold, exhale

        public var duration: Double {
            switch self {
            case .inhale: 4
            case .hold: 4
            case .exhale: 6
            }
        }

        /// Curva de la fase: entrada y salida suaves; sin animación con Reduce Motion.
        public func curve(reduceMotion: Bool) -> MotionCurve {
            reduceMotion ? .none : .easeInOut(duration: duration)
        }
    }

    /// Duración de un ciclo completo (14 s).
    public static var cycleDuration: Double {
        Phase.allCases.reduce(0) { $0 + $1.duration }
    }

    /// Fase y avance dentro de ella (0 a 1) a `elapsed` segundos del inicio.
    /// Antes del inicio se considera el principio de la inhalación.
    public static func phase(at elapsed: Double) -> (phase: Phase, progress: Double) {
        var t = max(elapsed, 0).truncatingRemainder(dividingBy: cycleDuration)
        for phase in Phase.allCases {
            if t < phase.duration { return (phase, t / phase.duration) }
            t -= phase.duration
        }
        return (.inhale, 0)
    }

    /// Ciclos completos a `elapsed` segundos ("lunas completas").
    public static func completedCycles(at elapsed: Double) -> Int {
        Int(max(elapsed, 0) / cycleDuration)
    }
}
