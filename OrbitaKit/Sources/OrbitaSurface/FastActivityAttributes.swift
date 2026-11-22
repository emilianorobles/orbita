import Foundation
import OrbitaCore

/// Lo fijo de una Live Activity del ayuno (PLAN §7.3, D-031, D-076): qué
/// cambio anuncia. Es su identidad: `LiveActivityScheduler` la usa para no
/// pedir dos veces el mismo cambio y para terminar las que ya no corresponden.
///
/// Vive fuera de `#if os(iOS)` para probar en la Mac que atributos y
/// contenido juntos no pasan de 4 KB: "static and dynamic data for a Live
/// Activity [...] can't exceed a combined size of 4 KB" [Docs Apple:
/// ActivityKit, "Displaying live data with Live Activities"]. La conformidad
/// con `ActivityAttributes` va abajo, solo en iOS: ActivityKit no existe en
/// watchOS.
public struct FastActivityAttributes: Codable, Hashable, Sendable {
    /// El cambio que anuncia la actividad.
    public enum Transition: String, Codable, Hashable, Sendable {
        case fastStart
        case windowOpen
    }

    public var transition: Transition
    /// Hora del cambio (inicio del ayuno o apertura de la ventana).
    public var transitionDate: Date
    /// Pedida desde Debug para probar en device sin esperar un cambio real.
    public var isRehearsal: Bool

    public init(transition: Transition, transitionDate: Date, isRehearsal: Bool = false) {
        self.transition = transition
        self.transitionDate = transitionDate
        self.isRehearsal = isRehearsal
    }

    public init(_ cue: LiveActivityCue, isRehearsal: Bool = false) {
        self.init(transition: cue.kind == .fastStarts ? .fastStart : .windowOpen, transitionDate: cue.date, isRehearsal: isRehearsal)
    }
}

/// Lo que cambia en la Live Activity del ayuno (su `ContentState`): las
/// fechas para la cuenta, la barra y el dial, y la racha.
///
/// No guarda la fase ni textos: la vista los calcula de las fechas y de si
/// el sistema la marcó desactualizada (D-026). Agregar un campo opcional no
/// rompe a una actividad que ya está en pantalla con el formato anterior.
public struct FastActivityContent: Codable, Hashable, Sendable {
    /// El ayuno del que se trata: el que empieza o el que termina.
    public var fastStart: Date
    public var fastEnd: Date
    /// Inicio de la ventana anterior a un ayuno que empieza.
    public var windowStart: Date?
    /// Fin de la ventana que abre al terminar el ayuno.
    public var windowEnd: Date?
    /// Noches seguidas de la racha (D-040). Llega con #29; hasta entonces
    /// va vacía y la vista no la muestra.
    public var streak: Int?

    public init(fastStart: Date, fastEnd: Date, windowStart: Date? = nil, windowEnd: Date? = nil, streak: Int? = nil) {
        self.fastStart = fastStart
        self.fastEnd = fastEnd
        self.windowStart = windowStart
        self.windowEnd = windowEnd
        self.streak = streak
    }

    public init(_ cue: LiveActivityCue, streak: Int? = nil) {
        self.init(fastStart: cue.fastStart, fastEnd: cue.fastEnd, windowStart: cue.windowStart, windowEnd: cue.windowEnd, streak: streak)
    }
}

extension LiveActivityCue {
    /// El cambio de una actividad que ya existe, para compararlo con lo que toca.
    public init(_ attributes: FastActivityAttributes, _ content: FastActivityContent) {
        self.init(
            kind: attributes.transition == .fastStart ? .fastStarts : .fastEnds,
            date: attributes.transitionDate,
            fastStart: content.fastStart,
            fastEnd: content.fastEnd,
            windowStart: content.windowStart,
            windowEnd: content.windowEnd
        )
    }
}

#if os(iOS)
import ActivityKit

extension FastActivityAttributes: ActivityAttributes {
    public typealias ContentState = FastActivityContent
}
#endif
