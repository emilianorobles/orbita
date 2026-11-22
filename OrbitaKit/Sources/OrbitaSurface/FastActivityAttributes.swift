import Foundation

/// Lo que cambia en la Live Activity del ayuno (su `ContentState`, PLAN §7.3,
/// D-031): hacia qué cambio va la cuenta regresiva.
///
/// Vive fuera de `#if os(iOS)` para poder probar en la Mac que no pasa de
/// 4 KB: "static and dynamic data for a Live Activity [...] can't exceed a
/// combined size of 4 KB" [Docs Apple: ActivityKit, "Displaying live data
/// with Live Activities"]. #24 la completa con fase, racha y el resto del
/// contenido (P10.2), y el test de tamaño la sigue cuidando.
public struct FastActivityContent: Codable, Hashable, Sendable {
    /// El cambio que anuncia la actividad.
    public enum Transition: String, Codable, Hashable, Sendable {
        case fastStart
        case windowOpen
    }

    /// Hora del cambio (inicio del ayuno o apertura de la ventana).
    public var transitionDate: Date
    public var transition: Transition

    public init(transitionDate: Date, transition: Transition) {
        self.transitionDate = transitionDate
        self.transition = transition
    }

    /// El contenido que anuncia un cambio próximo del snapshot.
    public init(_ transition: SurfaceSnapshot.Transition) {
        self.init(
            transitionDate: transition.date,
            transition: transition.kind == .fastStarts ? .fastStart : .windowOpen
        )
    }
}

#if os(iOS)
import ActivityKit

/// Atributos de la Live Activity del ayuno (PLAN §7.3, D-031).
///
/// Versión mínima del spike S1 (#5): solo lo necesario para probar la
/// programación con `start:` en device. #24 la completa. Solo iOS:
/// ActivityKit no existe en watchOS.
public struct FastActivityAttributes: ActivityAttributes, Sendable {
    public typealias ContentState = FastActivityContent
    public typealias Transition = FastActivityContent.Transition

    /// Etiqueta del experimento del spike (A, B1, C...). Se quita en #24.
    public var experiment: String

    public init(experiment: String) {
        self.experiment = experiment
    }
}
#endif
