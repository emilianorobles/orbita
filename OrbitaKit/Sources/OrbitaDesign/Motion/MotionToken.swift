/// Curva de una animación. A propósito **no hay caso lineal**: "nada lineal
/// salvo un giro continuo" (brief I.4) queda garantizado por el tipo.
public enum MotionCurve: Sendable, Hashable {
    /// Resorte con duración y rebote (`.spring(duration:bounce:)`).
    case spring(duration: Double, bounce: Double)
    /// Resorte rápido con poco rebote (`.snappy(duration:)`).
    case snappy(duration: Double)
    /// Resorte sin rebote (`.smooth(duration:)`).
    case smooth(duration: Double)
    /// Curva con entrada y salida suaves (`.easeInOut(duration:)`).
    case easeInOut(duration: Double)
    /// Sin animación: el cambio es directo.
    case none

    /// Duración en segundos (0 si no hay animación).
    public var duration: Double {
        switch self {
        case .spring(let d, _), .snappy(let d), .smooth(let d), .easeInOut(let d): d
        case .none: 0
        }
    }

    /// Rebote del resorte (0 si no rebota).
    public var bounce: Double {
        if case .spring(_, let b) = self { return b }
        return 0
    }
}

/// Una animación y su versión para Reduce Motion.
public struct MotionSpec: Sendable, Hashable {
    public let full: MotionCurve
    public let reduced: MotionCurve

    public func curve(reduceMotion: Bool) -> MotionCurve {
        reduceMotion ? reduced : full
    }
}

/// Tokens de movimiento (PLAN §9.1, D-038). Ninguna vista escribe números de
/// animación sueltos: usa uno de estos. Los valores se afinan en device.
public enum MotionToken: String, Sendable, CaseIterable {
    /// Respuesta al presionar: escala 0.97. Con Reduce Motion, solo opacidad.
    case tap
    /// Entrada de contenido.
    case reveal
    /// Números que ruedan (`numericText`). Con Reduce Motion, cambio directo.
    case numeric
    /// Cielo de noche a día.
    case phase
    /// Presets del dial. Con Reduce Motion, directo.
    case dialPreset
    /// Estrella nueva: escala 0 a 1. Con Reduce Motion, aparece sin escala.
    case starBirth
    /// La luna completa la órbita y la órbita brilla 0.8 s.
    case levelUp
    /// Amanecer al completar el ayuno; el XP rueda a los 0.9 s.
    case celebrate

    public var spec: MotionSpec {
        switch self {
        case .tap: MotionSpec(full: .snappy(duration: 0.25), reduced: .easeInOut(duration: 0.15))
        case .reveal: MotionSpec(full: .smooth(duration: 0.45), reduced: .easeInOut(duration: 0.2))
        case .numeric: MotionSpec(full: .snappy(duration: 0.35), reduced: .none)
        case .phase: MotionSpec(full: .easeInOut(duration: 1.5), reduced: .easeInOut(duration: 0.4))
        case .dialPreset: MotionSpec(full: .spring(duration: 0.35, bounce: 0.1), reduced: .none)
        case .starBirth: MotionSpec(full: .spring(duration: 0.6, bounce: 0.3), reduced: .easeInOut(duration: 0.3))
        case .levelUp: MotionSpec(full: .spring(duration: 0.8, bounce: 0.2), reduced: .easeInOut(duration: 0.4))
        case .celebrate: MotionSpec(full: .spring(duration: 2.2, bounce: 0.15), reduced: .easeInOut(duration: 0.4))
        }
    }
}

/// Valores de movimiento que no son una curva.
public enum MotionMetrics {
    /// `stagger`: separación entre elementos que entran escalonados.
    public static let staggerStep: Double = 0.04
    /// `tap`: escala al presionar.
    public static let pressedScale: Double = 0.97
    /// `tap` con Reduce Motion: opacidad al presionar.
    public static let pressedOpacity: Double = 0.6
    /// `tap`: lo que tarda en hundirse al activarse, antes de regresar con resorte.
    public static let pressDipDuration: Double = 0.08
    /// `celebrate`: el XP empieza a rodar a los 0.9 s.
    public static let celebrateXPDelay: Double = 0.9
    /// `levelUp`: la órbita brilla durante 0.8 s.
    public static let levelUpGlowDuration: Double = 0.8
    /// `levelUp`: fracción del brillo en que llega al máximo.
    public static let levelUpGlowPeak: Double = 0.35

    /// `stagger`: retraso del elemento `index`. Con Reduce Motion, 0.
    public static func staggerDelay(index: Int, reduceMotion: Bool) -> Double {
        reduceMotion ? 0 : Double(max(index, 0)) * staggerStep
    }
}
