import Foundation

/// Lo que muestra Hoy en un instante (#17, D-068). Se calcula de la línea de
/// tiempo y la hora; no guarda nada. La vista lo recalcula cada segundo, así
/// cambia de estado justo a la hora sin programar nada.
public struct TodayState: Equatable, Sendable {
    public enum Status: Equatable, Sendable {
        /// Ayunando. `isLastHour` en la última hora antes de la meta.
        /// `continuesPastPlan` si ya marcaste "Sigo ayunando" antes de llegar.
        case fasting(goal: Date, isLastHour: Bool, continuesPastPlan: Bool)
        /// Pasaste la meta con "Sigo ayunando": cuentan las horas extra (D-041).
        case extraHours(goal: Date)
        /// Acabas de cumplir el ayuno: durante `continueOffer` se ofrece
        /// "Sigo ayunando". Después es una ventana normal.
        case goalReached(endedAt: Date, windowUntil: Date)
        /// Ventana abierta hasta el siguiente ayuno.
        case window(until: Date)
        /// Todavía no ha habido ningún ayuno: el día en que creas tu horario.
        case firstFast(startsAt: Date)
        /// "Hoy no ayuno", durante las horas que habría durado.
        case restDay(until: Date)
        /// Ningún horario activo ni plan por delante.
        case noSchedule
    }

    public var status: Status
    /// El ayuno del que habla el estado: el que va, el que acaba de terminar,
    /// el que sigue el primer día o el del día de descanso.
    public var occurrence: FastOccurrence?
    /// Cuándo empieza el siguiente ayuno después del que se muestra.
    public var nextStart: Date?
    /// Cómo se dibuja el dial; `nil` sin horario.
    public var dial: TodayDial?

    /// Cuánto tiempo después de cumplir se ofrece "Sigo ayunando" en Hoy.
    /// Después sigue disponible desde la pestaña Ayuno (#18).
    public static let continueOffer: TimeInterval = 3600
    /// La última hora del ayuno.
    public static let lastHour: TimeInterval = 3600

    public init(status: Status, occurrence: FastOccurrence?, nextStart: Date?, dial: TodayDial?) {
        self.status = status
        self.occurrence = occurrence
        self.nextStart = nextStart
        self.dial = dial
    }

    /// El estado en `now`. Usa `phase(at:)`, la única función que decide la fase (D-026).
    public static func make(timeline: FastingTimeline, now: Date) -> TodayState {
        let calendar = timeline.calendar
        let phase = timeline.phase(at: now)
        switch phase {
        case .noSchedule:
            return TodayState(status: .noSchedule, occurrence: nil, nextStart: nil, dial: nil)

        case .fasting(let occurrence), .fastingExtended(let occurrence):
            let goal = occurrence.start.addingTimeInterval(occurrence.plannedDuration)
            let next = nextStart(after: occurrence.end ?? goal, in: timeline)
            let status: Status
            if occurrence.isOpenEnded, now >= goal {
                status = .extraHours(goal: goal)
            } else {
                let end = occurrence.end ?? goal
                status = .fasting(goal: end, isLastHour: end.timeIntervalSince(now) <= lastHour, continuesPastPlan: occurrence.isOpenEnded)
            }
            let dial = TodayDial(fasting: occurrence, goal: goal, now: now, nextStart: next, calendar: calendar)
            return TodayState(status: status, occurrence: occurrence, nextStart: next, dial: dial)

        case .restDay(let occurrence):
            let next = nextStart(after: occurrence.plannedEnd, in: timeline)
            let dial = TodayDial(pending: occurrence, now: now, calendar: calendar)
            return TodayState(status: .restDay(until: occurrence.plannedEnd), occurrence: occurrence, nextStart: next, dial: dial)

        case .window(let until, let after):
            guard let previous = after, let end = previous.end else {
                let upcoming = upcomingOccurrence(startingAt: until, in: timeline)
                let dial = upcoming.map { TodayDial(pending: $0, now: now, calendar: calendar) }
                return TodayState(status: .firstFast(startsAt: until), occurrence: upcoming, nextStart: until, dial: dial)
            }
            // Después de "Hoy no ayuno" no hay nada que celebrar: ventana normal.
            let reachedGoal = !previous.isSkipped && previous.recordStatus != .endedEarly && (previous.completion ?? 0) >= 1
            let status: Status = reachedGoal && now.timeIntervalSince(end) < continueOffer
                ? .goalReached(endedAt: end, windowUntil: until)
                : .window(until: until)
            let dial = TodayDial(window: previous, until: until, now: now, calendar: calendar)
            return TodayState(status: status, occurrence: previous, nextStart: until, dial: dial)
        }
    }

    /// El primer inicio de ayuno a partir de `date` (incluido).
    static func nextStart(after date: Date, in timeline: FastingTimeline) -> Date? {
        timeline.transitions(after: date.addingTimeInterval(-1), limit: 4)
            .first { $0.kind == .fastStarts && $0.date >= date }?
            .date
    }

    /// La ocurrencia que empieza exactamente en `start`.
    static func upcomingOccurrence(startingAt start: Date, in timeline: FastingTimeline) -> FastOccurrence? {
        timeline.transitions(after: start.addingTimeInterval(-1), limit: 4)
            .first { $0.kind == .fastStarts && $0.date == start }?
            .occurrence
    }
}

