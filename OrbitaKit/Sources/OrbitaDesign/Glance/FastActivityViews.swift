import Foundation
import OrbitaCore
import SwiftUI

// La Live Activity del ayuno (#24, D-076): pantalla de bloqueo, isla
// dinámica (expandida, compacta y mínima) y la presentación chica del Apple
// Watch. Viven en `OrbitaDesign`, como las de los widgets (D-075), para que la
// galería de Debug las muestre en el simulador. La extensión solo las envuelve
// en `ActivityConfiguration` y les pasa el botón "Listo".
//
// Siempre en oscuro: la isla es negra y no se personaliza [HIG], y en la
// pantalla de bloqueo el fondo es el cielo de noche (`surface` oscuro). Así
// los acentos pueden ir como texto sin romper el contraste de D-055.

/// Lo que muestra la actividad en un momento: sale de `LiveActivityCue`, de
/// la racha y de si el sistema ya la marcó desactualizada.
///
/// Antes del cambio cuenta hacia él; desactualizada (a la hora del cambio)
/// muestra la fase nueva y cuenta hacia el siguiente. No guarda textos ni
/// fase: se calculan de las fechas (D-026).
public struct FastActivityGlance: Equatable, Sendable {
    public enum Phase: Equatable, Sendable {
        case fasting
        case window
    }

    public var cue: LiveActivityCue
    public var streak: Int?
    public var isStale: Bool
    /// La hora con la que se dibuja el dial (el resto corre solo).
    public var now: Date

    public init(cue: LiveActivityCue, streak: Int?, isStale: Bool, now: Date) {
        self.cue = cue
        self.streak = streak
        self.isStale = isStale
        self.now = now
    }

    /// La fase en la que estás: antes del cambio, la que termina; después, la nueva.
    public var phase: Phase {
        switch (cue.kind, isStale) {
        case (.fastEnds, false), (.fastStarts, true): .fasting
        case (.fastStarts, false), (.fastEnds, true): .window
        }
    }

    /// El cambio que viene: al terminar el ayuno abre la ventana y al revés.
    public var nextIsWindow: Bool { phase == .fasting }

    /// La hora del cambio que viene; `nil` si después ya no hay otro.
    public var target: Date? {
        isStale ? cue.openingPhase?.upperBound : cue.date
    }

    /// La fase que se llena en la barra y en la cuenta.
    public var range: ClosedRange<Date>? {
        isStale ? cue.openingPhase : cue.closingPhase
    }

    /// La cuenta hacia el cambio que viene. Antes del cambio empieza a más
    /// tardar 30 min antes, para que el sistema tenga de dónde contar.
    public var timer: GlanceTimer? {
        guard let target else { return nil }
        let start = range?.lowerBound ?? target.addingTimeInterval(-30 * 60)
        return .countdown(from: start, to: target, now: min(now, target))
    }

    /// El dial a la hora de dibujar: antes del cambio no pasa de él y
    /// desactualizada no se queda antes.
    public func dial(calendar: Calendar = .current) -> TodayDial {
        cue.dial(at: isStale ? max(now, cue.date) : min(now, cue.date), calendar: calendar)
    }

    /// El color de lo que se está contando.
    var tint: ColorToken { phase == .fasting ? .fastGlow : .window }

    /// El color de lo que viene: la hora del cambio, como en la maqueta.
    var nextTint: ColorToken { nextIsWindow ? .window : .fastGlow }

    /// El símbolo de lo que viene.
    var symbol: String {
        switch (phase, isStale) {
        case (.fasting, false): "sun.horizon.fill"
        case (.window, false): "moon.fill"
        case (.fasting, true): "moon.fill"
        case (.window, true): "sun.max.fill"
        }
    }

    /// ¿Lleva horas la cuenta? Solo cambia el ancho de la cuenta compacta.
    func hasHours(at date: Date) -> Bool {
        guard let target else { return false }
        return target.timeIntervalSince(max(date, range?.lowerBound ?? date)) >= 3600
    }
}

// MARK: - Pantalla de bloqueo

/// Pantalla de bloqueo (y StandBy): el dial con el símbolo de lo que viene,
/// cuánto falta, la hora del cambio, la racha y la barra de la fase.
/// Desactualizada, el botón "Listo" la quita sin abrir la app.
public struct FastActivityLockScreen<Done: View>: View {
    private let glance: FastActivityGlance
    private let done: Done

