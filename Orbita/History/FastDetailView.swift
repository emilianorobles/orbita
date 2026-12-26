import OrbitaCore
import OrbitaDesign
import SwiftUI

/// El detalle de un ayuno pasado (#20): sus horas, cómo terminó y su nota.
/// Desde aquí se corrigen las horas, la nota y "No ayuné". Agua y "Respira
/// con la luna" del diseño llegan con M4; el XP y la estrella, con M3.
struct FastDetailView: View {
    let model: HistoryModel
    let slotKey: String

    @State private var editing: EditFastRequest?
    @State private var editsNote = false
    @State private var confirmsNotFasted = false

    var body: some View {
        Group {
            if let fast = model.fast(slotKey) {
                content(fast)
            } else {
                AnimatedSkyView(phase: .window).ignoresSafeArea()
            }
        }
        .navigationTitle(Text("Ayuno"))
        .toolbarTitleDisplayMode(.inline)
        .toolbar(removing: .title)
        .toolbar {
            if model.fast(slotKey)?.isFast == true {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Task { await openEditor() }
                    } label: {
                        Text("Editar horas")
                    }
                    // El vidrio toma el color del cielo: el índigo del acento
                    // se pierde sobre el lila (D-081).
                    .tint(.orbita(.ink))
                    .disabled(model.isWorking)
                }
            }
        }
        .sheet(item: $editing) { request in
            EditFastSheet(request: request) { start, end in
                Task { await model.edit(slotKey, start: start, end: end) }
            }
        }
        .sheet(isPresented: $editsNote) {
            NoteSheet(note: model.notes[slotKey] ?? "") { text in
                Task { await model.setNote(slotKey, text) }
            }
        }
    }

    private func content(_ fast: PastFast) -> some View {
        let sky: SkyPhase = fast.isFast ? .fasting(progress: min(1, fast.completion ?? 0)) : .window
        return ZStack {
            AnimatedSkyView(phase: sky)
                .ignoresSafeArea()
            GeometryReader { geo in
                ScrollView {
                    VStack(spacing: OrbitaSpace.l) {
                        DetailHeader(fast: fast, scheduleName: scheduleName(fast))
                            .padding(.horizontal, OrbitaSpace.marginWide)
                        panel(fast)
                    }
                    .frame(minHeight: geo.size.height, alignment: .top)
                }
                .scrollBounceBehavior(.basedOnSize)
            }
        }
        .skyPhase(sky)
    }

    private func scheduleName(_ fast: PastFast) -> String? {
        if case .schedule(let id) = fast.occurrence.origin { return model.scheduleNames[id] }
        return nil
    }

    // MARK: - Panel

    private func panel(_ fast: PastFast) -> some View {
        VStack(spacing: OrbitaSpace.cardGap) {
            if model.actionFailed {
                Notice(Text("No se pudo guardar el cambio"), detail: Text("Intenta de nuevo."))
            }
            if fast.isFast {
                FactsCard(fast: fast)
            }
            noteCard
            actionCard(fast)
        }
        .padding(.horizontal, OrbitaSpace.margin)
        .padding(.top, OrbitaSpace.l)
        .padding(.bottom, OrbitaSpace.xl)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .floorPanel()
        .background(alignment: .bottom) {
            Rectangle()
                .fill(.orbita(.background))
                .frame(height: FastingMetrics.overscroll)
                .offset(y: FastingMetrics.overscroll)
                .accessibilityHidden(true)
        }
        .disabled(model.isWorking)
    }

    private var noteCard: some View {
        FastingCard(title: Text("Nota")) {
            let note = model.notes[slotKey]
            CardRow(
                icon: "square.and.pencil",
                title: note.map { Text(verbatim: $0) } ?? Text("Agregar una nota"),
                detail: note == nil ? Text("Cómo te sentiste, qué te ayudó o qué cambiarías.") : Text("Editar nota")
            ) { editsNote = true }
        }
    }

    @ViewBuilder
    private func actionCard(_ fast: PastFast) -> some View {
        FastingCard(title: Text("Corregir")) {
            if fast.isFast {
                CardRow(
                    icon: "moon.zzz",
                    title: Text("No ayuné"),
                    detail: Text("Queda como día sin ayuno: no suma ni rompe tu racha.")
                ) { confirmsNotFasted = true }
                    // En la fila: la hoja sale junto a lo que tocaste [HIG Action sheets].
                    .confirmationDialog(Text("¿No ayunaste ese día?"), isPresented: $confirmsNotFasted, titleVisibility: .visible) {
                        Button(role: .destructive) {
                            Task { await model.markNotFasted(slotKey) }
                        } label: {
                            Text("No ayuné")
                        }
                        Button(role: .cancel) {} label: {
                            Text("Cancelar")
                        }
                    } message: {
                        Text("Se borran sus horas y queda como día de descanso. Lo puedes deshacer.")
                    }
            } else {
                CardRow(
                    icon: "arrow.uturn.backward",
                    title: Text("Sí ayuné"),
                    detail: Text("Vuelve a contar con las horas de tu plan. Luego puedes corregirlas.")
                ) { Task { await model.markFasted(slotKey) } }
            }
        }
    }

    private func openEditor() async {
        guard let fast = model.fast(slotKey), let limits = await model.editLimits(for: slotKey) else { return }
        editing = EditFastRequest(
            slotKey: slotKey,
            limits: limits,
            start: fast.occurrence.start,
            end: fast.occurrence.end ?? limits.naturalEnd(forStart: fast.occurrence.start),
            timeZone: fast.timeZone
        )
    }
}

