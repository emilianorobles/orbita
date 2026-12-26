import OrbitaCore
import OrbitaDesign
import SwiftUI

/// Lo que va dentro del dial: qué cuenta, el número grande y un detalle.
/// VoiceOver lo lee como un solo elemento, sin los segundos.
struct TodayReadout: View {
    let state: TodayState
    let now: Date

    var body: some View {
        let content = Self.content(for: state, now: now)
        VStack(spacing: OrbitaSpace.xs) {
            Text(verbatim: content.eyebrow)
                .orbitaText(.eyebrow)
                .multilineTextAlignment(.center)
                .onSkySecondary()
            if let interval = content.interval {
                let parts = Countdown.parts(interval, roundingUp: content.countsDown)
                HStack(alignment: .firstTextBaseline, spacing: 0) {
                    Text(verbatim: parts.main)
                        .orbitaText(.display)
                        .orbitaNumeric(value: interval.rounded())
                    if content.showsSeconds {
                        Text(verbatim: parts.seconds)
                            .font(.title2.weight(.semibold))
                            .monospacedDigit()
                            .orbitaNumeric(value: interval.rounded())
                            .onSkySecondary()
                    }
                }
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .onSkyPrimary()
            } else if let big = content.big {
                Text(verbatim: big)
                    .orbitaText(.display)
                    .onSkyPrimary()
            }
            if let detail = content.detail {
                Text(verbatim: detail)
                    .orbitaText(.footnote)
                    .multilineTextAlignment(.center)
                    .onSkySecondary()
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: content.eyebrow))
        .accessibilityValue(Text(verbatim: [content.spoken, content.detail].compactMap { $0 }.joined(separator: ". ")))
    }

    struct Content {
        var eyebrow: String
        /// Un tiempo que cuenta: se muestra como `h:mm` y `:ss`.
        var interval: TimeInterval?
        var countsDown = false
        var showsSeconds = true
        /// Un texto grande que no cuenta (una hora).
        var big: String?
        var detail: String?

        /// Para VoiceOver: "6 horas, 12 minutos" en lugar de "6:12:08".
        var spoken: String? {
            if let interval { return DialFormat.duration(minutes: Int(interval / 60)) }
            return big
        }
    }

    static func content(for state: TodayState, now: Date) -> Content {
        let start = state.occurrence?.start
        switch state.status {
        case .fasting(let goal, _, _):
            return Content(
                eyebrow: String(localized: "Faltan"),
                interval: goal.timeIntervalSince(now),
                countsDown: true,
                detail: String(localized: "Termina a las \(Self.time(goal))")
            )
        case .extraHours(let goal):
            let planned = state.occurrence?.plannedDuration ?? 0
            let extra = DialFormat.duration(minutes: Int(now.timeIntervalSince(goal) / 60), width: .abbreviated)
            return Content(
                eyebrow: String(localized: "Llevas"),
                interval: now.timeIntervalSince(start ?? goal),
                detail: String(localized: "Meta \(DialFormat.duration(minutes: Int(planned / 60), width: .abbreviated)) · +\(extra) extra")
            )
        case .goalReached(let endedAt, _):
            return Content(
                eyebrow: String(localized: "Ayunaste"),
                interval: state.occurrence?.duration ?? 0,
                showsSeconds: false,
                detail: String(localized: "Tu ventana abrió a las \(Self.time(endedAt))")
            )
        case .window(let until):
            return Content(
                eyebrow: String(localized: "Tu ayuno empieza en"),
                interval: until.timeIntervalSince(now),
                countsDown: true,
                detail: Self.when(until, now: now)
            )
        case .firstFast(let startsAt):
            return Content(
                eyebrow: String(localized: "Tu primer ayuno en"),
                interval: startsAt.timeIntervalSince(now),
                countsDown: true,
                detail: Self.when(startsAt, now: now)
            )
        case .restDay:
            guard let next = state.nextStart else {
                return Content(eyebrow: String(localized: "Sin ayuno hoy"))
            }
            return Content(
                eyebrow: String(localized: "Siguiente ayuno"),
                big: Self.time(next),
                detail: Self.day(next)
            )
        case .noSchedule:
            return Content(
                eyebrow: String(localized: "Sin horario activo"),
                detail: String(localized: "Activa un horario para volver a ayunar.")
            )
        }
    }

    // MARK: - Fechas

