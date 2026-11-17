import Foundation

/// Un ajuste del día que la pestaña Ayuno puede ofrecer en un instante
/// (#18, D-007, D-008, D-041, D-070). Cada uno corresponde a un comando.
public enum FastAdjustment: Hashable, Sendable {
    /// "Empecé más tarde": el inicio real, entre `earliest` (el del plan) y
    /// ahora. `current` es el inicio que tiene hoy.
    case startedLate(slotKey: String, earliest: Date, current: Date)
    /// "Terminar ahora": qué fracción del plan llevas (0.85 = 85 %).
    case endNow(slotKey: String, credit: Double)
    /// "Hoy no ayuno" para el ayuno en curso o el que empieza hoy.
    case skip(slotKey: String)
    /// Deshacer "Hoy no ayuno".
    case unskip(slotKey: String)
    /// "Sigo ayunando" después de cumplir la meta.
    case continuePastPlan(slotKey: String)
    /// Terminar las horas extra.
    case endExtra(slotKey: String)
}

extension FastAdjustment: Identifiable {
    /// Qué ajuste es y de qué ayuno, sin los datos que cambian cada segundo
    /// (el crédito de "Terminar ahora"). Las vistas lo usan como identidad:
    /// si cambiara cada segundo, SwiftUI reharía la fila y cerraría lo que
    /// tenga abierto encima.
    public var id: String {
        switch self {
        case .startedLate(let key, _, _): "startedLate-\(key)"
        case .endNow(let key, _): "endNow-\(key)"
        case .skip(let key): "skip-\(key)"
        case .unskip(let key): "unskip-\(key)"
        case .continuePastPlan(let key): "continuePastPlan-\(key)"
        case .endExtra(let key): "endExtra-\(key)"
        }
    }
}

extension FastAdjustment {
    /// Los ajustes que aplican en `now`, en el orden en que se muestran.
    ///
    /// - Ayunando: empecé más tarde, terminar ahora y hoy no ayuno.
    /// - Horas extra: terminar.
    /// - Ventana después de cumplir la meta: sigo ayunando (D-041).
    /// - Antes de un ayuno que empieza hoy: hoy no ayuno, o deshacerlo.
    /// - Día de descanso: deshacerlo mientras dure.
    public static func available(for state: TodayState, timeline: FastingTimeline, now: Date) -> [FastAdjustment] {
        var result: [FastAdjustment] = []
        switch state.status {
        case .fasting:
            guard let occurrence = state.occurrence else { break }
            let planned = occurrence.plannedDuration
            let credit = planned > 0 ? min(1, max(0, now.timeIntervalSince(occurrence.start) / planned)) : 0
            result = [
                .startedLate(slotKey: occurrence.slotKey, earliest: occurrence.plannedStart, current: occurrence.start),
                .endNow(slotKey: occurrence.slotKey, credit: credit),
                .skip(slotKey: occurrence.slotKey),
            ]
        case .extraHours:
            if let occurrence = state.occurrence { result = [.endExtra(slotKey: occurrence.slotKey)] }
        case .restDay:
            if let occurrence = state.occurrence { result = [.unskip(slotKey: occurrence.slotKey)] }
        case .goalReached, .window:
            if let previous = state.occurrence, previous.recordStatus != .endedEarly, !previous.isSkipped,
               (previous.completion ?? 0) >= 1 {
                result = [.continuePastPlan(slotKey: previous.slotKey)]
            }
            result += upcoming(in: timeline, now: now)
        case .firstFast:
            result = upcoming(in: timeline, now: now)
        case .noSchedule:
            break
        }
        return result
    }

    /// "Hoy no ayuno" (o deshacerlo) para el ayuno que empieza más tarde hoy.
    /// El de mañana no se ofrece: todavía no es "hoy".
    private static func upcoming(in timeline: FastingTimeline, now: Date) -> [FastAdjustment] {
        let day = DateInterval(start: now, duration: 86_400)
        guard let next = timeline.occurrences(in: day)
            .filter({ $0.plannedStart > now })
            .min(by: { $0.plannedStart < $1.plannedStart }),
            timeline.calendar.isDate(next.plannedStart, inSameDayAs: now)
        else { return [] }
        return [next.isSkipped ? .unskip(slotKey: next.slotKey) : .skip(slotKey: next.slotKey)]
    }
}