// MARK: - Encabezado

/// Sobre el cielo: el día, cuánto duró y una barra del inicio al fin con la meta.
private struct DetailHeader: View {
    let fast: PastFast
    let scheduleName: String?

    var body: some View {
        VStack(alignment: .leading, spacing: OrbitaSpace.m) {
            VStack(alignment: .leading, spacing: OrbitaSpace.xs) {
                Group {
                    if let scheduleName {
                        Text(verbatim: "\(HistoryFormat.dayLong(fast.day)) · \(scheduleName)")
                    } else {
                        Text(verbatim: HistoryFormat.dayLong(fast.day))
                    }
                }
                .orbitaText(.eyebrow)
                .onSkySecondary()

                if fast.isFast {
                    Text(verbatim: HistoryFormat.duration(fast.duration))
                        .orbitaText(.display)
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                        .onSkyPrimary()
                        .accessibilityAddTraits(.isHeader)
                } else {
                    Text("No ayunaste")
                        .orbitaText(.title)
                        .onSkyPrimary()
                        .accessibilityAddTraits(.isHeader)
                }
            }

            if fast.isFast {
                bar
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: OrbitaSpace.s) {
                        Text(verbatim: HistoryFormat.weekdayTime(fast.occurrence.start, in: fast.timeZone))
                        Spacer(minLength: 0)
                        goal.fontWeight(.semibold)
                        Spacer(minLength: 0)
                        Text(verbatim: HistoryFormat.weekdayTime(fast.occurrence.end ?? fast.occurrence.plannedEnd, in: fast.timeZone))
                    }
                    goal.fontWeight(.semibold)
                }
                .orbitaText(.footnote)
                .monospacedDigit()
                .onSkySecondary()
                .accessibilityElement(children: .combine)
            }
        }
        .padding(.top, OrbitaSpace.s)
    }

    /// "Meta 16 h · cumplida".
    private var goal: Text {
        let planned = HistoryFormat.duration(fast.plannedDuration)
        switch fast.outcome {
        case .completed: return Text("Meta \(planned) · cumplida")
        case .extra: return Text("Meta \(planned) · \(HistoryFormat.duration(fast.extra)) extra")
        case .endedEarly: return Text("Meta \(planned) · \(HistoryFormat.percent(fast.completion ?? 0))")
        case .notFasted: return Text("Meta \(planned)")
        }
    }

    /// Lo ayunado contra la meta; si hubo horas extra, la meta queda marcada
    /// y lo de más va en dorado, como la estela de Hoy (D-068).
    private var bar: some View {
        let total = max(fast.duration, fast.plannedDuration)
        let goalShare = total > 0 ? fast.plannedDuration / total : 1
        let doneShare = total > 0 ? min(fast.duration, fast.plannedDuration) / total : 0
        return GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(.white.opacity(DialMetrics.trackOpacity))
                if fast.outcome == .extra {
                    Capsule()
                        .fill(.orbita(.starDeep))
                        .frame(width: geo.size.width)
                        .glow(Glow.arc, color: .orbita(.starDeep))
                }
                Capsule()
                    .fill(.orbita(.fastGlow))
                    .frame(width: max(HistoryMetrics.detailBar, geo.size.width * (fast.outcome == .extra ? goalShare : doneShare)))
                    .glow(Glow.arc, color: .orbita(.fastGlow))
            }
        }
        .frame(height: HistoryMetrics.detailBar)
        .accessibilityHidden(true)
    }
}

// MARK: - Datos

/// Inicio, fin, meta y resultado en dos columnas (una con texto grande).
private struct FactsCard: View {
    let fast: PastFast

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let columns = typeSize.isAccessibilitySize ? 1 : 2
        LazyVGrid(
            columns: Array(repeating: GridItem(.flexible(), spacing: OrbitaSpace.m, alignment: .topLeading), count: columns),
            alignment: .leading,
            spacing: OrbitaSpace.m
        ) {
            fact(Text("Inicio"), Text(verbatim: HistoryFormat.weekdayTime(fast.occurrence.start, in: fast.timeZone)))
            fact(Text("Fin"), Text(verbatim: HistoryFormat.weekdayTime(fast.occurrence.end ?? fast.occurrence.plannedEnd, in: fast.timeZone)))
            fact(Text("Meta"), Text(verbatim: HistoryFormat.duration(fast.plannedDuration)))
            fact(Text("Resultado"), HistoryFormat.outcome(fast))
        }
        .padding(OrbitaSpace.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .surfaceFlat()
    }

    private func fact(_ label: Text, _ value: Text) -> some View {
        VStack(alignment: .leading, spacing: OrbitaSpace.xxs) {
            label
                .orbitaText(.eyebrow)
                .foregroundStyle(.orbita(.inkSecondary))
            value
                .orbitaText(.bodyEmphasized)
                .monospacedDigit()
                .foregroundStyle(.orbita(.ink))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}
