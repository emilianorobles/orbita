import Foundation

// Reglas entre horarios (D-027, PLAN §2.2). Puras: el editor las usa para
// avisar antes de guardar y los comandos, para rechazar lo que no se puede.

/// Dos horarios activos comparten días: eso no se puede guardar (D-027).
public struct ScheduleConflict: Hashable, Sendable {
    /// El horario que ya existe.
    public var scheduleID: UUID
    /// Los días que comparten.
    public var days: Weekdays

    public init(scheduleID: UUID, days: Weekdays) {
        self.scheduleID = scheduleID
        self.days = days
    }
}

/// El ayuno de un día todavía no termina cuando empieza el del día siguiente,
/// que es de otro horario. Sí se puede guardar: gana el que empezó y el
/// siguiente se recorta (D-027).
public struct ScheduleOverlap: Hashable, Sendable {
    /// El otro horario.
    public var scheduleID: UUID
    /// Día de la semana (1 = domingo ... 7 = sábado) en que empieza el ayuno
    /// que se recorta.
    public var weekday: Int
    /// Minutos que pierde el ayuno recortado.
    public var minutes: Int
    /// `true` si el recortado es el horario que estás editando; `false` si
    /// es el otro.
    public var trimsCandidate: Bool

    public init(scheduleID: UUID, weekday: Int, minutes: Int, trimsCandidate: Bool) {
        self.scheduleID = scheduleID
        self.weekday = weekday
        self.minutes = minutes
        self.trimsCandidate = trimsCandidate
    }
}

public enum ScheduleRules {
    /// Los horarios activos que comparten algún día con `candidate`.
    /// Un horario nunca choca consigo mismo (al editarlo sigue en `others`).
    public static func conflicts(of candidate: ScheduleSpec, with others: [ScheduleSpec]) -> [ScheduleConflict] {
        guard candidate.isActive else { return [] }
        return others.compactMap { other in
            guard other.isActive, other.id != candidate.id else { return nil }
            let shared = other.weekdays.intersection(candidate.weekdays)
            return shared.isEmpty ? nil : ScheduleConflict(scheduleID: other.id, days: shared)
        }
    }

    /// Los recortes entre `candidate` y los demás horarios activos, en orden
    /// de día. Solo puede pasar entre un día y el siguiente: un ayuno dura
    /// menos de 24 h.
    public static func overlaps(of candidate: ScheduleSpec, with others: [ScheduleSpec]) -> [ScheduleOverlap] {
        guard candidate.isActive else { return [] }
        var result: [ScheduleOverlap] = []
        for other in others where other.isActive && other.id != candidate.id {
            for weekday in 1...7 {
                let next = weekday % 7 + 1
                // El ayuno de `candidate` de hoy pisa el de `other` de mañana.
                if candidate.weekdays.contains(weekday: weekday), other.weekdays.contains(weekday: next) {
                    let minutes = spill(of: candidate, into: other)
                    if minutes > 0 {
                        result.append(ScheduleOverlap(scheduleID: other.id, weekday: next, minutes: minutes, trimsCandidate: false))
                    }
                }
                // El de `other` de hoy pisa el de `candidate` de mañana.
                if other.weekdays.contains(weekday: weekday), candidate.weekdays.contains(weekday: next) {
                    let minutes = spill(of: other, into: candidate)
                    if minutes > 0 {
                        result.append(ScheduleOverlap(scheduleID: other.id, weekday: next, minutes: minutes, trimsCandidate: true))
                    }
                }
            }
        }
        return result.sorted { ($0.weekday, $0.scheduleID.uuidString) < ($1.weekday, $1.scheduleID.uuidString) }
    }

    /// Minutos del ayuno de `later` (que empieza al día siguiente) que tapa
    /// el de `earlier`. Si `earlier` lo cubre completo, es toda su duración.
    static func spill(of earlier: ScheduleSpec, into later: ScheduleSpec) -> Int {
        let minutesPerDay = 1440
        let earlierEnd = earlier.startMinuteOfDay + earlier.fastingMinutes
        let laterStart = minutesPerDay + later.startMinuteOfDay
        return min(max(0, earlierEnd - laterStart), later.fastingMinutes)
    }
}

extension Weekdays {
    /// Los días que incluye, como los cuenta `Calendar` (1 = domingo ... 7 = sábado).
    public var days: [Int] {
        (1...7).filter { contains(weekday: $0) }
    }

    /// Solo ese día (1 = domingo ... 7 = sábado).
    public init(weekday: Int) {
        self.init(rawValue: 1 << (weekday - 1))
    }
}
