import Foundation

// Entradas del motor del ayuno. Son copias `Sendable` de los modelos de
// SwiftData (PLAN §2.2, §3): el núcleo no conoce SwiftData y se puede probar
// con valores escritos a mano.

/// Días de la semana de un horario, como máscara de 7 bits (PLAN §2.2).
/// El bit 0 es domingo, igual que `Calendar` cuenta 1 = domingo.
public struct Weekdays: OptionSet, Hashable, Sendable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }

    public static let sunday = Weekdays(rawValue: 1 << 0)
    public static let monday = Weekdays(rawValue: 1 << 1)
    public static let tuesday = Weekdays(rawValue: 1 << 2)
    public static let wednesday = Weekdays(rawValue: 1 << 3)
    public static let thursday = Weekdays(rawValue: 1 << 4)
    public static let friday = Weekdays(rawValue: 1 << 5)
    public static let saturday = Weekdays(rawValue: 1 << 6)

    public static let everyDay: Weekdays = [.sunday, .monday, .tuesday, .wednesday, .thursday, .friday, .saturday]
    public static let weekdays: Weekdays = [.monday, .tuesday, .wednesday, .thursday, .friday]
    public static let weekend: Weekdays = [.saturday, .sunday]

    /// ¿Incluye el día de la semana `weekday` (1 = domingo ... 7 = sábado)?
    public func contains(weekday: Int) -> Bool {
        contains(Weekdays(rawValue: 1 << (weekday - 1)))
    }
}

/// Un horario fijo en hora flotante (D-004, D-024): "20:00" son las 20:00 de
/// donde estés. El ayuno empieza el día de la semana que marca `weekdays`.
public struct ScheduleSpec: Hashable, Sendable {
    public var id: UUID
    /// Minuto del día en que empieza: 20:00 es 1200 (0 a 1439).
    public var startMinuteOfDay: Int
    /// Duración del ayuno en minutos de reloj (60 a 1435, D-012).
    public var fastingMinutes: Int
    public var weekdays: Weekdays
    public var isActive: Bool
    /// Desde cuándo existe. No se calculan ayunos que empiecen antes: un
    /// horario nuevo no inventa ayunos en días en que no existía.
    public var createdAt: Date

    public init(
        id: UUID,
        startMinuteOfDay: Int,
        fastingMinutes: Int,
        weekdays: Weekdays = .everyDay,
        isActive: Bool = true,
        createdAt: Date = .distantPast
    ) {
        self.id = id
        self.startMinuteOfDay = startMinuteOfDay
        self.fastingMinutes = fastingMinutes
        self.weekdays = weekdays
        self.isActive = isActive
        self.createdAt = createdAt
    }
}

/// Un ayuno de una sola vez, en instantes absolutos (D-018). Puede durar
/// más de 24 h y suprime las ocurrencias de horario que pisa.
public struct OneOffSpec: Hashable, Sendable {
    public var id: UUID
    public var start: Date
    public var durationMinutes: Int

    public init(id: UUID, start: Date, durationMinutes: Int) {
        self.id = id
        self.start = start
        self.durationMinutes = durationMinutes
    }
}

/// De dónde viene una ocurrencia.
public enum FastOrigin: Hashable, Sendable {
    case schedule(UUID)
    case oneOff(UUID)
}

/// Estado de un ayuno asentado (`FastRecord.status`, PLAN §2.2).
public enum FastRecordStatus: String, Codable, Hashable, Sendable {
    /// En curso y fijado en instantes absolutos (D-059).
    case active
    case completed
    /// "Terminé antes": crédito proporcional (D-007).
    case endedEarly
    /// "Hoy no ayuno": ni suma ni rompe la racha (D-007, D-040).
    case skipped
}

/// Una ocurrencia asentada: ajustada o terminada (D-023). Lo asentado manda
/// sobre lo calculado cuando tienen el mismo `slotKey`.
public struct RecordSpec: Hashable, Sendable {
    public var slotKey: String
    public var origin: FastOrigin
    public var plannedStart: Date
    public var plannedEnd: Date
    /// "Empecé más tarde": el inicio real. El fin se corre para conservar la
    /// duración del plan (D-008).
    public var actualStart: Date?
    /// "Terminé antes" o el fin de unas horas extra.
    public var actualEnd: Date?
    public var status: FastRecordStatus
    /// "Sigo ayunando" (D-041): el ayuno queda abierto después del fin del
    /// plan hasta que se registre `actualEnd`.
    public var continuesPastPlan: Bool
    /// Zona horaria del momento en que se fijó; define su día de crédito.
    public var timeZoneID: String

    public init(
        slotKey: String,
        origin: FastOrigin,
        plannedStart: Date,
        plannedEnd: Date,
        actualStart: Date? = nil,
        actualEnd: Date? = nil,
        status: FastRecordStatus,
        continuesPastPlan: Bool = false,
        timeZoneID: String
    ) {
        self.slotKey = slotKey
        self.origin = origin
        self.plannedStart = plannedStart
        self.plannedEnd = plannedEnd
        self.actualStart = actualStart
        self.actualEnd = actualEnd
        self.status = status
        self.continuesPastPlan = continuesPastPlan
        self.timeZoneID = timeZoneID
    }
}

extension RecordSpec {
    /// El registro convertido en ocurrencia efectiva, con las mismas reglas
    /// que usa la línea de tiempo: fin corrido si empezaste más tarde,
    /// abierto si sigues ayunando. Lo usa OrbitaData para guardar el día de crédito.
    public var occurrence: FastOccurrence { FastingTimeline.occurrence(from: self) }
}

/// Llaves únicas de cada ocurrencia (PLAN §2.1). Asentar dos veces la misma
/// llave no duplica nada.
public enum SlotKey {
    /// `sched-<id>-2026-11-09`: el horario y el día local en que empieza.
    public static func schedule(_ id: UUID, day: LocalDay) -> String {
        "sched-\(id.uuidString.lowercased())-\(day)"
    }

    /// `oneoff-<id>`.
    public static func oneOff(_ id: UUID) -> String {
        "oneoff-\(id.uuidString.lowercased())"
    }
}
