#if os(iOS)
import ActivityKit
import Foundation

/// Atributos de la Live Activity del ayuno (PLAN §7.3, D-031).
///
/// Versión mínima del spike S1 (#5): solo lo necesario para probar la
/// programación con `start:` en device. #24 la completa con fase, racha y
/// el resto del contenido (P10.2). Solo iOS: ActivityKit no existe en watchOS.
public struct FastActivityAttributes: ActivityAttributes, Sendable {
    /// Contenido que cambia: hacia qué cambio va la cuenta regresiva.
    public struct ContentState: Codable, Hashable, Sendable {
        /// Hora del cambio (inicio del ayuno o apertura de la ventana).
        public var transitionDate: Date
        public var transition: Transition

        public init(transitionDate: Date, transition: Transition) {
            self.transitionDate = transitionDate
            self.transition = transition
        }
    }

    /// El cambio que anuncia la actividad.
    public enum Transition: String, Codable, Hashable, Sendable {
        case fastStart
        case windowOpen
    }

    /// Etiqueta del experimento del spike (A, B1, C...). Se quita en #24.
    public var experiment: String

    public init(experiment: String) {
        self.experiment = experiment
    }
}
#endif
