import Foundation

/// Un ayuno que ya terminó, listo para el historial (#20). Sale de un
/// registro asentado (D-023): lo que está en curso o sigue abierto por
/// "Sigo ayunando" todavía no es historia.
public struct PastFast: Hashable, Sendable, Identifiable {
    /// Cómo terminó.
    public enum Outcome: Hashable, Sendable {
        /// Cumplió la duración del plan (D-008).
        case completed
        /// Cumplió y siguió con "Sigo ayunando" (D-041).
        case extra
        /// "Terminé antes": crédito proporcional (D-007).
        case endedEarly
        /// "Hoy no ayuno" o "No ayuné": ni suma ni rompe la racha (D-040).
        case notFasted
    }

    public var occurrence: FastOccurrence
    public var outcome: Outcome
    /// El día al que cuenta: el día local en que termina, en su zona (D-006).
    /// Un día sin ayuno usa el día en que habría terminado.
    public var day: LocalDay

    public var id: String { occurrence.slotKey }

    /// `nil` si el registro todavía no es historia: en curso o abierto.
    public init?(record: RecordSpec) {
        let occurrence = record.occurrence
        switch record.status {
        case .active:
            return nil
        case .skipped:
            outcome = .notFasted
            day = LocalDay(record.plannedEnd, in: occurrence.timeZone)
        case .completed, .endedEarly:
            guard let end = occurrence.end else { return nil }
            day = LocalDay(end, in: occurrence.timeZone)
            if record.status == .endedEarly {
                outcome = .endedEarly
            } else {
                outcome = end > occurrence.start.addingTimeInterval(occurrence.plannedDuration) ? .extra : .completed
            }
        }
        self.occurrence = occurrence
    }

    /// Tiempo real que ayunaste; 0 si no ayunaste.
    public var duration: TimeInterval {
        outcome == .notFasted ? 0 : (occurrence.duration ?? 0)
    }

    /// La meta: la duración del plan en tiempo real (D-006).
    public var plannedDuration: TimeInterval { occurrence.plannedDuration }

    /// Lo que pasó de la meta con "Sigo ayunando"; 0 si no hubo horas extra.
    public var extra: TimeInterval {
        outcome == .extra ? max(0, duration - plannedDuration) : 0
    }

    /// Fracción del plan: 0.85 es "85 %". `nil` si no ayunaste.
    public var completion: Double? {
        outcome == .notFasted ? nil : occurrence.completion
    }

    /// Cuenta como ayuno: todo menos los días sin ayuno.
    public var isFast: Bool { outcome != .notFasted }

    /// Cumplido: completo o con horas extra (la racha de D-040).
    public var isCompleted: Bool { outcome == .completed || outcome == .extra }

    public var timeZone: TimeZone { occurrence.timeZone }
}

/// Una semana del historial, de la más nueva a la más vieja.
public struct HistoryWeek: Hashable, Sendable, Identifiable {
    /// Primer y último día de la semana (siete días).
    public var start: LocalDay
    public var end: LocalDay
    /// Del más nuevo al más viejo.
    public var fasts: [PastFast]

    public var id: Int { start.key }

    /// Ayunos que cuentan (sin los días sin ayuno).
    public var fastCount: Int { fasts.filter(\.isFast).count }
    public var completedCount: Int { fasts.filter(\.isCompleted).count }
}

/// Un día de la gráfica.
public struct HistoryDay: Hashable, Sendable, Identifiable {
    public enum Outcome: Hashable, Sendable {
        case completed, extra, endedEarly, notFasted
    }

    public var day: LocalDay
    /// Horas ayunadas ese día (casi siempre un solo ayuno).
    public var hours: Double
    /// La meta de esos ayunos, en horas.
    public var goalHours: Double
    /// `nil` si ese día no terminó ningún ayuno.
    public var outcome: Outcome?

    public var id: Int { day.key }
}

