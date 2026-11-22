import Foundation

/// En qué momentos cambia lo que muestra un widget o una complicación
/// (#23, D-075). Un widget no se dibuja cada segundo: le entrega a iOS una
/// lista de "pantallas" con su hora y el sistema las cambia solo, aunque la
/// app esté cerrada. Cada pantalla se calcula con `TodayState.make`, que usa
/// `phase(at:)` (D-026).
///
/// Las horas son de dos tipos:
/// - **Exactas:** cada cambio de fase, el inicio y el fin de un "Hoy no
///   ayuno", el fin de "Ayunaste" (una hora después de cumplir) y la meta de
///   un ayuno abierto por "Sigo ayunando".
///   Ahí cambia el texto y no puede llegar tarde.
/// - **Cada `step`:** para que el arco y el sol del dial avancen. La cuenta
///   regresiva no las necesita: la cuenta el sistema con fechas.
public enum GlanceTimeline {
    /// Cada cuánto se mueve el dial.
    public static let step: TimeInterval = 10 * 60
    /// Hasta dónde se calculan pantallas. Al acabarse, WidgetKit pide otra
    /// lista y el widget la calcula del mismo snapshot, sin la app.
    public static let horizon: TimeInterval = 12 * 3600

    /// Las horas de las pantallas desde `now`, en orden y sin repetir. La
    /// primera es `now`.
    public static func dates(for timeline: FastingTimeline, from now: Date) -> [Date] {
        let end = now.addingTimeInterval(horizon)
        var dates: Set<Date> = [now]

        // Cada `step`, alineado al reloj (las :00, :10, :20...) para que dos
        // widgets muestren el mismo dial.
        var tick = (now.timeIntervalSinceReferenceDate / step).rounded(.down) * step + step
        while tick < end.timeIntervalSinceReferenceDate {
            dates.insert(Date(timeIntervalSinceReferenceDate: tick))
            tick += step
        }

        for transition in timeline.transitions(after: now, limit: 64) where transition.date < end {
            dates.insert(transition.date)
            // "Ayunaste" se queda una hora y luego es ventana normal.
            if transition.kind == .fastEnds {
                dates.insert(transition.date.addingTimeInterval(TodayState.continueOffer))
            }
        }

        // "Hoy no ayuno" no es un cambio de fase (`transitions` lo salta),
        // pero el widget sí cambia al empezar y al terminar el descanso.
        for occurrence in timeline.occurrences(in: DateInterval(start: now, end: end)) where occurrence.isSkipped {
            dates.insert(occurrence.plannedStart)
            dates.insert(occurrence.plannedEnd)
        }

        // Lo que depende de cómo está ahora y no es un cambio de fase.
        let state = TodayState.make(timeline: timeline, now: now)
        switch state.status {
        case .goalReached(let endedAt, _):
            dates.insert(endedAt.addingTimeInterval(TodayState.continueOffer))
        case .fasting(_, _, continuesPastPlan: true):
            // Con "Sigo ayunando" no hay fin: en la meta empiezan las horas extra.
            if let occurrence = state.occurrence {
                dates.insert(occurrence.start.addingTimeInterval(occurrence.plannedDuration))
            }
        default:
            break
        }

        return dates.filter { $0 >= now && $0 < end }.sorted()
    }
}
