import Foundation
import OrbitaCore

/// Lo que muestra un widget del ayuno en una pantalla del timeline (#23,
/// D-075). Sale de `TodayState`, el mismo estado que Hoy, así que widget y
/// app nunca se contradicen. La cuenta regresiva no es un número fijo: es
/// un rango de fechas que el sistema cuenta solo (`GlanceTimer`).
public struct FastGlance: Equatable, Sendable {
    public enum Kind: Equatable, Sendable {
        case fasting
        case extraHours
        case goalReached
        case window
        case firstFast
        case restDay
        case noSchedule
        /// No hay snapshot (la app nunca publicó) o es de una versión más nueva.
        case needsApp
    }

    public var kind: Kind
    /// La cifra que cuenta sola; `nil` si la cifra es fija o no hay.
    public var timer: GlanceTimer?
    /// Duración fija en horas y minutos ("16:00" al cumplir).
    public var fixedDuration: TimeInterval?
    /// La hora de la que habla el detalle: fin del ayuno, inicio del siguiente...
    public var target: Date?
    /// Del inicio al fin de lo que se está llenando, para los medidores.
    public var progress: ClosedRange<Date>?
    /// La meta del ayuno, para "Meta 16 h cumplida".
    public var plannedDuration: TimeInterval?
    public var dial: TodayDial?
    /// Qué tan avanzado va el ayuno al dibujar esta pantalla, para el cielo.
    public var fastProgress: Double?

    public init(
        kind: Kind,
        timer: GlanceTimer? = nil,
        fixedDuration: TimeInterval? = nil,
        target: Date? = nil,
        progress: ClosedRange<Date>? = nil,
        plannedDuration: TimeInterval? = nil,
        dial: TodayDial? = nil,
        fastProgress: Double? = nil
    ) {
        self.kind = kind
        self.timer = timer
        self.fixedDuration = fixedDuration
        self.target = target
        self.progress = progress
        self.plannedDuration = plannedDuration
        self.dial = dial
        self.fastProgress = fastProgress
    }

    public static let needsApp = FastGlance(kind: .needsApp)

    /// La pantalla de `state` dibujada a las `date`.
    public init(state: TodayState, at date: Date) {
        let occurrence = state.occurrence
        switch state.status {
        case .fasting(let goal, _, _):
            let start = occurrence?.start ?? date
            self.init(
                kind: .fasting,
                timer: .countdown(from: start, to: goal, now: date),
                target: goal,
                progress: Self.range(start, goal),
                plannedDuration: occurrence?.plannedDuration,
                dial: state.dial,
                fastProgress: Self.fraction(from: start, to: goal, at: date)
            )
        case .extraHours(let goal):
            let start = occurrence?.start ?? goal
            self.init(
                kind: .extraHours,
                timer: .elapsed(since: start),
                target: goal,
                plannedDuration: occurrence?.plannedDuration,
                dial: state.dial,
                fastProgress: 1
            )
        case .goalReached(let endedAt, let windowUntil):
            self.init(
                kind: .goalReached,
                fixedDuration: occurrence?.duration,
                target: windowUntil,
                progress: Self.range(endedAt, windowUntil),
                plannedDuration: occurrence?.plannedDuration,
                dial: state.dial
            )
        case .window(let until):
            let opened = occurrence?.end ?? occurrence?.plannedEnd ?? date
            self.init(
                kind: .window,
                timer: .countdown(from: opened, to: until, now: date),
                target: until,
                progress: Self.range(opened, until),
                dial: state.dial
            )
        case .firstFast(let startsAt):
            self.init(kind: .firstFast, timer: .countdown(from: date, to: startsAt, now: date), target: startsAt, dial: state.dial)
        case .restDay(let until):
            self.init(kind: .restDay, target: state.nextStart ?? until, dial: state.dial)
        case .noSchedule:
            self.init(kind: .noSchedule)
        }
    }

    /// Qué parte de `progress` ya pasó a las `date`, de 0 a 1.
    public func progressFraction(at date: Date) -> Double? {
        guard let progress else { return nil }
        let total = progress.upperBound.timeIntervalSince(progress.lowerBound)
        guard total > 0 else { return 1 }
        return min(1, max(0, date.timeIntervalSince(progress.lowerBound) / total))
    }

    /// ¿Es una noche de ayuno? Define el cielo y el símbolo.
    public var isFasting: Bool { kind == .fasting || kind == .extraHours }

    private static func range(_ start: Date, _ end: Date) -> ClosedRange<Date>? {
        start < end ? start...end : nil
    }

    private static func fraction(from start: Date, to end: Date, at date: Date) -> Double {
        let total = end.timeIntervalSince(start)
        guard total > 0 else { return 1 }
        return min(1, max(0, date.timeIntervalSince(start) / total))
    }
}

/// Una cifra que el sistema cuenta solo, sin recargar el widget
/// [Docs Apple: `SystemFormatStyle.Timer`, iOS 18, watchOS 11].
public struct GlanceTimer: Equatable, Sendable {
    public var range: Range<Date>
    public var countsDown: Bool

    /// Cuenta hacia `end`. El rango empieza en `start` o antes de `now`, para
    /// que el sistema siempre tenga de dónde contar.
    public static func countdown(from start: Date, to end: Date, now: Date) -> GlanceTimer {
        let lower = min(start, now)
        return GlanceTimer(range: lower..<max(end, lower.addingTimeInterval(1)), countsDown: true)
    }

    /// Cuenta desde `start` (las horas que llevas).
    public static func elapsed(since start: Date) -> GlanceTimer {
        GlanceTimer(range: start..<start.addingTimeInterval(elapsedLimit), countsDown: false)
    }

    /// Hasta dónde cuenta hacia arriba: una semana basta para un ayuno.
    static let elapsedLimit: TimeInterval = 7 * 86_400
}
