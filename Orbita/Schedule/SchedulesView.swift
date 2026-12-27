import OrbitaCore
import OrbitaData
import OrbitaDesign
import SwiftUI

/// Lo que se está editando: un horario que existe (`id`) o uno nuevo.
struct ScheduleDraft: Equatable {
    var id: UUID?
    var name: String
    var selection: DialSelection
    var weekdays: Weekdays
}

/// Horarios (#16, brief I.8, D-027, D-069): la lista de tus horarios y, al
/// tocar uno o agregar otro, el editor con el dial. Se abre a pantalla
/// completa desde Hoy; al cerrar, Hoy vuelve a leer la base.
///
/// La lista y el editor se intercambian aquí mismo, como los pasos del
/// onboarding, en lugar de empujarse en un `NavigationStack`: el gesto de
/// regresar desde el borde competiría con arrastrar el dial (D-067).
struct SchedulesView: View {
    let onClose: () -> Void

    @State private var model = SchedulesModel()
    @State private var draft: ScheduleDraft?
    /// El horario que se deslizó para borrar, mientras se confirma.
    @State private var pendingDelete: ScheduleSummary?
    @State private var headerHeight: CGFloat?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// De noche como el editor, pero ya entibiándose: así se ve el amanecer.
    /// Aquí el cielo no dice en qué va tu ayuno.
    private static let sky: SkyPhase = .fasting(progress: 0.6)

    var body: some View {
        ZStack {
            if let draft {
                ScheduleEditorView(
                    draft: draft,
                    others: model.schedules.filter { $0.id != draft.id },
                    canDelete: draft.id != nil && model.schedules.count > 1,
                    model: model
                ) { show(nil) }
                    .orbitaTransition(.reveal)
            } else {
                list
                    .orbitaTransition(.reveal)
            }
        }
        .task {
            await model.load()
            #if DEBUG
            openRequested()
            #endif
        }
    }

    // MARK: - Lista

    /// Es un `List` y no un `ScrollView` porque deslizar una fila para borrar
    /// (`swipeActions` [Docs Apple, iOS 15]) solo existe en las listas. Se le
    /// quitan el fondo y los separadores para que se vean las tarjetas.
    ///
    /// Por eso el encabezado se queda fijo y no se va con el scroll, como en
    /// Ayuno: la lista ya trae el suyo, dentro del panel (D-084).
    private var list: some View {
        GeometryReader { geo in
            ZStack(alignment: .top) {
                SkyView(
                    phase: Self.sky,
                    horizon: headerHeight.map { SkyHorizon(textBottom: geo.safeAreaInsets.top + $0) }
                )
                .ignoresSafeArea()
                VStack(spacing: OrbitaSpace.dawn) {
                    listBar
                        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { headerHeight = $0 }
                    rows
                        .floorPanelClipped()
                }
            }
        }
        .skyPhase(Self.sky)
    }

    private var rows: some View {
        List {
            Group {
                ForEach(model.schedules) { schedule in
                    Button {
                        show(ScheduleDraft(id: schedule.id, name: schedule.name, selection: schedule.selection, weekdays: schedule.spec.weekdays))
                    } label: {
                        ScheduleRow(schedule: schedule)
                    }
                    .buttonStyle(.orbitaPress)
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        // El último horario no se borra (D-004).
                        if model.schedules.count > 1 {
                            Button(role: .destructive) {
                                pendingDelete = schedule
                            } label: {
                                Label {
                                    Text("Borrar")
                                } icon: {
                                    Image(systemName: "trash")
                                }
                            }
                        }
                    }
                }
                if model.actionFailed {
                    Notice(Text("No se pudo guardar el cambio"), detail: Text("Intenta de nuevo."))
                }
                if model.isLoaded, freeDays.isEmpty {
                    Text("Todos los días ya tienen horario. Para agregar otro, quita días de alguno.")
                        .orbitaText(.footnote)
                        .foregroundStyle(.orbita(.inkSecondary))
                } else if model.isLoaded, model.schedules.count > 1 {
                    Text("Desliza un horario hacia la izquierda para borrarlo.")
                        .orbitaText(.footnote)
                        .foregroundStyle(.orbita(.inkSecondary))
                }
            }
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
            .listRowInsets(EdgeInsets(
                top: OrbitaSpace.cardGap / 2,
                leading: OrbitaSpace.marginWide,
                bottom: OrbitaSpace.cardGap / 2,
                trailing: OrbitaSpace.marginWide
            ))
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .disabled(model.isWorking)
        .confirmationDialog(
            Text("¿Borrar \(pendingDelete.map { "«\($0.name)»" } ?? "")?"),
            isPresented: Binding(get: { pendingDelete != nil }, set: { if !$0 { pendingDelete = nil } }),
            titleVisibility: .visible
        ) {
            Button(role: .destructive) {
                if let id = pendingDelete?.id {
                    Task { _ = await model.delete(id: id) }
                }
            } label: {
                Text("Borrar horario")
            }
            Button(role: .cancel) {} label: {
                Text("Cancelar")
            }
        } message: {
            Text("Tus ayunos pasados se quedan en tu historial.")
        }
        .scrollBounceBehavior(.basedOnSize)
        .contentMargins(.top, OrbitaSpace.l - OrbitaSpace.cardGap / 2, for: .scrollContent)
        .safeAreaBar(edge: .bottom) {
            if model.isLoaded, !freeDays.isEmpty {
                PrimaryButton(Text("Agregar horario")) {
                    show(ScheduleDraft(
                        id: nil,
                        name: "",
                        selection: ScheduleDialEditor.defaultSelection,
                        weekdays: freeDays
                    ))
                }
                .padding(.horizontal, OrbitaSpace.marginWide)
                .padding(.vertical, OrbitaSpace.m)
            }
        }
    }