    public init(_ glance: FastActivityGlance, @ViewBuilder done: () -> Done) {
        self.glance = glance
        self.done = done()
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: OrbitaSpace.m) {
            HStack(spacing: OrbitaSpace.m) {
                ActivityDial(glance: glance, glows: true) {
                    Image(systemName: glance.symbol)
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.orbita(glance.tint))
                }
                .frame(width: FastActivityMetrics.lockDial, height: FastActivityMetrics.lockDial)

                VStack(alignment: .leading, spacing: 0) {
                    ActivityPhaseLabel(glance: glance)
                        .orbitaText(.eyebrow)
                        .foregroundStyle(.orbita(.inkSecondary))
                    ActivityHeadline(glance: glance)
                        .orbitaText(.bodyEmphasized)
                        .foregroundStyle(.orbita(.ink))
                    if let timer = glance.timer {
                        ActivityTimerText(timer: timer)
                            .orbitaText(.activity)
                            .foregroundStyle(.orbita(.ink))
                    }
                }
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity, alignment: .leading)

                VStack(alignment: .trailing, spacing: OrbitaSpace.xs) {
                    if let target = glance.target {
                        Text(verbatim: GlanceFormat.time(target))
                            .orbitaText(.title)
                            .monospacedDigit()
                            .foregroundStyle(.orbita(glance.nextTint))
                    }
                    ActivityStreak(streak: glance.streak)
                        .orbitaText(.bodyEmphasized)
                        .foregroundStyle(.orbita(.ink))
                }
                .fixedSize()
            }

            HStack(spacing: OrbitaSpace.m) {
                VStack(spacing: OrbitaSpace.xs) {
                    ActivityBar(glance: glance)
                    if let range = glance.range {
                        HStack {
                            Text(verbatim: GlanceFormat.time(range.lowerBound))
                            Spacer()
                            Text(verbatim: GlanceFormat.time(range.upperBound))
                        }
                        .orbitaText(.footnote)
                        .monospacedDigit()
                        .foregroundStyle(.orbita(.inkSecondary))
                        .accessibilityHidden(true)
                    }
                }
                if glance.isStale {
                    done
                }
            }
        }
        .padding(OrbitaSpace.cardPadding)
        .environment(\.colorScheme, .dark)
        .dynamicTypeSize(...GlanceText.largestSize)
    }
}

// MARK: - Isla dinámica

/// Isla expandida, a la izquierda: solo el dial. La región de la izquierda
/// es angosta (junto a la cámara): el texto va abajo, a todo lo ancho.
public struct FastActivityExpandedLeading: View {
    private let glance: FastActivityGlance

    public init(_ glance: FastActivityGlance) {
        self.glance = glance
    }

    public var body: some View {
        ActivityDial(glance: glance, glows: true) {
            Image(systemName: glance.symbol)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.orbita(glance.tint))
        }
        .frame(width: FastActivityMetrics.islandDial, height: FastActivityMetrics.islandDial)
        .environment(\.colorScheme, .dark)
    }
}

/// Isla expandida, a la derecha: cuánto falta y la racha.
public struct FastActivityExpandedTrailing: View {
    private let glance: FastActivityGlance

    public init(_ glance: FastActivityGlance) {
        self.glance = glance
    }

    public var body: some View {
        VStack(alignment: .trailing, spacing: OrbitaSpace.xxs) {
            if let timer = glance.timer {
                ActivityTimerText(timer: timer)
                    .orbitaText(.glanceLarge)
                    .multilineTextAlignment(.trailing)
                    .foregroundStyle(.orbita(glance.tint))
            }
            ActivityStreak(streak: glance.streak)
                .orbitaText(.footnote)
                .foregroundStyle(.orbita(.ink))
        }
        .environment(\.colorScheme, .dark)
        .dynamicTypeSize(...GlanceText.largestSize)
    }
}

/// Isla expandida, abajo, a todo lo ancho: la fase en la que estás y el
/// cambio que viene ("AYUNANDO  Ventana a las 12:00"), la barra de la fase y,
/// desactualizada, "Listo".
public struct FastActivityExpandedBottom<Done: View>: View {
    private let glance: FastActivityGlance
    private let done: Done

