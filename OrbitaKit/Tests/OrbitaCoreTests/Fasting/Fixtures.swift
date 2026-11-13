import Foundation
@testable import OrbitaCore

/// Datos fijos para las pruebas del motor del ayuno. Ninguna prueba usa la
/// hora real: todas las fechas se arman aquí (PLAN §13).
enum Fixture {
    static let mexico = zone("America/Mexico_City")   // UTC-6 todo el año
    static let newYork = zone("America/New_York")     // DST: 8 mar y 1 nov de 2026
    static let madrid = zone("Europe/Madrid")         // DST: 29 mar y 25 oct de 2026
    static let utc = zone("UTC")

    static let scheduleID = UUID(uuidString: "00000000-0000-0000-0000-0000000000A1")!
    static let secondScheduleID = UUID(uuidString: "00000000-0000-0000-0000-0000000000B2")!
    static let oneOffID = UUID(uuidString: "00000000-0000-0000-0000-0000000000C3")!

    static func zone(_ identifier: String) -> TimeZone {
        guard let zone = TimeZone(identifier: identifier) else { fatalError("Zona desconocida \(identifier)") }
        return zone
    }

    static func calendar(_ zone: TimeZone) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        return calendar
    }

    /// Un instante a una hora de reloj en `zone`.
    static func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int, _ minute: Int = 0, in zone: TimeZone = mexico) -> Date {
        guard let date = calendar(zone).date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute)) else {
            fatalError("Fecha inválida")
        }
        return date
    }

    /// Horario de las `hour:minute` con `fastingMinutes` de duración.
    static func schedule(
        id: UUID = scheduleID,
        at hour: Int,
        _ minute: Int = 0,
        fasting fastingMinutes: Int,
        on weekdays: Weekdays = .everyDay,
        isActive: Bool = true,
        createdAt: Date = .distantPast
    ) -> ScheduleSpec {
        ScheduleSpec(
            id: id,
            startMinuteOfDay: hour * 60 + minute,
            fastingMinutes: fastingMinutes,
            weekdays: weekdays,
            isActive: isActive,
            createdAt: createdAt
        )
    }

    static func timeline(
        _ schedules: [ScheduleSpec],
        oneOffs: [OneOffSpec] = [],
        records: [RecordSpec] = [],
        in zone: TimeZone = mexico
    ) -> FastingTimeline {
        FastingTimeline(schedules: schedules, oneOffs: oneOffs, records: records, calendar: calendar(zone))
    }

    /// Lunes 9 de noviembre de 2026: un día común, sin cambios de horario.
    static let monday = LocalDay(year: 2026, month: 11, day: 9)
}

extension Phase {
    /// La ocurrencia de la fase, si la tiene; ayuda a que las pruebas sean cortas.
    var occurrence: FastOccurrence? {
        switch self {
        case .fasting(let occurrence), .fastingExtended(let occurrence), .restDay(let occurrence): occurrence
        case .window(_, let after): after
        case .noSchedule: nil
        }
    }

    var isFasting: Bool {
        if case .fasting = self { return true }
        return false
    }

    var windowEnd: Date? {
        if case .window(let until, _) = self { return until }
        return nil
    }
}
