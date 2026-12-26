import OrbitaCore
import OrbitaDesign
import SwiftUI

/// A dónde se navega desde la pestaña Ayuno.
enum HistoryRoute: Hashable {
    case list
    case fast(String)
}

/// Historial de ayunos (#20, brief I.8): la gráfica de 7 o 30 días y tus
/// ayunos semana a semana. Se empuja desde Ayuno, con la barra de pestañas
/// a la vista, y cada fila abre el detalle.
struct HistoryView: View {
    @Bindable var model: HistoryModel
    /// Abre Horarios desde el estado vacío.
    let onSchedules: () -> Void

    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        ZStack {
            AnimatedSkyView(phase: .window)
                .ignoresSafeArea()
            GeometryReader { geo in
                ScrollView {
                    VStack(spacing: OrbitaSpace.l) {
                        header
                            .padding(.horizontal, OrbitaSpace.marginWide)
                        panel
                    }
                    .frame(minHeight: geo.size.height, alignment: .top)
                }
                .scrollBounceBehavior(.basedOnSize)
            }
        }
        .skyPhase(.window)
        .navigationTitle(Text("Historial"))
        // El título ya está sobre el cielo; en la barra solo queda el botón
        // de regresar [Docs Apple: `toolbar(removing: .title)`, iOS 18].
        .toolbarTitleDisplayMode(.inline)
        .toolbar(removing: .title)
        .task {
            #if DEBUG
            if ProcessInfo.processInfo.environment["ORBITA_HISTORY_PERIOD"] == "30" { model.period = .month }
            #endif
            await model.load()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { Task { await model.load() } }
        }
    }

    // MARK: - Encabezado

    private var header: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .bottom, spacing: OrbitaSpace.m) {
                titles
                Spacer(minLength: 0)
                if !model.fasts.isEmpty { periodPicker.fixedSize() }
            }
            VStack(alignment: .leading, spacing: OrbitaSpace.m) {
                titles
                if !model.fasts.isEmpty { periodPicker }
            }
        }
        .padding(.top, OrbitaSpace.s)
    }

    private var titles: some View {
        VStack(alignment: .leading, spacing: OrbitaSpace.xs) {
            Text("Ayuno · Historial")
                .orbitaText(.eyebrow)
                .onSkySecondary()
            Text("Tus ayunos")
                .orbitaText(.title)
                .onSkyPrimary()
                .accessibilityAddTraits(.isHeader)
        }
    }

    private var periodPicker: some View {
        Picker(selection: $model.period) {
            Text("7 días").tag(HistoryModel.Period.week)
            Text("30 días").tag(HistoryModel.Period.month)
        } label: {
            Text("Periodo")
        }
        .pickerStyle(.segmented)
        // Va sobre el cielo, que es oscuro también en modo claro: con el
        // texto negro del sistema, lo no elegido se pierde (D-081).
        .environment(\.colorScheme, .dark)
    }

    // MARK: - Panel

    private var panel: some View {
        VStack(alignment: .leading, spacing: OrbitaSpace.cardGap) {
            if model.actionFailed {
                Notice(Text("No se pudo guardar el cambio"), detail: Text("Intenta de nuevo."))
            }
            if model.isLoaded, model.fasts.isEmpty {
                EmptyHistoryCard(onSchedules: onSchedules)
            }
            if model.isLoaded {
                HistorySummaryCard(summary: model.summary, period: model.period)
            }
            ForEach(model.weeks) { week in
                WeekSection(week: week)
            }
        }
        .padding(.horizontal, OrbitaSpace.margin)
        .padding(.top, OrbitaSpace.l)
        .padding(.bottom, OrbitaSpace.xl)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .floorPanel()
        .background(alignment: .bottom) {
            // Suelo debajo del panel para el rebote del scroll, igual que Ayuno.
            Rectangle()
                .fill(.orbita(.background))
                .frame(height: FastingMetrics.overscroll)
                .offset(y: FastingMetrics.overscroll)
                .accessibilityHidden(true)
        }
    }
}

// MARK: - Semana

/// "Semana · 2 a 8 nov", cuántos cumpliste y una fila por ayuno.
private struct WeekSection: View {
    let week: HistoryWeek

