import OrbitaCore
import OrbitaDesign
import SwiftUI

/// La pestaña Ayuno (#18, brief I.8, D-070): cuánto llevas, los ajustes del
/// día, qué pasa en tu cuerpo, la nota del ayuno y tus horarios.
///
/// Usa el mismo `TodayState` que Hoy y se recalcula cada segundo. Los ajustes
/// llaman a los comandos por `TodayModel`, que Hoy también lee.
struct FastingView: View {
    let model: TodayModel

    @State private var showsSchedules = false
    /// El ajuste que espera confirmación ("Terminar ahora", "Hoy no ayuno").
    @State private var confirming: FastAdjustment?
    /// "Empecé más tarde": la hoja para elegir la hora.
    @State private var startedLate: StartedLateRequest?
    @State private var editsNote = false
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let now = context.date
            let state = model.timeline.map { TodayState.make(timeline: $0, now: now) }
            content(state: state, now: now)
                // Igual que Hoy: cada cambio de fase vuelve a asentar y leer.
                .onChange(of: state.map { TodayView.Kind($0.status) }) { _, _ in
                    Task { await model.load() }
                }
                .task(id: state.flatMap(Self.noteKey)) {
                    await model.loadNote(for: state.flatMap(Self.noteKey))
                }
        }
        .task {
            await model.load()
            #if DEBUG
            if SchedulesDemo.requested != nil { showsSchedules = true }
            #endif
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { Task { await model.load() } }
        }
        // A pantalla completa y no como hoja: arrastrar el dial hacia abajo
        // cerraría la hoja (D-069). Al cerrar se vuelve a leer la base.
        .fullScreenCover(isPresented: $showsSchedules, onDismiss: { Task { await model.load() } }) {
            SchedulesView { showsSchedules = false }
        }
        .sheet(item: $startedLate) { request in
            StartedLateSheet(request: request) { start in
                Task { await model.startedLate(request.slotKey, at: start) }
            }
        }
        .confirmationDialog(
            confirmTitle,
            isPresented: Binding(get: { confirming != nil }, set: { if !$0 { confirming = nil } }),
            titleVisibility: .visible
        ) {
            confirmButtons
        } message: {
            confirmMessage
        }
    }

    @ViewBuilder
    private func content(state: TodayState?, now: Date) -> some View {
        ZStack {
            AnimatedSkyView(phase: state.map { TodayView.sky(for: $0, now: now) } ?? .window)
                .ignoresSafeArea()
            if let state, let timeline = model.timeline {
                GeometryReader { geo in
                    // El suelo sigue debajo de la barra de pestañas: sin esto
                    // se ve una franja de cielo en la zona segura de abajo.
                    Rectangle()
                        .fill(.orbita(.background))
                        .frame(height: geo.safeAreaInsets.bottom)
                        .offset(y: geo.size.height)
                        .accessibilityHidden(true)
                    ScrollView {
                        VStack(spacing: OrbitaSpace.l) {
                            FastingHeader(state: state, now: now)
                                .padding(.horizontal, OrbitaSpace.marginWide)
                            panel(state: state, timeline: timeline, now: now)
                        }
                        // El panel llega al fondo aunque haya pocas tarjetas.
                        .frame(minHeight: geo.size.height, alignment: .top)
                    }
                    .scrollBounceBehavior(.basedOnSize)
                }
                .sheet(isPresented: $editsNote) {
                    if let key = Self.noteKey(state) {
                        NoteSheet(note: model.note ?? "") { text in
                            Task { await model.setNote(key, text) }
                        }
                    }
                }
            }
        }
    }

    // MARK: - Panel

    private func panel(state: TodayState, timeline: FastingTimeline, now: Date) -> some View {
        let adjustments = FastAdjustment.available(for: state, timeline: timeline, now: now)
        return VStack(spacing: OrbitaSpace.cardGap) {
            if model.actionFailed {
                Notice(Text("No se pudo guardar el cambio"), detail: Text("Intenta de nuevo."))
            }
            if !adjustments.isEmpty {
                FastingCard(title: Text("Ajustar hoy")) {
                    ForEach(Array(adjustments.enumerated()), id: \.element) { index, adjustment in
                        if index > 0 { CardDivider() }
                        AdjustmentRow(adjustment: adjustment, state: state, now: now) { perform(adjustment) }
                    }
                }
                .disabled(model.isWorking)
            }
            if let body = Self.bodyMilestones(state, now: now), let occurrence = state.occurrence {
                BodyTimelineCard(milestones: body, start: occurrence.start)
            }
            if Self.noteKey(state) != nil {
                FastingCard(title: Text("Nota de este ayuno")) {
                    CardRow(
                        icon: "square.and.pencil",
                        title: model.note.map { Text(verbatim: $0) } ?? Text("Agregar una nota"),
                        detail: model.note == nil ? Text("Cómo te sentiste, qué te ayudó o qué cambiarías.") : nil
                    ) { editsNote = true }
                }
            }
            FastingCard(title: Text("Tu semana")) {
                CardRow(icon: "calendar", title: Text("Horarios"), detail: Text("Cuándo ayunas cada día")) {
                    showsSchedules = true
                }
            }
        }
        .padding(.horizontal, OrbitaSpace.margin)
        .padding(.top, OrbitaSpace.l)
        .padding(.bottom, OrbitaSpace.xl)
        // Crece hasta el fondo antes de pintar el panel: así no se ve el
        // cielo debajo cuando hay pocas tarjetas.
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .floorPanel()
    }

    // MARK: - Reglas

    /// La nota es del ayuno en curso o del que acaba de terminar: solo ellos
    /// tienen registro. Un día de descanso o un ayuno que no empieza, no.
    static func noteKey(_ state: TodayState) -> String? {
        switch state.status {
        case .fasting, .extraHours, .goalReached, .window:
            guard let occurrence = state.occurrence, occurrence.recordStatus != nil, !occurrence.isSkipped else { return nil }
            return occurrence.slotKey
        case .firstFast, .restDay, .noSchedule:
            return nil
        }
    }

    /// Los hitos solo se muestran mientras ayunas.
    static func bodyMilestones(_ state: TodayState, now: Date) -> [BodyMilestone]? {
        guard let occurrence = state.occurrence else { return nil }
        switch state.status {
        case .fasting, .extraHours:
            return BodyTimeline.milestones(planned: occurrence.plannedDuration, elapsed: now.timeIntervalSince(occurrence.start))
        default:
            return nil
        }
    }

    // MARK: - Acciones

    /// Los ajustes que no se deshacen fácil piden confirmación; los demás corren.
    private func perform(_ adjustment: FastAdjustment) {
        switch adjustment {
        case .startedLate(let slotKey, let earliest, let current):
            guard let duration = model.timeline.map({ TodayState.make(timeline: $0, now: .now) })?.occurrence?.plannedDuration else { return }
            startedLate = StartedLateRequest(slotKey: slotKey, earliest: earliest, current: current, plannedDuration: duration)
        case .endNow, .skip:
            confirming = adjustment
        case .unskip(let slotKey):
            Task { await model.unskip(slotKey) }
        case .continuePastPlan(let slotKey):
            Task { await model.continuePastPlan(slotKey) }
        case .endExtra(let slotKey):
            Task { await model.endFast(slotKey) }
        }
    }

    private var confirmTitle: Text {
        switch confirming {
        case .skip: Text("¿Hoy no ayunas?")
        default: Text("¿Terminar tu ayuno ahora?")
        }
    }

    @ViewBuilder
    private var confirmMessage: some View {
        switch confirming {
        case .endNow(_, let credit):
            Text("Recibes crédito por el \(credit.formatted(.percent.precision(.fractionLength(0)))) de tu plan. Nada resta puntos.")
        case .skip:
            Text("Es un día de descanso: tu racha no se rompe. Lo puedes deshacer mientras dure.")
        default:
            EmptyView()
        }
    }

    @ViewBuilder
    private var confirmButtons: some View {
        switch confirming {
        case .endNow(let slotKey, _):
            Button {
                Task { await model.endFast(slotKey) }
            } label: {
                Text("Terminar ahora")
            }
            Button(role: .cancel) {} label: {
                Text("Seguir ayunando")
            }
        case .skip(let slotKey):
            Button {
                Task { await model.skip(slotKey) }
            } label: {
                Text("Hoy no ayuno")
            }
            Button(role: .cancel) {} label: {
                Text("Cancelar")
            }
        default:
            EmptyView()
        }
    }
}

