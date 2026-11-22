import OrbitaCore
import SwiftUI
// `AccessoryWidgetBackground` y `widgetRenderingMode` viven en WidgetKit [Docs Apple].
import WidgetKit

// Las vistas de los widgets del ayuno (#23, D-075), en `OrbitaDesign` para
// que las usen los widgets del iPhone, la galería de Debug y, después, las
// complicaciones del watch (#53). No ponen su fondo: el widget lo pone con
// `containerBackground` y la galería con `FastGlanceSky`.

/// Hasta dónde crece el texto en un widget: el espacio es fijo y la cuenta
/// no se puede reacomodar (D-075). Los tamaños de accesibilidad se ven en la app.
public enum GlanceText {
    public static let largestSize: DynamicTypeSize = .xxLarge

    /// Qué tan chicos van los segundos en cada widget.
    public struct Seconds: Sendable, Equatable {
        public var center: GlanceTimerStyle.SecondsSize
        public var circular: GlanceTimerStyle.SecondsSize
        public var rectangular: GlanceTimerStyle.SecondsSize

        /// Horas y minutos grandes, segundos en chico (D-075).
        public static let small = Seconds(center: .footnote, circular: .caption2, rectangular: .footnote)
    }
}

extension EnvironmentValues {
    /// Los segundos de la cuenta en chico; `nil`, todo del mismo tamaño. La
    /// galería de Debug lo cambia para comparar.
    @Entry public var glanceSeconds: GlanceText.Seconds? = .small
}

// MARK: - Cielo

/// El cielo de fondo: de noche mientras ayunas, de día en la ventana.
public struct FastGlanceSky: View {
    private let glance: FastGlance

    public init(_ glance: FastGlance) {
        self.glance = glance
    }

    public var body: some View {
        SkyView(phase: glance.isFasting ? .fasting(progress: glance.fastProgress ?? 0) : .window)
    }
}

// MARK: - Pequeño

/// Pequeño de inicio: el dial compacto con la cuenta en el centro.
public struct FastGlanceSmall: View {
    private let glance: FastGlance
    private let now: Date
    @Environment(\.widgetRenderingMode) private var renderingMode

    public init(_ glance: FastGlance, now: Date) {
        self.glance = glance
        self.now = now
    }

