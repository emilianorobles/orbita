import OrbitaCore
import OrbitaDesign
import SwiftUI

/// Hoy (#17, brief I.8, D-068): el cielo según la fase, el dial con el sol
/// en la hora actual y la cuenta regresiva. Se recalcula cada segundo.
struct TodayView: View {
    /// Compartido con la pestaña Ayuno: lo que cambias allá se ve aquí al instante.
    let model: TodayModel
    /// Cambia a la pestaña Ayuno.
    let openFasting: () -> Void
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let now = context.date
            let state = model.timeline.map { TodayState.make(timeline: $0, now: now) }
            content(state: state, now: now)
                // Cada cambio de estado (empieza el ayuno, se cumple la meta)
                // vuelve a asentar y leer la base.
                .onChange(of: state.map { Kind($0.status) }) { old, _ in
                    phaseChanged(from: old)
                }
                .orbitaHaptic(trigger: state.map { Kind($0.status) }) { old, new in
                    old == .fasting && new == .goalReached ? .goalReached : nil
                }
        }
        .task { await model.load() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { Task { await model.load() } }
        }
    }

    /// Cada cambio de fase vuelve a asentar y leer; la primera lectura no
    /// cuenta como cambio (al abrir ya publica la app).
    private func phaseChanged(from old: Kind?) {
        Task { await model.phaseChanged(isFirstRead: old == nil) }
    }

    @ViewBuilder
    private func content(state: TodayState?, now: Date) -> some View {
        let sky = state.map { Self.sky(for: $0, now: now) } ?? .window
        ZStack {
            AnimatedSkyView(phase: sky, lowersHorizon: typeSize.isAccessibilitySize)
                .ignoresSafeArea()
            if let state, let timeline = model.timeline {
                GeometryReader { geo in
                    ScrollView {
                        VStack(spacing: OrbitaSpace.l) {
                            sections(state: state, now: now)
                                .padding(.horizontal, OrbitaSpace.marginWide)
                                // El alto sale del ancho: sin esto, el panel
                                // y el dial se reparten la pantalla y el dial
                                // se encoge.
                                .fixedSize(horizontal: false, vertical: true)
                            TodayPanel(card: TodayCard.make(state: state, timeline: timeline, now: now), openFasting: openFasting)
                        }
                        // Al entrar o salir del descanso, textos y panel cambian
                        // rápido para no encimarse; la órbita se transforma en
                        // el dial a su propio ritmo (D-082).
                        .orbitaAnimation(.reveal, value: Self.dialStyle(for: state.status))
                        // El panel llega al fondo aunque su tarjeta sea corta.
                        .frame(minHeight: geo.size.height, alignment: .top)
                    }
                    .scrollBounceBehavior(.basedOnSize)
                }
            }
        }
        .skyPhase(sky)
    }

    /// Lo que va sobre el cielo: encabezado, dial y acción.
    private func sections(state: TodayState, now: Date) -> some View {
        VStack(spacing: OrbitaSpace.l) {
            TodayHeader(title: Self.title(for: state.status), now: now)
            if let dial = state.dial, typeSize.isAccessibilitySize {
                // Con texto de accesibilidad la lectura no cabe en el aro: va
                // antes, para verla sin hacer scroll, y el dial queda solo
                // como dibujo.
                TodayReadout(state: state, now: now)
                TodayDialView(dial: dial, style: Self.dialStyle(for: state.status)) { EmptyView() }
            } else if let dial = state.dial {
                TodayDialView(dial: dial, style: Self.dialStyle(for: state.status)) {
                    TodayReadout(state: state, now: now)
                }
            } else {
                TodayReadout(state: state, now: now)
                    .padding(.vertical, OrbitaSpace.xl)
            }
            TodayActions(state: state, model: model, now: now)
        }
    }

    // MARK: - Reglas de la pantalla

    /// En descanso no hay ayuno que dibujar: solo la órbita y el sol (D-082).
    static func dialStyle(for status: TodayState.Status) -> TodayDialStyle {
        if case .restDay = status { return .rest }
        return .full
    }

    /// El cielo es información (D-019): de noche mientras ayunas, entibiándose
    /// con el avance; de día en todo lo demás.
    static func sky(for state: TodayState, now: Date) -> SkyPhase {
        switch state.status {
        case .fasting:
            return .fasting(progress: state.dial?.fastProgress ?? 0)
        case .extraHours:
            return .fasting(progress: 1)
        case .goalReached, .window, .firstFast, .restDay, .noSchedule:
            return .window
        }
    }

    static func title(for status: TodayState.Status) -> Text {
        switch status {
        case .fasting(_, let isLastHour, _): isLastHour ? Text("Última hora") : Text("Ayunando")
        case .extraHours: Text("Horas extra")
        case .goalReached: Text("Meta cumplida")
        case .window: Text("Ventana abierta")
        case .firstFast: Text("Tu primer día")
        case .restDay: Text("Hoy descansas")
        case .noSchedule: Text("Sin horario")
        }
    }

    /// El tipo de estado, sin fechas: cambia solo cuando cambia de fase.
    enum Kind: Equatable {
        case fasting, extraHours, goalReached, window, firstFast, restDay, noSchedule

        init(_ status: TodayState.Status) {
            switch status {
            case .fasting: self = .fasting
            case .extraHours: self = .extraHours
            case .goalReached: self = .goalReached
            case .window: self = .window
            case .firstFast: self = .firstFast
            case .restDay: self = .restDay
            case .noSchedule: self = .noSchedule
            }
        }
    }
}