    static func time(_ date: Date) -> String {
        date.formatted(date: .omitted, time: .shortened)
    }

    /// "Hoy a las 20:00", "Mañana a las 20:00" o "El lunes a las 20:00".
    static func when(_ date: Date, now: Date) -> String {
        let calendar = Calendar.current
        let time = time(date)
        if calendar.isDate(date, inSameDayAs: now) { return String(localized: "Hoy a las \(time)") }
        if let tomorrow = calendar.date(byAdding: .day, value: 1, to: now), calendar.isDate(date, inSameDayAs: tomorrow) {
            return String(localized: "Mañana a las \(time)")
        }
        return String(localized: "El \(date.formatted(.dateTime.weekday(.wide))) a las \(time)")
    }

    /// "Hoy", "Mañana" o el día de la semana.
    static func day(_ date: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(date) { return String(localized: "Hoy") }
        if calendar.isDateInTomorrow(date) { return String(localized: "Mañana") }
        return date.formatted(.dateTime.weekday(.wide))
    }
}

/// Un tiempo como reloj: "6:12" y ":08".
enum Countdown {
    /// La cuenta regresiva redondea hacia arriba (llega a 0:00:00 justo a la
    /// hora); lo que ya pasó, hacia abajo.
    static func parts(_ interval: TimeInterval, roundingUp: Bool) -> (main: String, seconds: String) {
        let total = max(0, Int(interval.rounded(roundingUp ? .up : .down)))
        let hours = total / 3600, minutes = total % 3600 / 60, seconds = total % 60
        return ("\(hours):" + Self.twoDigits(minutes), ":" + Self.twoDigits(seconds))
    }

    private static func twoDigits(_ value: Int) -> String {
        value < 10 ? "0\(value)" : "\(value)"
    }
}

/// Lo que va debajo del dial: una línea de contexto y, si toca, la acción.
struct TodayActions: View {
    let state: TodayState
    let model: TodayModel
    let now: Date

    var body: some View {
        VStack(spacing: OrbitaSpace.m) {
            if model.actionFailed {
                Notice(Text("No se pudo guardar el cambio"), detail: Text("Intenta de nuevo."))
            }
            if let note {
                Text(verbatim: note)
                    .orbitaText(.body)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .onSkySecondary()
            }
            action
        }
        .disabled(model.isWorking)
    }

    private var note: String? {
        let occurrence = state.occurrence
        switch state.status {
        case .fasting(_, _, let continues):
            guard let occurrence else { return nil }
            let elapsed = DialFormat.duration(minutes: Int(now.timeIntervalSince(occurrence.start) / 60), width: .abbreviated)
            let planned = DialFormat.duration(minutes: Int(occurrence.plannedDuration / 60), width: .abbreviated)
            return continues
                ? String(localized: "Llevas \(elapsed) de \(planned). Seguirás después de la meta.")
                : String(localized: "Llevas \(elapsed) de \(planned).")
        case .extraHours:
            return String(localized: "Cada hora extra cuenta. Terminar no quita nada.")
        case .goalReached:
            return String(localized: "¿Sigues sin comer? Las horas extra también cuentan.")
        case .window:
            // Un "Hoy no ayuno" ocupa sus horas en la línea de tiempo, pero no se ayunó.
            guard let occurrence, !occurrence.isSkipped, let duration = occurrence.duration else { return nil }
            return String(localized: "Tu último ayuno: \(DialFormat.duration(minutes: Int(duration / 60), width: .abbreviated)).")
        case .firstFast:
            return String(localized: "Cuando empiece, el arco se irá llenando.")
        case .restDay:
            return String(localized: "Hoy no ayunas y tu racha sigue intacta.")
        case .noSchedule:
            return nil
        }
    }

    @ViewBuilder
    private var action: some View {
        if let slotKey = state.occurrence?.slotKey {
            switch state.status {
            case .extraHours:
                PrimaryButton(Text("Terminar ayuno")) {
                    Task { await model.endFast(slotKey) }
                }
            case .goalReached:
                PrimaryButton(Text("Sigo ayunando")) {
                    Task { await model.continuePastPlan(slotKey) }
                }
            case .restDay:
                SecondaryButtonOnSky(Text("Ayunar hoy de todos modos")) {
                    Task { await model.unskip(slotKey) }
                }
            default:
                EmptyView()
            }
        }
    }
}