    public var body: some View {
        Group {
            if let dial = glance.dial {
                TodayDialView(dial: dial, style: .compact(glows: renderingMode == .fullColor)) {
                    GlanceCenter(glance: glance, now: now)
                }
            } else {
                GlanceMessage(glance: glance, now: now)
            }
        }
        .dynamicTypeSize(...GlanceText.largestSize)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Mediano

/// Mediano de inicio: el dial y, al lado, qué pasa y cuándo cambia.
public struct FastGlanceMedium: View {
    private let glance: FastGlance
    private let now: Date
    @Environment(\.widgetRenderingMode) private var renderingMode

    public init(_ glance: FastGlance, now: Date) {
        self.glance = glance
        self.now = now
    }

    public var body: some View {
        content.dynamicTypeSize(...GlanceText.largestSize)
    }

    @ViewBuilder
    private var content: some View {
        if let dial = glance.dial {
            HStack(spacing: OrbitaSpace.l) {
                TodayDialView(dial: dial, style: .compact(glows: renderingMode == .fullColor)) {
                    GlanceCenter(glance: glance, now: now)
                }
                VStack(alignment: .leading, spacing: OrbitaSpace.xs) {
                    Label {
                        GlanceTitle(glance: glance)
                    } icon: {
                        Image(systemName: GlanceSymbol.name(glance))
                            .widgetAccentable()
                    }
                    .orbitaText(.bodyEmphasized)
                    .onSkyPrimary()
                    .fixedSize()
                    GlanceDetail(glance: glance, now: now)
                        .orbitaText(.footnote)
                        .minimumScaleFactor(0.7)
                        .onSkySecondary()
                    if let progress = glance.progress {
                        ProgressView(timerInterval: progress, countsDown: false) {
                            EmptyView()
                        } currentValueLabel: {
                            EmptyView()
                        }
                        .progressViewStyle(.linear)
                        .tint(.white)
                        .widgetAccentable()
                        .accessibilityHidden(true)
                    }
                }
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityElement(children: .combine)
            }
        } else {
            GlanceMessage(glance: glance, now: now)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

// MARK: - Pantalla de bloqueo

/// Circular de la pantalla de bloqueo: un medidor con la cuenta en el
/// centro. Avanza con las pantallas de cada 10 minutos, igual que el dial;
/// la cuenta corre sola. Sin medidor, el símbolo y la cifra.
public struct FastGlanceCircular: View {
    private let glance: FastGlance
    private let now: Date
    @Environment(\.glanceSeconds) private var seconds

    public init(_ glance: FastGlance, now: Date) {
        self.glance = glance
        self.now = now
    }

    public var body: some View {
        Group {
            if let fraction = glance.progressFraction(at: now) {
                Gauge(value: fraction) {
                    GlanceTitle(glance: glance)
                } currentValueLabel: {
                    GlanceNumber(glance: glance, secondsSize: seconds?.circular)
                        .font(seconds == nil ? .caption2.weight(.semibold) : .subheadline.weight(.semibold))
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                        .multilineTextAlignment(.center)
                }
                .gaugeStyle(.accessoryCircularCapacity)
                .widgetAccentable()
            } else {
                ZStack {
                    AccessoryWidgetBackground()
                    VStack(spacing: 0) {
                        Image(systemName: GlanceSymbol.name(glance))
                            .font(.footnote.weight(.semibold))
                            .widgetAccentable()
                        GlanceNumber(glance: glance, secondsSize: seconds?.circular)
                            .font(seconds == nil ? .caption2.weight(.semibold) : .subheadline.weight(.semibold))
                            .monospacedDigit()
                            .minimumScaleFactor(0.5)
                            .multilineTextAlignment(.center)
                    }
                    .padding(OrbitaSpace.xs)
                }
            }
        }
        .dynamicTypeSize(...GlanceText.largestSize)
        .accessibilityElement(children: .combine)
    }
}

/// Rectangular de la pantalla de bloqueo: qué pasa, cuánto falta y la hora del cambio.
public struct FastGlanceRectangular: View {
    private let glance: FastGlance
    private let now: Date
    @Environment(\.glanceSeconds) private var seconds

    public init(_ glance: FastGlance, now: Date) {
        self.glance = glance
        self.now = now
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Label {
                GlanceTitle(glance: glance)
            } icon: {
                Image(systemName: GlanceSymbol.name(glance))
            }
            .font(.footnote.weight(.semibold))
            .widgetAccentable()
            if glance.timer != nil || glance.fixedDuration != nil {
                HStack(alignment: .firstTextBaseline, spacing: OrbitaSpace.xs) {
                    GlanceNumber(glance: glance, secondsSize: seconds?.rectangular)
                        .font(.headline)
                        .monospacedDigit()
                        .fixedSize()
                    GlanceLabel(glance: glance)
                        .font(.footnote)
                }
            }
            GlanceDetail(glance: glance, now: now)
                .font(.footnote)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .frame(maxWidth: .infinity, alignment: .leading)
        .dynamicTypeSize(...GlanceText.largestSize)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Piezas

/// La cifra: la cuenta que corre sola o una duración fija.
struct GlanceNumber: View {
    let glance: FastGlance
    /// Los segundos en chico; `nil`, todo del mismo tamaño.
    var secondsSize: GlanceTimerStyle.SecondsSize?

    var body: some View {
        if let timer = glance.timer {
            GlanceTimerText(timer: timer, secondsSize: secondsSize)
        } else if let duration = glance.fixedDuration {
            Text(verbatim: GlanceFormat.clock(duration))
        } else if glance.kind == .restDay, let target = glance.target {
            Text(verbatim: GlanceFormat.time(target))
        }
    }
}

/// La cuenta que corre sola, como reloj ("2:19:08"), igual que Hoy. Con
/// menos campos o sin segundos el sistema la escribe en palabras ("2 horas
/// y 19 minutos"), probado con el SDK 27.2. La usan los widgets y la Live
/// Activity.
struct GlanceTimerText: View {
    let timer: GlanceTimer
    /// Los segundos en chico cuando hay horas; `nil`, todo del mismo tamaño.
    var secondsSize: GlanceTimerStyle.SecondsSize?

    var body: some View {
        if let secondsSize {
            Text(.currentDate, format: GlanceTimerStyle(timer, secondsSize: secondsSize))
        } else {
            let format: SystemFormatStyle.Timer = timer.countsDown
                ? .timer(countingDownIn: timer.range)
                : .timer(countingUpIn: timer.range)
            Text(.currentDate, format: format)
        }
    }
}

/// Lo que va debajo de la cifra: "faltan", "llevas"...
struct GlanceLabel: View {
    let glance: FastGlance

    var body: some View {
        switch glance.kind {
        case .fasting: Text("faltan", bundle: .module)
        case .extraHours: Text("llevas", bundle: .module)
        case .goalReached: Text("ayunaste", bundle: .module)
        case .window: Text("para ayunar", bundle: .module)
        case .firstFast: Text("para empezar", bundle: .module)
        case .restDay: Text("siguiente ayuno", bundle: .module)
        case .noSchedule, .needsApp: EmptyView()
        }
    }
}

/// Qué está pasando: "Ayunando", "Ventana abierta"...
struct GlanceTitle: View {
    let glance: FastGlance

    var body: some View {
        switch glance.kind {
        case .fasting: Text("Ayunando", bundle: .module)
        case .extraHours: Text("Horas extra", bundle: .module)
        case .goalReached: Text("Ayuno cumplido", bundle: .module)
        case .window: Text("Ventana abierta", bundle: .module)
        case .firstFast: Text("Tu primer ayuno", bundle: .module)
        case .restDay: Text("Hoy no ayunas", bundle: .module)
        case .noSchedule: Text("Sin horario activo", bundle: .module)
        case .needsApp: Text("Órbita", bundle: .module)
        }
    }
}

/// Cuándo cambia: "Ventana a las 12:00", "Ayuno mañana a las 20:00".
struct GlanceDetail: View {
    let glance: FastGlance
    let now: Date

    var body: some View {
        let when = glance.target.map { GlanceFormat.when($0, now: now) }
        switch (glance.kind, when) {
        case (.fasting, let when?): Text("Ventana \(when)", bundle: .module)
        case (.extraHours, _):
            Text("Meta de \(GlanceFormat.duration(glance.plannedDuration ?? 0)) cumplida", bundle: .module)
        case (.goalReached, let when?), (.window, let when?): Text("Ayuno \(when)", bundle: .module)
        case (.firstFast, let when?): Text("Empieza \(when)", bundle: .module)
        case (.restDay, let when?): Text("Siguiente ayuno \(when)", bundle: .module)
        case (.noSchedule, _): Text("Activa un horario en Órbita", bundle: .module)
        case (.needsApp, _): Text("Abre Órbita para empezar", bundle: .module)
        default: EmptyView()
        }
    }
}

/// El centro del dial pequeño: cifra y etiqueta.
struct GlanceCenter: View {
    let glance: FastGlance
    let now: Date
    @Environment(\.glanceSeconds) private var seconds

    var body: some View {
        VStack(spacing: 0) {
            GlanceNumber(glance: glance, secondsSize: seconds?.center)
                .orbitaText(seconds == nil ? .glance : .glanceLarge)
                // En un widget la cuenta ocupa todo el ancho que tiene [Docs
                // Apple: `Text(timerInterval:)`]: sin esto "45:20" queda a la izquierda.
                .multilineTextAlignment(.center)
                .onSkyPrimary()
            GlanceLabel(glance: glance)
                .orbitaText(.footnote)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .onSkySecondary()
        }
    }
}

/// Sin dial (sin horario o sin datos): símbolo, título y qué hacer.
struct GlanceMessage: View {
    let glance: FastGlance
    let now: Date

    var body: some View {
        VStack(alignment: .leading, spacing: OrbitaSpace.xs) {
            Image(systemName: GlanceSymbol.name(glance))
                .font(.title2)
                .widgetAccentable()
                .accessibilityHidden(true)
            GlanceTitle(glance: glance)
                .orbitaText(.bodyEmphasized)
            GlanceDetail(glance: glance, now: now)
                .orbitaText(.footnote)
                .onSkySecondary()
        }
        .onSkyPrimary()
        .minimumScaleFactor(0.7)
        // Arriba: abajo el cielo de día es claro y el texto blanco se pierde.
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

enum GlanceSymbol {
    static func name(_ glance: FastGlance) -> String {
        switch glance.kind {
        case .fasting: "moon.fill"
        case .extraHours: "moon.stars.fill"
        case .goalReached, .window, .firstFast: "sun.max.fill"
        case .restDay: "moon.zzz.fill"
        case .noSchedule: "calendar.badge.plus"
        case .needsApp: "circle.dotted"
        }
    }
}

/// Fechas y duraciones de los widgets (y de las respuestas de los intents, #25).
public enum GlanceFormat {
    /// "12:00" en el formato del usuario.
    static func time(_ date: Date) -> String {
        date.formatted(date: .omitted, time: .shortened)
    }

    /// "a las 12:00", "mañana a las 12:00" o "el lunes a las 12:00".
    public static func when(_ date: Date, now: Date) -> String {
        let calendar = Calendar.current
        let time = time(date)
        if calendar.isDate(date, inSameDayAs: now) {
            return String(localized: "a las \(time)", bundle: .module)
        }
        if let tomorrow = calendar.date(byAdding: .day, value: 1, to: now), calendar.isDate(date, inSameDayAs: tomorrow) {
            return String(localized: "mañana a las \(time)", bundle: .module)
        }
        return String(localized: "el \(date.formatted(.dateTime.weekday(.wide))) a las \(time)", bundle: .module)
    }

    /// "16:00": horas y minutos como reloj.
    static func clock(_ interval: TimeInterval) -> String {
        let minutes = max(0, Int(interval / 60))
        let rest = minutes % 60
        return "\(minutes / 60):" + (rest < 10 ? "0\(rest)" : "\(rest)")
    }

    /// "16 h" o "16 h 30 min".
    static func duration(_ interval: TimeInterval) -> String {
        DialFormat.duration(minutes: Int(interval / 60), width: .abbreviated)
    }
}
