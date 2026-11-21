import Foundation

/// Un aviso local que la app quiere tener programado (PLAN §7.4, D-064).
///
/// Es solo un dato: dice qué aviso, cuándo y de qué ayuno. Quien lo
/// convierte en una notificación de verdad, con textos y disparador, es el
/// adaptador de la app. Así toda la decisión se prueba sin `UserNotifications`.
public struct Reminder: Hashable, Sendable {
    public enum Kind: String, Hashable, Sendable, CaseIterable {
        /// "Última llamada": falta poco para que empiece el ayuno.
        case lastCall = "lastcall"
        /// Falta poco para que termine el ayuno y abra la ventana.
        case windowSoon = "windowsoon"
        /// "¡Ayuno completo!": el momento exacto del fin.
        case fastComplete = "complete"
    }

    /// Cómo se fija la hora del aviso cuando cambias de zona horaria.
    public enum Timing: Hashable, Sendable {
        /// Un instante fijo: el ayuno ya está fijado o es un plan de una vez.
        /// Si viajas, suena en el mismo instante (D-059).
        case absolute
        /// Una hora de reloj local, sin zona (D-024): si viajas antes de que
        /// suene, suena a esa misma hora del lugar donde estés. Lleva año,
        /// mes, día, hora, minuto y segundo.
        case floating(DateComponents)
    }

    /// Estable: el mismo aviso del mismo ayuno siempre tiene el mismo
    /// identificador, aunque cambie su hora ("Empecé más tarde"). Programarlo
    /// otra vez lo reemplaza (D-064).
    public var id: String
    public var kind: Kind
    /// Cuándo suena, según la zona horaria con la que se calculó.
    public var fireDate: Date
    public var timing: Timing
    /// Los que se repiten (peso, M6) ocupan un solo lugar y se programan al
    /// final. Los del ayuno nunca se repiten.
    public var repeats: Bool
    /// El ayuno al que pertenece: las acciones del aviso lo usan.
    public var slotKey: String
    /// Inicio y fin efectivos del ayuno, para los textos.
    public var fastStart: Date
    public var fastEnd: Date

    public init(
        id: String,
        kind: Kind,
        fireDate: Date,
        timing: Timing,
        repeats: Bool = false,
        slotKey: String,
        fastStart: Date,
        fastEnd: Date
    ) {
        self.id = id
        self.kind = kind
        self.fireDate = fireDate
        self.timing = timing
        self.repeats = repeats
        self.slotKey = slotKey
        self.fastStart = fastStart
        self.fastEnd = fastEnd
    }

    /// Todos los avisos de la app empiezan así. `reconcile` solo borra los
    /// que lo llevan: nunca toca avisos de otra parte (los del spike S7).
    public static let idPrefix = "orbita."

    /// `orbita.fast.lastcall.sched-<id>-2026-11-09`.
    public static func id(_ kind: Kind, slotKey: String) -> String {
        "\(idPrefix)fast.\(kind.rawValue).\(slotKey)"
    }

    /// Duración del ayuno, para "Tu ayuno de 16 h…".
    public var fastDuration: TimeInterval { fastEnd.timeIntervalSince(fastStart) }
}