    var body: some View {
        VStack(alignment: .leading, spacing: OrbitaSpace.s) {
            HStack(alignment: .firstTextBaseline) {
                Text("Semana · \(HistoryFormat.range(week.start, week.end))")
                    .orbitaText(.eyebrow)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: OrbitaSpace.s)
                if week.fastCount > 0 {
                    Text("\(week.completedCount) de \(week.fastCount) cumplidos")
                        .orbitaText(.footnote)
                }
            }
            .foregroundStyle(.orbita(.inkSecondary))
            .padding(.horizontal, OrbitaSpace.xs)
            .padding(.top, OrbitaSpace.s)

            VStack(spacing: 0) {
                ForEach(Array(week.fasts.enumerated()), id: \.element.id) { index, fast in
                    if index > 0 { CardDivider() }
                    NavigationLink(value: HistoryRoute.fast(fast.id)) {
                        HistoryRow(fast: fast)
                    }
                    .buttonStyle(.orbitaPress)
                }
            }
            .padding(.horizontal, OrbitaSpace.cardPadding)
            .padding(.vertical, OrbitaSpace.xs)
            .surfaceFlat()
        }
    }
}

/// "Dom 8 · sáb 20:00 → 13:40 · 17 h 40 min · 1 h 40 min extra".
private struct HistoryRow: View {
    let fast: PastFast

    var body: some View {
        HStack(spacing: OrbitaSpace.m) {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .center, spacing: OrbitaSpace.m) {
                    leading
                    Spacer(minLength: 0)
                    trailing(alignment: .trailing)
                }
                VStack(alignment: .leading, spacing: OrbitaSpace.xs) {
                    leading
                    trailing(alignment: .leading)
                }
            }
            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.orbita(.inkSecondary))
                .accessibilityHidden(true)
        }
        .padding(.vertical, OrbitaSpace.m)
        .frame(minHeight: OrbitaSpace.minControl)
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: HistoryFormat.dayLong(fast.day)))
        .accessibilityValue(accessibilityValue)
    }

    private var leading: some View {
        VStack(alignment: .leading, spacing: OrbitaSpace.xxs) {
            Text(verbatim: HistoryFormat.dayTitle(fast.day))
                .orbitaText(.bodyEmphasized)
                .foregroundStyle(.orbita(.ink))
            Text(verbatim: span)
                .orbitaText(.footnote)
                .monospacedDigit()
                .foregroundStyle(.orbita(.inkSecondary))
        }
    }

    private func trailing(alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment, spacing: OrbitaSpace.xxs) {
            if fast.isFast {
                Text(verbatim: HistoryFormat.duration(fast.duration))
                    .orbitaText(.bodyEmphasized)
                    .monospacedDigit()
                    .foregroundStyle(.orbita(.ink))
            }
            HistoryFormat.outcome(fast)
                .orbitaText(.footnote)
                .foregroundStyle(.orbita(.inkSecondary))
        }
    }

    /// "sáb 20:00 → 13:40": del inicio al fin, en la zona donde pasó.
    private var span: String {
        let occurrence = fast.occurrence
        let start = HistoryFormat.weekdayTime(occurrence.start, in: fast.timeZone)
        let end = HistoryFormat.time(occurrence.end ?? occurrence.plannedEnd, in: fast.timeZone)
        return "\(start) → \(end)"
    }

    private var accessibilityValue: Text {
        let occurrence = fast.occurrence
        let start = HistoryFormat.weekdayTime(occurrence.start, in: fast.timeZone)
        let end = HistoryFormat.time(occurrence.end ?? occurrence.plannedEnd, in: fast.timeZone)
        guard fast.isFast else { return Text("No ayunaste. Plan de \(start) a \(end).") }
        let duration = DialFormat.duration(minutes: Int(fast.duration / 60))
        return Text("De \(start) a \(end), \(duration). \(HistoryFormat.outcome(fast))")
    }
}

// MARK: - Vacío

/// Sin ayunos todavía. No ofrece "Empezar un ayuno ahora": solo se ayuna por
/// horario, con arranque automático (D-004, D-005, `docs/design/README.md`).
private struct EmptyHistoryCard: View {
    let onSchedules: () -> Void

    var body: some View {
        VStack(spacing: OrbitaSpace.m) {
            Image(systemName: "moon.stars")
                .font(.largeTitle)
                .foregroundStyle(.orbita(.inkSecondary))
                .accessibilityHidden(true)
            Text("Aún no hay ayunos")
                .orbitaText(.title)
                .foregroundStyle(.orbita(.ink))
                .accessibilityAddTraits(.isHeader)
            Text("Cuando termine el primero, aparece aquí con sus horas.")
                .orbitaText(.body)
                .foregroundStyle(.orbita(.inkSecondary))
                .multilineTextAlignment(.center)
            PrimaryButton(Text("Ver mi horario")) { onSchedules() }
                .padding(.top, OrbitaSpace.s)
        }
        .padding(OrbitaSpace.cardPadding)
        .frame(maxWidth: .infinity)
        .surfaceFlat()
    }
}
