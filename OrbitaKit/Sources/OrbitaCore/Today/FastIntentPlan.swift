import Foundation

/// Qué hace un App Intent del ayuno en un instante (#25, PLAN §7.5, D-077):
/// el ajuste que corresponde o por qué no aplica.
///
/// Usa la misma regla que la pestaña Ayuno (`FastAdjustment.available`), así
/// que Atajos, Siri, la Live Activity y la app nunca ofrecen cosas distintas.
/// Cuando no aplica, el intent responde con un texto claro en vez de un
/// error (D-012: informar, no bloquear).
public enum FastIntentPlan {
    /// Lo que pide el intent.
    public enum Action: Hashable, Sendable {
        /// "Terminar el ayuno": antes de la meta o al acabar las horas extra.
        case endNow
        /// "Empecé más tarde" a la hora `at` (`nil` = ahora).
        case startedLate(at: Date?)
        /// "Hoy no ayuno" para el ayuno en curso o el que empieza hoy.
        case skipToday
    }

    /// El resultado: un comando que correr o una explicación.
    public enum Outcome: Hashable, Sendable {
        // Comandos (los mismos de la pestaña Ayuno, D-065).
        /// `endFast` antes de la meta: llevas `credit` del plan (0.85 = 85 %).
        case endFast(slotKey: String, at: Date, credit: Double)
        /// `endFast` al terminar las horas extra, `extra` después de la meta.
        case endExtra(slotKey: String, at: Date, extra: TimeInterval)
        /// `startedLate` con el inicio en `at`.
        case startedLate(slotKey: String, at: Date)
        /// `skip`. `isOngoing` si el ayuno ya iba; si no, empezaba a las `start`.
        case skip(slotKey: String, isOngoing: Bool, start: Date)

        // Explicaciones, sin tocar la base.
        /// No hay ayuno en curso; el siguiente empieza a las `nextStart`.
        case notFasting(nextStart: Date?)
        /// "Empecé más tarde" antes de que el ayuno empiece (como el aviso, D-072).
        case notStartedYet(start: Date)
        /// La hora pedida está fuera de lo posible: entre el inicio del plan y ahora.
        case startOutOfRange(earliest: Date, latest: Date)
        /// El ayuno ya pasó su meta: el inicio se corrige en Historial (D-073).
        case pastGoal
        /// Hoy ya es día de descanso, hasta las `until`.
        case alreadyRestDay(until: Date)
        /// Hoy ya no hay ayuno por empezar; el siguiente es a las `nextStart`.
        case nothingToSkip(nextStart: Date?)
        /// Ningún horario activo.
        case noSchedule

        /// Si cambia la base (y por tanto hay que publicar después).
        public var runsCommand: Bool {
            switch self {
            case .endFast, .endExtra, .startedLate, .skip: true
            default: false
            }
        }
    }

    /// Qué corresponde a `action` en `now`.
    public static func resolve(_ action: Action, timeline: FastingTimeline, now: Date) -> Outcome {
        let state = TodayState.make(timeline: timeline, now: now)
        if case .noSchedule = state.status { return .noSchedule }
        let available = FastAdjustment.available(for: state, timeline: timeline, now: now)

        switch action {
        case .endNow:
            for adjustment in available {
                switch adjustment {
                case .endNow(let slotKey, let credit):
                    return .endFast(slotKey: slotKey, at: now, credit: credit)
                case .endExtra(let slotKey):
                    guard case .extraHours(let goal) = state.status else { continue }
                    return .endExtra(slotKey: slotKey, at: now, extra: now.timeIntervalSince(goal))
                default:
                    continue
                }
            }
            return .notFasting(nextStart: state.nextStart)

        case .startedLate(let requested):
            for case .startedLate(let slotKey, let earliest, _) in available {
                let at = requested ?? now
                guard at >= earliest, at <= now else {
                    return .startOutOfRange(earliest: earliest, latest: now)
                }
                return .startedLate(slotKey: slotKey, at: at)
            }
            switch state.status {
            case .extraHours:
                return .pastGoal
            case .restDay(let until):
                return .alreadyRestDay(until: until)
            default:
                guard let next = state.nextStart else { return .notFasting(nextStart: nil) }
                return .notStartedYet(start: next)
            }

        case .skipToday:
            for adjustment in available {
                switch adjustment {
                case .skip(let slotKey):
                    if case .fasting = state.status, let occurrence = state.occurrence, occurrence.slotKey == slotKey {
                        return .skip(slotKey: slotKey, isOngoing: true, start: occurrence.start)
                    }
                    guard let start = upcomingStart(slotKey: slotKey, timeline: timeline, now: now) else { continue }
                    return .skip(slotKey: slotKey, isOngoing: false, start: start)
                case .unskip(let slotKey):
                    if case .restDay(let until) = state.status { return .alreadyRestDay(until: until) }
                    let until = upcomingEnd(slotKey: slotKey, timeline: timeline, now: now)
                    return .alreadyRestDay(until: until ?? now)
                default:
                    continue
                }
            }
            if case .restDay(let until) = state.status { return .alreadyRestDay(until: until) }
            return .nothingToSkip(nextStart: state.nextStart)
        }
    }

    /// El ayuno de hoy que todavía no empieza, por su llave.
    private static func upcoming(slotKey: String, timeline: FastingTimeline, now: Date) -> FastOccurrence? {
        timeline.occurrences(in: DateInterval(start: now, duration: 86_400)).first { $0.slotKey == slotKey }
    }

    private static func upcomingStart(slotKey: String, timeline: FastingTimeline, now: Date) -> Date? {
        upcoming(slotKey: slotKey, timeline: timeline, now: now)?.plannedStart
    }

    private static func upcomingEnd(slotKey: String, timeline: FastingTimeline, now: Date) -> Date? {
        upcoming(slotKey: slotKey, timeline: timeline, now: now)?.plannedEnd
    }
}