    public init(_ glance: FastActivityGlance, @ViewBuilder done: () -> Done) {
        self.glance = glance
        self.done = done()
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: OrbitaSpace.s) {
            HStack(alignment: .firstTextBaseline, spacing: OrbitaSpace.s) {
                ActivityPhaseLabel(glance: glance)
                    .orbitaText(.eyebrow)
                    .foregroundStyle(.orbita(.inkSecondary))
                ActivityNext(glance: glance)
                    .orbitaText(.bodyEmphasized)
                    .foregroundStyle(.orbita(.ink))
            }
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .accessibilityElement(children: .combine)
            HStack(spacing: OrbitaSpace.m) {
                ActivityBar(glance: glance)
                if glance.isStale {
                    done
                }
            }
        }
        .environment(\.colorScheme, .dark)
        .dynamicTypeSize(...GlanceText.largestSize)
    }
}

/// Isla compacta, a la izquierda (y la mínima): el aro del dial.
public struct FastActivityRing: View {
    private let glance: FastActivityGlance

    public init(_ glance: FastActivityGlance) {
        self.glance = glance
    }

    public var body: some View {
        ActivityDial(glance: glance, glows: false) { EmptyView() }
            .frame(width: FastActivityMetrics.compactDial, height: FastActivityMetrics.compactDial)
            .environment(\.colorScheme, .dark)
            .accessibilityElement()
            .accessibilityLabel(Text(glance.phase == .fasting ? "Ayunando" : "Ventana abierta", bundle: .module))
    }
}

/// Isla compacta, a la derecha: la cuenta en el color de la fase.
public struct FastActivityCompactTrailing: View {
    private let glance: FastActivityGlance

    public init(_ glance: FastActivityGlance) {
        self.glance = glance
    }

    public var body: some View {
        Group {
            if let timer = glance.timer {
                ActivityTimerText(timer: timer)
            } else {
                Image(systemName: glance.symbol)
            }
        }
        .font(.subheadline.weight(.semibold))
        .monospacedDigit()
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .multilineTextAlignment(.trailing)
        // Un contador ocupa todo el ancho que le den: en la isla se le pone tope.
        .frame(maxWidth: glance.hasHours(at: glance.now) ? FastActivityMetrics.compactTimerWide : FastActivityMetrics.compactTimer)
        .foregroundStyle(.orbita(glance.tint))
        .environment(\.colorScheme, .dark)
        .dynamicTypeSize(...GlanceText.largestSize)
    }
}

// MARK: - Apple Watch

/// Presentación chica: la del Apple Watch (Smart Stack) y la de CarPlay.
public struct FastActivitySmall<Done: View>: View {
    private let glance: FastActivityGlance
    private let done: Done

    public init(_ glance: FastActivityGlance, @ViewBuilder done: () -> Done) {
        self.glance = glance
        self.done = done()
    }

    public var body: some View {
        HStack(spacing: OrbitaSpace.s) {
            ActivityDial(glance: glance, glows: false) {
                Image(systemName: glance.symbol)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.orbita(glance.tint))
            }
            .frame(width: FastActivityMetrics.expandedDial, height: FastActivityMetrics.expandedDial)
            VStack(alignment: .leading, spacing: 0) {
                ActivityHeadline(glance: glance)
                    .orbitaText(.footnote)
                    .foregroundStyle(.orbita(.inkSecondary))
                if let timer = glance.timer {
                    ActivityTimerText(timer: timer)
                        .orbitaText(.glance)
                        .foregroundStyle(.orbita(glance.tint))
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .frame(maxWidth: .infinity, alignment: .leading)
            if glance.isStale {
                done
            }
        }
        .environment(\.colorScheme, .dark)
        .dynamicTypeSize(...GlanceText.largestSize)
    }
}

// MARK: - Piezas

/// Medidas de la actividad, como en la maqueta (`partB/live-*.png`).
public enum FastActivityMetrics {
    /// Dial de la pantalla de bloqueo.
    public static let lockDial: CGFloat = 48
    /// Dial de la isla expandida: la región de la izquierda solo lleva el dial.
    public static let islandDial: CGFloat = 44
    /// Dial del watch.
    public static let expandedDial: CGFloat = 36
    /// Aro de la isla compacta y mínima: cabe en el círculo de 28 pt [HIG].
    public static let compactDial: CGFloat = 22
    /// Ancho de la cuenta compacta sin horas ("28:41") y con horas ("7:59:12").
    public static let compactTimer: CGFloat = 48
    public static let compactTimerWide: CGFloat = 64
    /// Alto de la barra de la fase.
    public static let barHeight: CGFloat = 6
}

/// La cuenta de la actividad con el contador del sistema [Docs Apple:
/// `Text(timerInterval:pauseTime:countsDown:showsHours:)`, iOS 16], que se
/// detiene en cero (S1). No usa `GlanceTimerStyle` como los widgets: con un
/// formato propio (`DiscreteFormatStyle`) el sistema no puede reconstruir la
/// vista de una Live Activity y la dibuja entera como plantilla gris
/// (probado en device, D-076). Por eso aquí los segundos van del mismo tamaño.
struct ActivityTimerText: View {
    let timer: GlanceTimer