/// Cómo se dibuja el dial de Hoy, en minutos del día (medianoche = 0) de la
/// zona actual. Lo traduce a pantalla `TodayDialView`.
public struct TodayDial: Equatable, Sendable {
    /// Inicio del arco del ayuno.
    public var fastStartMinute: Double
    /// Largo del plan: hasta dónde llega el arco.
    public var fastMinutes: Double
    /// Parte recorrida del arco, de 0 a 1. El resto se ve al 28 %.
    public var fastProgress: Double
    /// Horas extra después de la meta (la estela dorada).
    public var extraMinutes: Double
    /// Inicio y largo de la línea de la ventana.
    public var windowStartMinute: Double
    public var windowMinutes: Double
    /// Parte de la ventana que ya pasó, de 0 a 1: se llena en ámbar.
    public var windowProgress: Double
    /// La hora actual: donde va el sol.
    public var nowMinute: Double

    public init(
        fastStartMinute: Double,
        fastMinutes: Double,
        fastProgress: Double,
        extraMinutes: Double,
        windowStartMinute: Double,
        windowMinutes: Double,
        windowProgress: Double,
        nowMinute: Double
    ) {
        self.fastStartMinute = fastStartMinute
        self.fastMinutes = fastMinutes
        self.fastProgress = fastProgress
        self.extraMinutes = extraMinutes
        self.windowStartMinute = windowStartMinute
        self.windowMinutes = windowMinutes
        self.windowProgress = windowProgress
        self.nowMinute = nowMinute
    }

    /// El dial cabe en un día: un ayuno de más de 24 h llena el aro.
    static let maxMinutes = Double(DialGeometry.minutesPerDay)

    /// Ayunando: el arco del plan con la parte recorrida; la ventana va del
    /// fin al siguiente inicio.
    init(fasting occurrence: FastOccurrence, goal: Date, now: Date, nextStart: Date?, calendar: Calendar) {
        let start = Self.minute(of: occurrence.start, in: calendar)
        let planned = min(occurrence.plannedDuration / 60, Self.maxMinutes)
        let elapsed = now.timeIntervalSince(occurrence.start) / 60
        let extra = max(0, now.timeIntervalSince(goal) / 60)
        let windowStart = start + planned
        let window = Self.windowLength(from: goal, to: nextStart, fastMinutes: planned)
        self.init(
            fastStartMinute: start,
            fastMinutes: planned,
            fastProgress: Self.fraction(elapsed, of: planned),
            extraMinutes: min(extra, Self.maxMinutes - planned),
            windowStartMinute: windowStart,
            windowMinutes: window,
            windowProgress: 0,
            nowMinute: Self.minute(of: now, in: calendar)
        )
    }

    /// Ventana: el ayuno anterior completo (o hasta donde llegó) y la
    /// ventana llenándose hasta el siguiente.
    init(window previous: FastOccurrence, until: Date, now: Date, calendar: Calendar) {
        let start = Self.minute(of: previous.start, in: calendar)
        let planned = min(previous.plannedDuration / 60, Self.maxMinutes)
        // Un "Hoy no ayuno" no se ayunó: el arco queda sin llenar.
        let done = previous.isSkipped ? 0 : (previous.duration ?? previous.plannedDuration) / 60
        let end = previous.end ?? previous.plannedEnd
        let windowTotal = until.timeIntervalSince(end) / 60
        self.init(
            fastStartMinute: start,
            fastMinutes: planned,
            fastProgress: Self.fraction(done, of: planned),
            extraMinutes: min(max(0, done - planned), Self.maxMinutes - planned),
            windowStartMinute: Self.minute(of: end, in: calendar),
            windowMinutes: min(windowTotal, Self.maxMinutes - min(done, Self.maxMinutes)),
            windowProgress: Self.fraction(now.timeIntervalSince(end) / 60, of: windowTotal),
            nowMinute: Self.minute(of: now, in: calendar)
        )
    }

    /// Un ayuno que todavía no empieza (el primero) o el de "Hoy no ayuno":
    /// todo el arco al 28 % y la ventana sin llenar.
    init(pending occurrence: FastOccurrence, now: Date, calendar: Calendar) {
        let start = Self.minute(of: occurrence.plannedStart, in: calendar)
        let planned = min(occurrence.plannedDuration / 60, Self.maxMinutes)
        self.init(
            fastStartMinute: start,
            fastMinutes: planned,
            fastProgress: 0,
            extraMinutes: 0,
            windowStartMinute: start + planned,
            windowMinutes: Self.maxMinutes - planned,
            windowProgress: 0,
            nowMinute: Self.minute(of: now, in: calendar)
        )
    }

    /// Minuto del día (con segundos como fracción) en la zona del calendario.
    static func minute(of date: Date, in calendar: Calendar) -> Double {
        let parts = calendar.dateComponents([.hour, .minute, .second], from: date)
        return Double((parts.hour ?? 0) * 60 + (parts.minute ?? 0)) + Double(parts.second ?? 0) / 60
    }

    static func fraction(_ value: Double, of total: Double) -> Double {
        guard total > 0 else { return 0 }
        return min(max(value / total, 0), 1)
    }

    /// Del fin del ayuno al siguiente inicio, sin pasar del resto del día.
    static func windowLength(from end: Date, to next: Date?, fastMinutes: Double) -> Double {
        let rest = maxMinutes - fastMinutes
        guard let next else { return rest }
        return min(max(0, next.timeIntervalSince(end) / 60), rest)
    }
}
