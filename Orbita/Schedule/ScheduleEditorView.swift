import OrbitaCore
import OrbitaData
import OrbitaDesign
import SwiftUI

/// El editor de un horario (#16, brief I.8): nombre, dial con presets y días
/// de la semana. Avisa si choca con otro horario (no se puede guardar,
/// D-027) y si un ayuno se recorta con el del día siguiente (sí se puede).
struct ScheduleEditorView: View {
    /// Los demás horarios, para revisar conflictos y recortes.
    let others: [ScheduleSummary]
    let canDelete: Bool
    let model: SchedulesModel
    /// Cierra el editor y vuelve a la lista.
    let onDone: () -> Void

    private let original: ScheduleDraft
    @State private var name: String
    @State private var selection: DialSelection
    @State private var weekdays: Weekdays
    @State private var confirmsDelete = false
    /// Un solo id por visita al editor: un doble toque guarda una sola vez.
    @State private var commandID = UUID()
    @FocusState private var nameFocused: Bool

    init(draft: ScheduleDraft, others: [ScheduleSummary], canDelete: Bool, model: SchedulesModel, onDone: @escaping () -> Void) {
        original = draft
        self.others = others
        self.canDelete = canDelete
        self.model = model
        self.onDone = onDone
        _name = State(initialValue: draft.name)
        _selection = State(initialValue: draft.selection)
        _weekdays = State(initialValue: draft.weekdays)
    }

    var body: some View {
        ZStack {
            SkyView(phase: OnboardingView.sky)
                .ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: OrbitaSpace.l) {
                    nameField
                    ScheduleDialEditor(selection: $selection)
                    WeekdayPicker(weekdays: $weekdays)
                    notices
                    Text("El ayuno que ya está corriendo no cambia. Lo nuevo aplica desde el siguiente.")
                        .orbitaText(.footnote)
                        .onSkySecondary()
                    if canDelete {
                        SecondaryButtonOnSky(Text("Borrar horario")) { confirmsDelete = true }
                    }
                }
                .padding(.horizontal, OrbitaSpace.marginWide)
                .padding(.bottom, OrbitaSpace.l)
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollDismissesKeyboard(.interactively)
            .fadesAboveBottomBar()
            .safeAreaBar(edge: .top) { topBar }
            .safeAreaBar(edge: .bottom) {
                PrimaryButton(Text("Guardar horario")) { save() }
                    .disabled(!canSave)
                    .opacity(canSave ? 1 : ScheduleEditorMetrics.disabledOpacity)
                    .padding(.horizontal, OrbitaSpace.marginWide)
                    .padding(.vertical, OrbitaSpace.m)
            }
        }
        .disabled(model.isWorking)
        .confirmationDialog(
            Text("¿Borrar \(displayName)?"),
            isPresented: $confirmsDelete,
            titleVisibility: .visible
        ) {
            Button(role: .destructive) {
                delete()
            } label: {
                Text("Borrar horario")
            }
            Button(role: .cancel) {} label: {
                Text("Cancelar")
            }
        } message: {
            Text("Tus ayunos pasados se quedan en tu historial.")
        }
    }

    // MARK: - Partes

    private var topBar: some View {
        HStack(spacing: OrbitaSpace.m) {
            Button(action: onDone) {
                Image(systemName: "chevron.left")
                    .font(.body.weight(.semibold))
                    // Como el botón Atrás del sistema: no crece con el texto
                    // grande y se ve en grande al mantenerlo presionado.
                    .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                    .foregroundStyle(.white)
                    .frame(width: OrbitaSpace.minControl, height: OrbitaSpace.minControl)
            }
            .glassControl(onSky: true, in: Circle())
            .buttonStyle(.orbitaPress)
            .accessibilityLabel(Text("Atrás"))
            .accessibilityShowsLargeContentViewer()

            (original.id == nil ? Text("Nuevo horario") : Text("Editar horario"))
                .orbitaText(.eyebrow)
                .onSkySecondary()
                .accessibilityAddTraits(.isHeader)
            Spacer()
        }
        .padding(.horizontal, OrbitaSpace.marginWide)
        .padding(.vertical, OrbitaSpace.s)
    }

    private var nameField: some View {
        TextField(text: $name, prompt: Text("Nombre del horario").foregroundStyle(.white.opacity(OnSky.secondaryOpacity))) {
            Text("Nombre del horario")
        }
        .orbitaText(.bodyEmphasized)
        .foregroundStyle(.white)
        .tint(.white)
        .submitLabel(.done)
        .focused($nameFocused)
        .onSubmit { nameFocused = false }
        .onChange(of: name) { _, new in
            if new.count > ScheduleMetrics.nameLimit { name = String(new.prefix(ScheduleMetrics.nameLimit)) }
        }
        .padding(.horizontal, OrbitaSpace.cardPadding)
        .frame(minHeight: OrbitaSpace.minControl)
        .glassControl(onSky: true, in: RoundedRectangle(cornerRadius: OrbitaSpace.controlRadius, style: .continuous))
    }

    @ViewBuilder
    private var notices: some View {
        if model.actionFailed {
            Notice(Text("No se pudo guardar el cambio"), detail: Text("Intenta de nuevo."))
        }
        if weekdays.isEmpty {
            Notice(Text("Elige al menos un día"), detail: Text("Un horario sin días no se puede guardar."))
        }
        ForEach(conflicts, id: \.self) { conflict in
            Notice(
                Text("Choca con \(otherName(conflict.scheduleID))"),
                detail: Text("Los dos tienen \(WeekdayFormat.list(conflict.days)). Un día solo puede tener un horario: quítalo de uno de los dos.")
            )
        }
        // Los recortes solo importan si se puede guardar.
        if conflicts.isEmpty {
            ForEach(overlaps, id: \.self) { overlap in
                let day = WeekdayFormat.name(overlap.weekday)
                let lost = DialFormat.duration(minutes: overlap.minutes)
                let other = otherName(overlap.scheduleID)
                Notice(
                    Text("Un ayuno se recorta"),
                    detail: overlap.trimsCandidate
                        ? Text("El ayuno de \(other) del día anterior todavía no termina: el del \(day) de este horario empieza \(lost) más tarde.")
                        : Text("Este ayuno todavía no termina cuando toca el del \(day) de \(other): ese empieza \(lost) más tarde.")
                )
            }
        }
    }

    // MARK: - Reglas

    private var candidate: ScheduleSpec {
        ScheduleSpec(
            // Un horario nuevo todavía no tiene id: cualquiera sirve para comparar.
            id: original.id ?? ScheduleEditorMetrics.newID,
            startMinuteOfDay: selection.startMinute,
            fastingMinutes: selection.durationMinutes,
            weekdays: weekdays
        )
    }

    private var conflicts: [ScheduleConflict] {
        ScheduleRules.conflicts(of: candidate, with: others.map(\.spec))
    }

    private var overlaps: [ScheduleOverlap] {
        ScheduleRules.overlaps(of: candidate, with: others.map(\.spec))
    }

    private var canSave: Bool {
        !weekdays.isEmpty && conflicts.isEmpty
    }

    /// El nombre escrito o, si lo dejaste vacío, uno por defecto.
    private var savedName: String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? String(localized: "Mi horario") : trimmed
    }

    /// El nombre entre comillas, para los textos que hablan de este horario.
    private var displayName: String { "«\(savedName)»" }

    private func otherName(_ id: UUID) -> String {
        "«\(others.first { $0.id == id }?.name ?? "")»"
    }

    // MARK: - Acciones

    private func save() {
        guard canSave else { return }
        nameFocused = false
        let unchanged = original.id != nil
            && ScheduleDraft(id: original.id, name: savedName, selection: selection, weekdays: weekdays) == original
        if unchanged {
            onDone()
            return
        }
        Task {
            if await model.save(id: original.id, name: savedName, selection: selection, weekdays: weekdays, commandID: commandID) {
                onDone()
            }
        }
    }

    private func delete() {
        guard let id = original.id else { return }
        Task {
            if await model.delete(id: id) { onDone() }
        }
    }
}