    var body: some View {
        Text(timerInterval: timer.range.lowerBound...timer.range.upperBound, countsDown: timer.countsDown)
    }
}

/// El dial mini a la hora de la actividad.
struct ActivityDial<Center: View>: View {
    let glance: FastActivityGlance
    let glows: Bool
    @ViewBuilder let center: () -> Center

    var body: some View {
        TodayDialView(dial: glance.dial(), style: .mini(glows: glows), center: center)
            .accessibilityHidden(true)
    }
}

/// La barra de la fase que se llena sola [Docs Apple: `ProgressView(timerInterval:)`].
struct ActivityBar: View {
    let glance: FastActivityGlance

    var body: some View {
        if let range = glance.range {
            ProgressView(timerInterval: range, countsDown: false) {
                EmptyView()
            } currentValueLabel: {
                EmptyView()
            }
            .progressViewStyle(.linear)
            .tint(.orbita(glance.tint))
            .accessibilityHidden(true)
        } else {
            Capsule()
                .fill(.orbita(.ink).opacity(DialMetrics.trackOpacity))
                .frame(height: FastActivityMetrics.barHeight)
                .accessibilityHidden(true)
        }
    }
}

/// "AYUNANDO" o "VENTANA ABIERTA": la fase en la que estás.
struct ActivityPhaseLabel: View {
    let glance: FastActivityGlance

    var body: some View {
        switch glance.phase {
        case .fasting: Text("Ayunando", bundle: .module)
        case .window: Text("Ventana abierta", bundle: .module)
        }
    }
}

/// "Tu ventana abre en" o "Tu ayuno empieza en". Sin otro cambio por delante,
/// la fase en la que estás.
struct ActivityHeadline: View {
    let glance: FastActivityGlance

    var body: some View {
        if glance.target == nil {
            ActivityPhaseLabel(glance: glance)
        } else if glance.nextIsWindow {
            Text("Tu ventana abre en", bundle: .module)
        } else {
            Text("Tu ayuno empieza en", bundle: .module)
        }
    }
}

/// "Ventana a las 12:00" o "Ayuno mañana a las 20:00".
struct ActivityNext: View {
    let glance: FastActivityGlance

    var body: some View {
        if let target = glance.target {
            let when = GlanceFormat.when(target, now: glance.now)
            if glance.nextIsWindow {
                Text("Ventana \(when)", bundle: .module)
            } else {
                Text("Ayuno \(when)", bundle: .module)
            }
        }
    }
}

/// "✦ 13": las noches de la racha (D-040). Sin racha (hasta #29), nada.
struct ActivityStreak: View {
    let streak: Int?

    var body: some View {
        if let streak, streak > 0 {
            Label {
                Text(verbatim: "\(streak)")
                    .monospacedDigit()
            } icon: {
                Image(systemName: "sparkle")
                    .foregroundStyle(.orbita(.sun))
            }
            .labelStyle(.titleAndIcon)
            .accessibilityElement()
            .accessibilityLabel(Text("Racha de \(streak) noches", bundle: .module))
        }
    }
}

/// La etiqueta del botón "Listo" de la actividad desactualizada. El botón
/// lo pone la extensión con su intent; la galería, con uno vacío.
public struct FastActivityDoneLabel: View {
    public init() {}

    public var body: some View {
        Text("Listo", bundle: .module)
            .orbitaText(.bodyEmphasized)
            .foregroundStyle(.orbita(.ink))
            .padding(.horizontal, OrbitaSpace.m)
            .frame(minHeight: OrbitaSpace.minControl)
            .background(.orbita(.surfaceRaised), in: RoundedRectangle(cornerRadius: OrbitaSpace.controlRadius, style: .continuous))
            .environment(\.colorScheme, .dark)
            .dynamicTypeSize(...GlanceText.largestSize)
    }
}
