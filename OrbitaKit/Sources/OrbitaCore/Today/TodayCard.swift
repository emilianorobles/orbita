import Foundation

/// Qué muestra la tarjeta del panel de Hoy (#97, D-082). Regla pura: sale del
/// estado, la línea de tiempo y la hora, y no guarda nada.
///
/// Dice lo que el dial no dice: el dial cuenta hacia el siguiente cambio, así
/// que la tarjeta no repite esa hora.
public enum TodayCard: Equatable, Sendable {
    /// Ayunando: el siguiente hito del cuerpo y a qué hora cae.
    case nextMilestone(BodyMilestone, at: Date)
    /// Ayunando sin hitos pendientes antes de la meta: el último que alcanzaste.
    case currentMilestone(BodyMilestone, since: Date)
    /// Tus horas, en orden de lectura.
    case hours(Subject, [Entry])
    /// No hay ayuno por delante: invita a revisar los horarios.
    case schedules

    /// De qué ayuno hablan las horas (el título de la tarjeta).
    public enum Subject: Equatable, Sendable {
        /// El que va, con horas extra.
        case current
        /// El que acaba de terminar y el que sigue.
        case lastAndNext
        /// El primero de todos.
        case first
        /// El que sigue.
        case next
    }

    public enum Entry: Hashable, Sendable {
        case start(Date)
        case end(Date)
        case goal(Date)
        /// Cuándo empieza el siguiente ayuno.
        case nextStart(Date)
        /// La meta del siguiente ayuno.
        case nextGoal(Date)
        /// Cuánto dura el plan, en segundos.
        case duration(TimeInterval)
    }

    /// La tarjeta que toca en `now`. `state` es el de esa misma hora.
    public static func make(state: TodayState, timeline: FastingTimeline, now: Date) -> TodayCard {
        let next = state.nextStart.flatMap { TodayState.upcomingOccurrence(startingAt: $0, in: timeline) }
        switch state.status {
        case .fasting:
            guard let occurrence = state.occurrence else { return .schedules }
            return milestone(of: occurrence, now: now)

        case .extraHours(let goal):
            guard let occurrence = state.occurrence else { return .schedules }
            let following = nextStart(ifEnding: occurrence, at: now, in: timeline)
            return .hours(.current, [.start(occurrence.start), .goal(goal)] + (following.map { [.nextStart($0)] } ?? []))

        case .goalReached:
            // La meta es la hora en que abrió la ventana: ya la dice el dial.
            guard let occurrence = state.occurrence else { return upcoming(next) }
            return .hours(.lastAndNext, [.start(occurrence.start)]
                + (state.nextStart.map { [.nextStart($0)] } ?? [])
                + (next.map { [.nextGoal($0.plannedEnd)] } ?? []))

        case .window:
            // Un "Hoy no ayuno" no se ayunó: no tiene horas que contar.
            guard let occurrence = state.occurrence, let end = occurrence.end, !occurrence.isSkipped else { return upcoming(next) }
            return .hours(.lastAndNext, [.start(occurrence.start), .end(end)] + (next.map { [.nextGoal($0.plannedEnd)] } ?? []))

        case .firstFast:
            guard let first = state.occurrence else { return .schedules }
            let following = TodayState.nextStart(after: first.plannedEnd, in: timeline)
            return .hours(.first, [.goal(first.plannedEnd), .duration(first.plannedDuration)] + (following.map { [.nextStart($0)] } ?? []))

        case .restDay:
            return upcoming(next)

        case .noSchedule:
            return .schedules
        }
    }

    /// Un ayuno abierto absorbe al siguiente (D-027), así que la línea de
    /// tiempo no tiene uno. Se calcula el que habría si terminaras en `now`;
    /// `nil` si empezaría en ese mismo momento.
    private static func nextStart(ifEnding open: FastOccurrence, at now: Date, in timeline: FastingTimeline) -> Date? {
        let records = timeline.records.map { record in
            guard record.slotKey == open.slotKey else { return record }
            var ended = record
            ended.actualEnd = now
            return ended
        }
        let ended = FastingTimeline(schedules: timeline.schedules, oneOffs: timeline.oneOffs, records: records, calendar: timeline.calendar)
        return TodayState.nextStart(after: now, in: ended).flatMap { $0 > now ? $0 : nil }
    }

    /// El siguiente hito del cuerpo; la meta no cuenta, porque ya la dice el dial.
    private static func milestone(of occurrence: FastOccurrence, now: Date) -> TodayCard {
        let body = BodyTimeline
            .milestones(planned: occurrence.plannedDuration, elapsed: now.timeIntervalSince(occurrence.start))
            .filter { $0.kind != .goal }
        if let next = body.first(where: { !$0.isReached }) {
            return .nextMilestone(next, at: occurrence.start.addingTimeInterval(next.offset))
        }
        guard let current = body.last else { return .schedules }
        return .currentMilestone(current, since: occurrence.start.addingTimeInterval(current.offset))
    }

    /// El dial ya dice cuándo empieza: aquí van su meta y su duración.
    private static func upcoming(_ next: FastOccurrence?) -> TodayCard {
        guard let next else { return .schedules }
        return .hours(.next, [.goal(next.plannedEnd), .duration(next.plannedDuration)])
    }
}