    private var listBar: some View {
        HStack(spacing: OrbitaSpace.m) {
            VStack(alignment: .leading, spacing: OrbitaSpace.xs) {
                Text("Ayuno")
                    .orbitaText(.eyebrow)
                    .onSkySecondary()
                Text("Horarios")
                    .orbitaText(.title)
                    .onSkyPrimary()
                    .accessibilityAddTraits(.isHeader)
            }
            Spacer()
            Button(action: onClose) {
                Text("Listo")
                    .orbitaText(.bodyEmphasized)
                    // Como los botones de barra del sistema: no crece con el
                    // texto grande, para que "Horarios" quepa entero, y se ve
                    // en grande al mantenerlo presionado.
                    .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                    .foregroundStyle(.white)
                    .padding(.horizontal, OrbitaSpace.l)
                    .frame(minHeight: OrbitaSpace.minControl)
            }
            .glassControl(onSky: true, in: RoundedRectangle(cornerRadius: OrbitaSpace.controlRadius, style: .continuous))
            .buttonStyle(.orbitaPress)
            .accessibilityShowsLargeContentViewer()
        }
        .padding(.horizontal, OrbitaSpace.marginWide)
        .padding(.top, OrbitaSpace.s)
    }

    /// Los días que todavía no tienen horario: con esos empieza uno nuevo.
    private var freeDays: Weekdays {
        model.schedules
            .filter(\.spec.isActive)
            .reduce(Weekdays.everyDay) { $0.subtracting($1.spec.weekdays) }
    }

    private func show(_ next: ScheduleDraft?) {
        withOrbitaAnimation(.reveal, reduceMotion: reduceMotion) { draft = next }
    }

    #if DEBUG
    private func openRequested() {
        guard draft == nil, let first = model.schedules.first else { return }
        switch SchedulesDemo.requested {
        case "new":
            draft = ScheduleDraft(id: nil, name: "", selection: ScheduleDialEditor.defaultSelection, weekdays: freeDays)
        case "edit":
            draft = ScheduleDraft(id: first.id, name: first.name, selection: first.selection, weekdays: first.spec.weekdays)
        case "conflict":
            // Con los horarios demo: el domingo choca y el sábado se recorta.
            draft = ScheduleDraft(id: first.id, name: first.name, selection: first.selection, weekdays: first.spec.weekdays.union(.sunday))
        default:
            break
        }
    }
    #endif
}

/// Un horario en la lista: su dial en chico, nombre, horas y los días en que
/// aplica. El dial no agrega nada a VoiceOver: la fila ya dice las horas.
private struct ScheduleRow: View {
    let schedule: ScheduleSummary
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        HStack(spacing: OrbitaSpace.m) {
            VStack(alignment: .leading, spacing: OrbitaSpace.s) {
                // Con letra de accesibilidad el dial va arriba: al lado le
                // quitaba ancho a las horas y las partía en tres renglones.
                let layout = typeSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(alignment: .leading, spacing: OrbitaSpace.s))
                    : AnyLayout(HStackLayout(spacing: OrbitaSpace.m))
                layout {
                    ScheduleMiniDial(selection: schedule.selection)
                    VStack(alignment: .leading, spacing: OrbitaSpace.xxs) {
                        Text(verbatim: schedule.name)
                            .orbitaText(.bodyEmphasized)
                            .foregroundStyle(.orbita(.ink))
                        Text(verbatim: "\(DialFormat.time(minute: schedule.selection.startMinute)) → \(DialFormat.time(minute: schedule.selection.endMinute)) · \(DialFormat.duration(minutes: schedule.selection.durationMinutes, width: .abbreviated))")
                            .orbitaText(.footnote)
                            .monospacedDigit()
                            .foregroundStyle(.orbita(.inkSecondary))
                    }
                }
                WeekdayDots(days: schedule.spec.weekdays)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.orbita(.inkSecondary))
        }
        .multilineTextAlignment(.leading)
        .padding(OrbitaSpace.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .surfaceFlat()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: schedule.name))
        .accessibilityValue(Text("De \(DialFormat.time(minute: schedule.selection.startMinute)) a \(DialFormat.time(minute: schedule.selection.endMinute)), \(DialFormat.duration(minutes: schedule.selection.durationMinutes)) de ayuno. \(WeekdayFormat.list(schedule.spec.weekdays))."))
        .accessibilityAddTraits(.isButton)
        .accessibilityHint(Text("Abre el editor"))
    }
}

/// Los siete días en fila: relleno el que tiene este horario. Solo se ve;
/// VoiceOver lee los días con su nombre en la fila.
private struct WeekdayDots: View {
    let days: Weekdays

    var body: some View {
        HStack(spacing: OrbitaSpace.xs) {
            ForEach(WeekdayFormat.ordered(), id: \.self) { weekday in
                let isOn = days.contains(weekday: weekday)
                Text(verbatim: WeekdayFormat.letter(weekday))
                    .orbitaText(.footnote)
                    .fontWeight(.semibold)
                    .foregroundStyle(.orbita(isOn ? .onFast : .inkSecondary))
                    .frame(width: ScheduleMetrics.dot, height: ScheduleMetrics.dot)
                    .background(.orbita(isOn ? .fast : .surfaceRaised), in: Circle())
            }
        }
        // Las letras no crecen sin límite: el círculo es de tamaño fijo.
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .accessibilityHidden(true)
    }
}

/// Medidas de Horarios que no son tokens generales.
enum ScheduleMetrics {
    /// Círculo de cada día en la lista.
    static let dot: CGFloat = 30
    /// Letras máximas del nombre de un horario.
    static let nameLimit = 30
}