/// Los números de arriba de la gráfica y sus barras.
public struct HistorySummary: Hashable, Sendable {
    /// Un día por barra, del más viejo al más nuevo.
    public var days: [HistoryDay]
    /// Promedio de horas de los ayunos del periodo; `nil` sin ayunos.
    public var averageHours: Double?
    public var completedCount: Int
    public var fastCount: Int
    public var totalHours: Double
    /// La meta del ayuno más reciente del periodo, para la línea punteada.
    public var goalHours: Double?

    public var isEmpty: Bool { fastCount == 0 }
}

/// El historial de ayunos (#20): ordena, agrupa por semana y resume un
/// periodo. Es puro: la app le pasa los registros, el día de hoy y el
/// primer día de la semana del calendario de la persona.
public enum FastHistory {
    /// Los ayunos que ya terminaron, del más nuevo al más viejo.
    public static func pastFasts(_ records: [RecordSpec]) -> [PastFast] {
        records.compactMap(PastFast.init(record:)).sorted(by: newestFirst)
    }

    /// Las semanas con algún ayuno, de la más nueva a la más vieja.
    /// `firstWeekday` es como en `Calendar`: 1 es domingo y 2 es lunes.
    public static func weeks(_ fasts: [PastFast], firstWeekday: Int) -> [HistoryWeek] {
        let grouped = Dictionary(grouping: fasts) { weekStart(of: $0.day, firstWeekday: firstWeekday) }
        return grouped
            .map { start, fasts in
                HistoryWeek(start: start, end: start.adding(days: 6), fasts: fasts.sorted(by: newestFirst))
            }
            .sorted { $0.start > $1.start }
    }

    /// Resume los `days` días que terminan en `today` (incluido).
    public static func summary(_ fasts: [PastFast], days: Int, endingOn today: LocalDay) -> HistorySummary {
        let first = today.adding(days: -(days - 1))
        let inPeriod = fasts.filter { $0.day >= first && $0.day <= today }
        let byDay = Dictionary(grouping: inPeriod, by: \.day)

        let bars = (0..<days).map { offset -> HistoryDay in
            let day = first.adding(days: offset)
            let those = byDay[day] ?? []
            let fasted = those.filter(\.isFast)
            return HistoryDay(
                day: day,
                hours: fasted.reduce(0) { $0 + $1.duration } / 3600,
                goalHours: fasted.reduce(0) { $0 + $1.plannedDuration } / 3600,
                outcome: dayOutcome(those)
            )
        }

        let counted = inPeriod.filter(\.isFast)
        let total = counted.reduce(0) { $0 + $1.duration } / 3600
        return HistorySummary(
            days: bars,
            averageHours: counted.isEmpty ? nil : total / Double(counted.count),
            completedCount: counted.filter(\.isCompleted).count,
            fastCount: counted.count,
            totalHours: total,
            goalHours: counted.sorted(by: newestFirst).first.map { $0.plannedDuration / 3600 }
        )
    }

    /// El primer día de la semana de `day`.
    public static func weekStart(of day: LocalDay, firstWeekday: Int) -> LocalDay {
        day.adding(days: -((day.weekday - firstWeekday + 7) % 7))
    }

    /// Si un día tuvo más de un ayuno, manda el que menos cumplió: así la
    /// barra no esconde un "Terminé antes".
    static func dayOutcome(_ fasts: [PastFast]) -> HistoryDay.Outcome? {
        guard !fasts.isEmpty else { return nil }
        let fasted = fasts.filter(\.isFast)
        if fasted.isEmpty { return .notFasted }
        if fasted.contains(where: { $0.outcome == .endedEarly }) { return .endedEarly }
        if fasted.contains(where: { $0.outcome == .extra }) { return .extra }
        return .completed
    }

    /// Del más nuevo al más viejo: por día y, el mismo día, por inicio.
    static func newestFirst(_ lhs: PastFast, _ rhs: PastFast) -> Bool {
        if lhs.day != rhs.day { return lhs.day > rhs.day }
        if lhs.occurrence.start != rhs.occurrence.start { return lhs.occurrence.start > rhs.occurrence.start }
        return lhs.id > rhs.id
    }
}
