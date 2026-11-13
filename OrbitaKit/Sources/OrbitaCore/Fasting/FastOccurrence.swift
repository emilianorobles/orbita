import Foundation

/// Un ayuno concreto, ya resuelto: calculado de un horario o un plan de una
/// vez, o tomado de un registro asentado.
public struct FastOccurrence: Hashable, Sendable {
    public var slotKey: String
    public var origin: FastOrigin
    /// Inicio y fin del plan. Si el horario se recortó por encimarse con el
    /// ayuno anterior (D-027), el inicio del plan ya es el recortado.
    public var plannedStart: Date
    public var plannedEnd: Date
    /// Inicio efectivo: el real si empezaste más tarde.
    public var start: Date
    /// Fin efectivo. `nil` si sigue abierto por "Sigo ayunando" (D-041).
    public var end: Date?
    /// Estado del registro asentado; `nil` si solo está calculada.
    public var recordStatus: FastRecordStatus?
    /// Zona horaria con la que se calculó o se fijó.
    public var timeZoneID: String

    public init(
        slotKey: String,
        origin: FastOrigin,
        plannedStart: Date,
        plannedEnd: Date,
        start: Date,
        end: Date?,
        recordStatus: FastRecordStatus?,
        timeZoneID: String
    ) {
        self.slotKey = slotKey
        self.origin = origin
        self.plannedStart = plannedStart
        self.plannedEnd = plannedEnd
        self.start = start
        self.end = end
        self.recordStatus = recordStatus
        self.timeZoneID = timeZoneID
    }

    /// "Hoy no ayuno".
    public var isSkipped: Bool { recordStatus == .skipped }

    /// Sigue abierto por "Sigo ayunando".
    public var isOpenEnded: Bool { end == nil }

    /// Duración del plan en segundos reales. La noche del cambio de horario,
    /// un 20:00 a 12:00 dura 15 o 17 h reales (D-006).
    public var plannedDuration: TimeInterval { plannedEnd.timeIntervalSince(plannedStart) }

    /// Duración efectiva en segundos reales; `nil` si sigue abierto.
    public var duration: TimeInterval? { end.map { $0.timeIntervalSince(start) } }

    /// Fracción del plan cumplida: 14 de 16 h es 0.875; con horas extra pasa
    /// de 1 (D-007). `nil` si sigue abierto. La convierte en XP el `ScoringEngine`.
    public var completion: Double? {
        guard let duration, plannedDuration > 0 else { return nil }
        return duration / plannedDuration
    }

    /// Día al que cuenta: el día local en que **termina**, en su zona (D-006).
    /// `nil` si sigue abierto o si es "Hoy no ayuno".
    public var creditDay: LocalDay? {
        guard let end, !isSkipped else { return nil }
        return LocalDay(end, in: timeZone)
    }

    /// Plan de una vez de más de 24 h.
    public var isExtended: Bool {
        if case .oneOff = origin { return plannedDuration > 24 * 3600 }
        return false
    }

    /// Fija esta ocurrencia como un registro en curso, en instantes absolutos
    /// (D-059). La app lo asienta cuando la ve empezar; así, si viajas, el
    /// ayuno conserva su fin aunque el horario flotante se mueva (D-024).
    public func pinnedAsActive() -> RecordSpec {
        RecordSpec(
            slotKey: slotKey,
            origin: origin,
            plannedStart: plannedStart,
            plannedEnd: plannedEnd,
            actualStart: start == plannedStart ? nil : start,
            actualEnd: nil,
            status: recordStatus ?? .active,
            continuesPastPlan: isOpenEnded,
            timeZoneID: timeZoneID
        )
    }

    var timeZone: TimeZone { TimeZone(identifier: timeZoneID) ?? .gmt }
}

/// En qué fase estás en un instante (PLAN §3, D-026).
public enum Phase: Hashable, Sendable {
    /// No hay ningún ayuno por delante: no hay horarios activos ni planes.
    case noSchedule
    case fasting(FastOccurrence)
    /// Plan de una vez de más de 24 h.
    case fastingExtended(FastOccurrence)
    /// Ventana: del fin efectivo del ayuno anterior al inicio de la siguiente
    /// ocurrencia (D-026). `after` es `nil` si todavía no hubo ninguna (por
    /// ejemplo, el día en que creas tu primer horario). Si no hay ninguna por
    /// delante, la fase es `noSchedule`, no una ventana sin fin.
    case window(until: Date, after: FastOccurrence?)
    /// "Hoy no ayuno", durante las horas que habría durado el ayuno.
    case restDay(FastOccurrence)
}

/// Un cambio de fase por venir. Lo usan las notificaciones y la Live
/// Activity para programarse (PLAN §7).
public struct FastTransition: Hashable, Sendable {
    public enum Kind: Hashable, Sendable {
        /// Empieza el ayuno.
        case fastStarts
        /// Termina el ayuno y abre la ventana.
        case fastEnds
    }

    public var date: Date
    public var kind: Kind
    public var occurrence: FastOccurrence

    public init(date: Date, kind: Kind, occurrence: FastOccurrence) {
        self.date = date
        self.kind = kind
        self.occurrence = occurrence
    }
}