// MARK: - Encabezado

/// Sobre el cielo: el título del estado y, si ayunas, cuánto llevas con su
/// barra; si no, la misma lectura que Hoy.
private struct FastingHeader: View {
    let state: TodayState
    let now: Date

    var body: some View {
        VStack(alignment: .leading, spacing: OrbitaSpace.m) {
            VStack(alignment: .leading, spacing: OrbitaSpace.xs) {
                Text("Ayuno")
                    .orbitaText(.eyebrow)
                    .onSkySecondary()
                TodayView.title(for: state.status)
                    .orbitaText(.title)
                    .onSkyPrimary()
                    .accessibilityAddTraits(.isHeader)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            if let occurrence = state.occurrence, isFasting {
                FastingProgress(occurrence: occurrence, now: now)
            } else {
                TodayReadout(state: state, now: now)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, OrbitaSpace.m)
            }
        }
        .padding(.top, OrbitaSpace.s)
    }

    private var isFasting: Bool {
        switch state.status {
        case .fasting, .extraHours: true
        default: false
        }
    }
}

/// "13:41 de 16 h", la barra con una marca por hora y las horas de inicio y
/// fin. VoiceOver lo lee como un solo elemento, sin segundos.
private struct FastingProgress: View {
    let occurrence: FastOccurrence
    let now: Date

