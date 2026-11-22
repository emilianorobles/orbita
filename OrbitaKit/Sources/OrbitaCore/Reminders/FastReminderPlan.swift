import Foundation

/// Qué avisos del ayuno tocan desde ahora (PLAN §7.4, D-032, D-064, D-072).
///
/// Lee los cambios de fase de `FastingTimeline` y da la lista deseada, ya en
/// orden y dentro del tope. Es puro: la hora llega como parámetro y no sabe
/// nada de `UserNotifications`.
public enum FastReminderPlan {
    public struct Options: Hashable, Sendable {
        /// Hasta dónde se programa: 7 días (D-064).
        public var window: TimeInterval
        /// Tope propio de pendientes. iOS acepta 64 pero, al pasarse, descarta
        /// en silencio los más próximos (S7).
        public var cap: Int
        /// Cuánto antes avisan "Última llamada" y "Tu ventana abre pronto".
        public var lead: TimeInterval
        /// Los cambios cuyo aviso de 30 min ya da una Live Activity (D-031,
        /// D-076): de esos no sale "Última llamada" ni "Tu ventana abre
        /// pronto". Es por cambio y no un sí o no general: solo hay 4
        /// actividades programadas a la vez (unos dos días) y los cambios que
        /// siguen los avisan las notificaciones.
        public var liveActivityCovers: Set<LiveActivityPlan.Key>

        public init(
            window: TimeInterval = 7 * 86_400,
            cap: Int = 48,
            lead: TimeInterval = 30 * 60,
            liveActivityCovers: Set<LiveActivityPlan.Key> = []
        ) {
            self.window = window
            self.cap = cap
            self.lead = lead
            self.liveActivityCovers = liveActivityCovers
        }
    }

    /// Los avisos que deben quedar programados, del más próximo al más lejano.
    ///
    /// - Por cada ayuno: "Última llamada" (`lead` antes de empezar) y "Tu
    ///   ventana abre pronto" (`lead` antes de terminar) solo si la Live
    ///   Activity de ese cambio no los da; "¡Ayuno completo!" siempre, a la hora del fin.
    /// - Nada que ya pasó, nada de los días de "Hoy no ayuno" y nada del fin
    ///   de un ayuno abierto con "Sigo ayunando" (no tiene fin todavía).
    /// - Si salen más que `cap`, se quitan los más lejanos.
    public static func reminders(for timeline: FastingTimeline, now: Date, options: Options = Options()) -> [Reminder] {
        guard options.cap > 0 else { return [] }
        let horizon = now.addingTimeInterval(options.window)
        // Cada cambio da como mucho un aviso de inicio o dos de fin; con dos
        // cambios por ayuno, `cap` cambios alcanzan para llenar el tope.
        let transitions = timeline.transitions(after: now, limit: options.cap * 2)

        var result: [Reminder] = []
        for transition in transitions where transition.date.addingTimeInterval(-options.lead) <= horizon {
            let occurrence = transition.occurrence
            guard let end = occurrence.end else { continue }
            switch transition.kind {
            case .fastStarts:
                guard !options.liveActivityCovers.contains(.init(kind: .fastStarts, date: transition.date)) else { continue }
                result.append(reminder(.lastCall, at: occurrence.start.addingTimeInterval(-options.lead), for: occurrence, end: end, in: timeline.calendar))
            case .fastEnds:
                if !options.liveActivityCovers.contains(.init(kind: .fastEnds, date: transition.date)) {
                    // Un ayuno que empezó tan tarde que su fin queda a menos de
                    // `lead` de su inicio no lleva este aviso: sonaría antes de empezar.
                    let soon = end.addingTimeInterval(-options.lead)
                    if soon > occurrence.start {
                        result.append(reminder(.windowSoon, at: soon, for: occurrence, end: end, in: timeline.calendar))
                    }
                }
                result.append(reminder(.fastComplete, at: end, for: occurrence, end: end, in: timeline.calendar))
            }
        }

        let upcoming = result
            .filter { $0.fireDate > now && $0.fireDate <= horizon }
            .sorted { ($0.fireDate, $0.id) < ($1.fireDate, $1.id) }
        return Array(upcoming.prefix(options.cap))
    }

    // MARK: - Detalle

    private static func reminder(_ kind: Reminder.Kind, at date: Date, for occurrence: FastOccurrence, end: Date, in calendar: Calendar) -> Reminder {
        Reminder(
            id: Reminder.id(kind, slotKey: occurrence.slotKey),
            kind: kind,
            fireDate: date,
            timing: timing(for: occurrence, at: date, in: calendar),
            slotKey: occurrence.slotKey,
            fastStart: occurrence.start,
            fastEnd: end
        )
    }

    /// Solo un ayuno de horario que todavía no se asienta es flotante: sigue
    /// la hora de reloj del lugar donde estés (D-024). Uno fijado o asentado
    /// (D-059) y un plan de una vez ya tienen un instante absoluto.
    static func timing(for occurrence: FastOccurrence, at date: Date, in calendar: Calendar) -> Reminder.Timing {
        guard case .schedule = occurrence.origin, occurrence.recordStatus == nil else { return .absolute }
        return .floating(calendar.dateComponents([.year, .month, .day, .hour, .minute, .second], from: date))
    }
}