/// Los siete días como botones: tocar uno lo prende o lo apaga.
private struct WeekdayPicker: View {
    @Binding var weekdays: Weekdays

    var body: some View {
        HStack(spacing: OrbitaSpace.xs) {
            ForEach(WeekdayFormat.ordered(), id: \.self) { weekday in
                let day = Weekdays(weekday: weekday)
                let isOn = weekdays.contains(day)
                Button {
                    weekdays.formSymmetricDifference(day)
                } label: {
                    Text(verbatim: WeekdayFormat.letter(weekday))
                        .orbitaText(.bodyEmphasized)
                        // El círculo no crece: la letra se ve en grande al
                        // mantenerlo presionado (Large Content Viewer).
                        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, minHeight: OrbitaSpace.minControl)
                        // Igual que los presets: el elegido lleva contorno
                        // blanco. El apagado, además, se ve más tenue.
                        .overlay {
                            if isOn {
                                Circle().strokeBorder(.white, lineWidth: OrbitaSpace.selectedBorder)
                            }
                        }
                }
                .glassControl(onSky: true, in: Circle())
                .buttonStyle(.orbitaPress)
                .opacity(isOn ? 1 : ScheduleEditorMetrics.offDayOpacity)
                .accessibilityLabel(Text(verbatim: WeekdayFormat.name(weekday)))
                .accessibilityAddTraits(isOn ? .isSelected : [])
                .accessibilityShowsLargeContentViewer {
                    Text(verbatim: WeekdayFormat.name(weekday))
                }
            }
        }
        .orbitaHaptic(.dialStep, trigger: weekdays)
    }
}

private enum ScheduleEditorMetrics {
    /// "Guardar" cuando no se puede guardar.
    static let disabledOpacity: Double = 0.5
    /// Un día apagado: tenue, pero todavía se lee la letra.
    static let offDayOpacity: Double = 0.55
    static let newID = UUID(uuidString: "00000000-0000-0000-0000-0000000000E0")!
}