    var body: some View {
        let elapsed = max(0, now.timeIntervalSince(occurrence.start))
        let planned = occurrence.plannedDuration
        let goal = occurrence.start.addingTimeInterval(planned)
        let remaining = goal.timeIntervalSince(now)
        let plannedText = DialFormat.duration(minutes: Int(planned / 60), width: .abbreviated)

        VStack(alignment: .leading, spacing: OrbitaSpace.s) {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline, spacing: OrbitaSpace.s) {
                    clock(elapsed)
                    Text("de \(plannedText)")
                        .font(.title2.weight(.semibold))
                        .onSkySecondary()
                }
                VStack(alignment: .leading, spacing: 0) {
                    clock(elapsed)
                    Text("de \(plannedText)")
                        .font(.title2.weight(.semibold))
                        .onSkySecondary()
                }
            }
            HourBar(progress: planned > 0 ? min(1, elapsed / planned) : 0, hours: Int((planned / 3600).rounded()))
            ViewThatFits(in: .horizontal) {
                HStack(spacing: OrbitaSpace.s) {
                    Text(verbatim: TodayReadout.time(occurrence.start))
                    Spacer(minLength: 0)
                    status(remaining: remaining)
                    Spacer(minLength: 0)
                    Text(verbatim: TodayReadout.time(goal))
                }
                status(remaining: remaining)
            }
            .orbitaText(.footnote)
            .monospacedDigit()
            .onSkySecondary()
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Llevas"))
        .accessibilityValue(Text("\(DialFormat.duration(minutes: Int(elapsed / 60))) de \(DialFormat.duration(minutes: Int(planned / 60))). De \(TodayReadout.time(occurrence.start)) a \(TodayReadout.time(goal))."))
    }

    private func clock(_ elapsed: TimeInterval) -> some View {
        Text(verbatim: Countdown.parts(elapsed, roundingUp: false).main)
            .orbitaText(.display)
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .orbitaNumeric(value: (elapsed / 60).rounded(.down))
            .onSkyPrimary()
    }

    private func status(remaining: TimeInterval) -> Text {
        let minutes = Int((abs(remaining) / 60).rounded(remaining > 0 ? .up : .down))
        let text = DialFormat.duration(minutes: minutes, width: .abbreviated)
        return remaining > 0 ? Text("faltan \(text)") : Text("+\(text) extra")
    }
}

/// Barra de avance con una marca por hora del plan. Solo se ve.
private struct HourBar: View {
    let progress: Double
    let hours: Int

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(.white.opacity(DialMetrics.trackOpacity))
                Capsule()
                    .fill(.orbita(.fastGlow))
                    .frame(width: max(FastingMetrics.bar, geo.size.width * progress))
                    .glow(Glow.arc, color: .orbita(.fastGlow))
                if hours > 1 {
                    HStack(spacing: 0) {
                        ForEach(1..<hours, id: \.self) { _ in
                            Spacer(minLength: 0)
                            Rectangle()
                                .fill(.orbita(.background).opacity(FastingMetrics.markOpacity))
                                .frame(width: OrbitaSpace.hairline)
                        }
                        Spacer(minLength: 0)
                    }
                }
            }
        }
        .frame(height: FastingMetrics.bar)
        .accessibilityHidden(true)
    }
}

/// Medidas de la pestaña Ayuno que no son tokens generales.
enum FastingMetrics {
    /// Alto de la barra de avance.
    static let bar: CGFloat = 10
    /// Marcas de cada hora sobre la barra.
    static let markOpacity: Double = 0.35
    /// Cuadro del ícono de cada fila.
    static let iconTile: CGFloat = 40
    static let iconRadius: CGFloat = 12
    /// Punto de cada hito y la línea que los une.
    static let dot: CGFloat = 12
    static let dotLine: CGFloat = 2
}
