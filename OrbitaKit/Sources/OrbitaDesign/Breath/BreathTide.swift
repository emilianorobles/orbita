import CoreGraphics
import Foundation

/// El mar de "Respira con la luna" (#98, D-083): sube al inhalar, baja al
/// exhalar y se calma conforme pasan los 10 minutos. Es una metáfora, no una
/// gráfica del antojo.
public enum BreathTide {
    /// Entrada y salida suaves: la misma curva que el giro de la luna.
    public static func eased(_ t: Double) -> Double {
        let t = min(max(t, 0), 1)
        return t * t * (3 - 2 * t)
    }

    /// Qué tan llenos están los pulmones, de 0 a 1. El mar sube con esto.
    public static func fullness(for breath: (phase: BreathCycle.Phase, progress: Double)) -> Double {
        switch breath.phase {
        case .inhale: eased(breath.progress)
        case .hold: 1
        case .exhale: 1 - eased(breath.progress)
        }
    }

    /// Alto de las olas: picado al empezar, casi un espejo al terminar.
    public static func amplitude(progress: Double) -> Double {
        calmAmplitude + roughAmplitude * pow(1 - min(max(progress, 0), 1), 1.3)
    }

    static let roughAmplitude = 15.0
    static let calmAmplitude = 0.8

    /// Una de las tres olas, de atrás hacia adelante.
    struct Layer {
        let index: Double
        /// Cuánto baja respecto al nivel del mar.
        let offset: CGFloat
        let opacity: Double
        let crestOpacity: Double
    }

    static let layers = [
        Layer(index: 0, offset: -9, opacity: 0.45, crestOpacity: 0.22),
        Layer(index: 1, offset: 10, opacity: 0.80, crestOpacity: 0.22),
        Layer(index: 2, offset: 30, opacity: 0.96, crestOpacity: 0.45),
    ]

    /// Cuánto sube o baja la ola en `x`, a los `time` segundos. Suma dos
    /// ondas de distinto largo para que no se vea repetida.
    static func wave(x: Double, time: Double, layer: Double, amplitude: Double) -> Double {
        let long = sin(x * 0.018 * (1 + layer * 0.3) + time * (0.9 + layer * 0.25) + layer * 2)
        let short = sin(x * 0.041 + time * 1.5 + layer * 4)
        return amplitude * (long + 0.42 * short)
    }
}