// MARK: - Encabezado

/// Fecha, título del estado y, a la derecha, racha y nivel (en cero hasta M3).
private struct TodayHeader: View {
    let title: Text
    let now: Date
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        // Con texto de accesibilidad, la racha y el nivel bajan para no partir
        // el título.
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: OrbitaSpace.m))
            : AnyLayout(HStackLayout(alignment: .top, spacing: OrbitaSpace.m))
        layout {
            VStack(alignment: .leading, spacing: OrbitaSpace.xs) {
                Text(now, format: .dateTime.weekday(.wide).day().month(.abbreviated))
                    .orbitaText(.eyebrow)
                    .onSkySecondary()
                title
                    .orbitaText(.title)
                    .onSkyPrimary()
                    .accessibilityAddTraits(.isHeader)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            badges
        }
        .padding(.top, OrbitaSpace.s)
    }

    /// La racha y el nivel llegan con la gamificación (M3); por ahora en cero.
    private var badges: some View {
        // Alineadas por la etiqueta: "noches" y "nivel" en la misma línea
        // aunque el texto crezca.
        HStack(alignment: .lastTextBaseline, spacing: OrbitaSpace.m) {
            VStack(spacing: OrbitaSpace.xxs) {
                // Misma altura que el planeta del nivel: así los números y las
                // etiquetas de los dos quedan en la misma línea.
                HStack(spacing: OrbitaSpace.xs) {
                    StarMarker(size: TodayMetrics.badgeIcon)
                    Text(0, format: .number)
                        .orbitaText(.bodyEmphasized)
                        .monospacedDigit()
                        .onSkyPrimary()
                }
                .frame(minHeight: TodayMetrics.planet)
                Text("noches")
                    .orbitaText(.eyebrow)
                    .onSkySecondary()
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("Racha: \(0) noches"))

            VStack(spacing: OrbitaSpace.xxs) {
                Text(1, format: .number)
                    .orbitaText(.bodyEmphasized)
                    .monospacedDigit()
                    .foregroundStyle(.orbita(.onFast))
                    .frame(width: TodayMetrics.planet, height: TodayMetrics.planet)
                    .background(.orbitaGradient(.fast), in: Circle())
                Text("nivel")
                    .orbitaText(.eyebrow)
                    .onSkySecondary()
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("Nivel \(1)"))
        }
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
    }
}

/// Medidas de Hoy que no son tokens generales.
enum TodayMetrics {
    /// Destello de la racha en el encabezado.
    static let badgeIcon: CGFloat = 14
    /// Planeta del nivel en el encabezado.
    static let planet: CGFloat = 28
    /// Segundos de la cuenta regresiva respecto al número grande.
    static let secondsRatio: CGFloat = 0.4
    /// Cuánto se encoge una hora del panel antes de cortarse ("10:45 p. m.").
    static let hoursMinimumScale: CGFloat = 0.7
}
