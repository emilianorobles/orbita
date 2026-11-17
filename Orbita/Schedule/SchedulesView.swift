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
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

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

    private var list: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: OrbitaSpace.cardGap) {
                Text("Cada día de la semana puede tener un horario. Toca uno para cambiarlo.")
                    .orbitaText(.body)
                    .foregroundStyle(.orbita(.inkSecondary))
                ForEach(model.schedules) { schedule in
                    Button {
                        show(ScheduleDraft(id: schedule.id, name: schedule.name, selection: schedule.selection, weekdays: schedule.spec.weekdays))
                    } label: {
                        ScheduleRow(schedule: schedule)
                    }
                    .buttonStyle(.orbitaPress)
                }
                // Va en el contenido y no en la barra: con texto grande
                // taparía la lista.
                if model.isLoaded, freeDays.isEmpty {
                    Text("Todos los días ya tienen horario. Para agregar otro, quita días de alguno.")
                        .orbitaText(.footnote)
                        .foregroundStyle(.orbita(.inkSecondary))
                }
            }
            .padding(.horizontal, OrbitaSpace.marginWide)
            .padding(.bottom, OrbitaSpace.l)
        }
        .scrollBounceBehavior(.basedOnSize)
        .background(.orbita(.background))
        .safeAreaBar(edge: .top) { listBar }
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
            Text("Horarios")
                .orbitaText(.title)
                .foregroundStyle(.orbita(.ink))
                .accessibilityAddTraits(.isHeader)
            Spacer()
            Button(action: onClose) {
                Text("Listo")
                    .orbitaText(.bodyEmphasized)
                    .foregroundStyle(.orbita(.ink))
                    .padding(.horizontal, OrbitaSpace.l)
                    .frame(minHeight: OrbitaSpace.minControl)
            }
            .glassControl(in: RoundedRectangle(cornerRadius: OrbitaSpace.controlRadius, style: .continuous))
            .buttonStyle(.orbitaPress)
        }
        .padding(.horizontal, OrbitaSpace.marginWide)
        .padding(.vertical, OrbitaSpace.s)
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

/// Un horario en la lista: nombre, horas y los días en que aplica.
private struct ScheduleRow: View {
    let schedule: ScheduleSummary

    var body: some View {
        HStack(spacing: OrbitaSpace.m) {
            VStack(alignment: .leading, spacing: OrbitaSpace.s) {
                VStack(alignment: .leading, spacing: OrbitaSpace.xxs) {
                    Text(verbatim: schedule.name)
                        .orbitaText(.bodyEmphasized)
                        .foregroundStyle(.orbita(.ink))
                    Text(verbatim: "\(DialFormat.time(minute: schedule.selection.startMinute)) → \(DialFormat.time(minute: schedule.selection.endMinute)) · \(DialFormat.duration(minutes: schedule.selection.durationMinutes, width: .abbreviated))")
                        .orbitaText(.footnote)
                        .monospacedDigit()
                        .foregroundStyle(.orbita(.inkSecondary))
                }
                WeekdayDots(days: schedule.spec.weekdays)
            }
            Spacer(minLength: 0)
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
