import OrbitaCore
import OrbitaData
import OrbitaDesign
import SwiftUI

/// Lo que necesita la hoja de "Empecé más tarde".
struct StartedLateRequest: Identifiable {
    let slotKey: String
    /// El inicio del plan: no se puede poner antes.
    let earliest: Date
    /// El inicio que tiene ahora.
    let current: Date
    let plannedDuration: TimeInterval

    var id: String { slotKey }
}

/// "Empecé más tarde" (D-008): eliges tu inicio real y la hoja te dice a qué
/// hora termina ahora el ayuno, porque el fin se corre para conservar la duración.
struct StartedLateSheet: View {
    let request: StartedLateRequest
    let onSave: (Date) -> Void

    @State private var start: Date
    @Environment(\.dismiss) private var dismiss

    init(request: StartedLateRequest, onSave: @escaping (Date) -> Void) {
        self.request = request
        self.onSave = onSave
        _start = State(initialValue: request.current)
    }

    var body: some View {
        FittedSheet {
            onSave(start)
            dismiss()
        } content: {
            VStack(alignment: .leading, spacing: OrbitaSpace.s) {
                Text("Empecé más tarde")
                    .orbitaText(.title)
                    .foregroundStyle(.orbita(.ink))
                    .accessibilityAddTraits(.isHeader)
                Text("Elige la hora de tu último bocado. El ayuno dura lo mismo, solo se mueve.")
                    .orbitaText(.body)
                    .foregroundStyle(.orbita(.inkSecondary))
            }
            // Entre el inicio del plan y ahora: ni antes del horario ni en el futuro.
            DatePicker(selection: $start, in: request.earliest...max(request.earliest, .now), displayedComponents: [.date, .hourAndMinute]) {
                Text("Hora de inicio")
            }
            .datePickerStyle(.wheel)
            .labelsHidden()
            .frame(maxWidth: .infinity)

            Text("Tu ayuno terminará a las \(TodayReadout.time(start.addingTimeInterval(request.plannedDuration))).")
                .orbitaText(.bodyEmphasized)
                .foregroundStyle(.orbita(.ink))
        }
    }
}

/// La nota del ayuno: texto libre, hasta 280 letras.
struct NoteSheet: View {
    let onSave: (String) -> Void

    @State private var text: String
    @FocusState private var focused: Bool
    @Environment(\.dismiss) private var dismiss

    init(note: String, onSave: @escaping (String) -> Void) {
        self.onSave = onSave
        _text = State(initialValue: note)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: OrbitaSpace.m) {
            Text("Nota de este ayuno")
                .orbitaText(.title)
                .foregroundStyle(.orbita(.ink))
                .accessibilityAddTraits(.isHeader)
            TextEditor(text: $text)
                .orbitaText(.body)
                .foregroundStyle(.orbita(.ink))
                .scrollContentBackground(.hidden)
                .padding(OrbitaSpace.s)
                .frame(minHeight: OrbitaSpace.minControl * 3)
                .surfaceFlat()
                .focused($focused)
                .accessibilityLabel(Text("Nota de este ayuno"))
                .onChange(of: text) { _, new in
                    if new.count > FastingCommands.noteLimit { text = String(new.prefix(FastingCommands.noteLimit)) }
                }
            Text("\(text.count) de \(FastingCommands.noteLimit)")
                .orbitaText(.footnote)
                .monospacedDigit()
                .foregroundStyle(.orbita(.inkSecondary))
        }
        .padding(OrbitaSpace.marginWide)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(.orbita(.background))
        .safeAreaBar(edge: .bottom) {
            VStack(spacing: OrbitaSpace.s) {
                PrimaryButton(Text("Guardar")) {
                    onSave(text)
                    dismiss()
                }
                SheetCancelButton { dismiss() }
            }
            .padding(.horizontal, OrbitaSpace.marginWide)
            .padding(.vertical, OrbitaSpace.m)
        }
        .presentationDetents([.medium, .large])
        .onAppear { focused = true }
    }
}

/// Hoja con "Guardar" y "Cancelar" que mide lo que su contenido (D-084): con
/// letra normal queda cerca de media altura, sin vacío, y con letra más
/// grande crece. Si no cabe en la pantalla, se queda en el alto máximo y el
/// contenido hace scroll.
///
/// Es `.height` y no `.medium` porque a media altura exacta los botones
/// tapaban la rueda de la hora.
struct FittedSheet<Content: View>: View {
    let onSave: @MainActor () -> Void
    @ViewBuilder let content: Content

    @State private var contentHeight: CGFloat = 0
    @State private var buttonsHeight: CGFloat = 0
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: OrbitaSpace.l) { content }
                .padding(OrbitaSpace.marginWide)
                .frame(maxWidth: .infinity, alignment: .leading)
                // Solo crece: si un texto pasa de dos renglones a uno mientras
                // eliges la hora, la hoja no brinca.
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { contentHeight = max(contentHeight, $0) }
        }
        .scrollBounceBehavior(.basedOnSize)
        .fadesAboveBottomBar()
        .background(.orbita(.background))
        .safeAreaBar(edge: .bottom) {
            VStack(spacing: OrbitaSpace.s) {
                PrimaryButton(Text("Guardar"), action: onSave)
                SheetCancelButton { dismiss() }
            }
            .padding(.horizontal, OrbitaSpace.marginWide)
            .padding(.vertical, OrbitaSpace.m)
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { buttonsHeight = $0 }
        }
        .presentationDetents(contentHeight > 0 ? [.height(contentHeight + buttonsHeight)] : [.medium])
    }
}

/// "Cancelar" de las hojas: un control de vidrio sobre fondo plano.
private struct SheetCancelButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text("Cancelar")
                .orbitaText(.bodyEmphasized)
                .foregroundStyle(.orbita(.ink))
                .frame(maxWidth: .infinity, minHeight: OrbitaSpace.minControl)
        }
        .glassControl(in: RoundedRectangle(cornerRadius: OrbitaSpace.controlRadius, style: .continuous))
        .buttonStyle(.orbitaPress)
    }
}

#if DEBUG
/// Solo Debug: `ORBITA_SHEET=late` abre "Empecé más tarde" en Ayuno y
/// `ORBITA_SHEET=edit`, "Editar horas" en el detalle (con `ORBITA_HISTORY=detail`),
/// para revisar las hojas en el simulador sin tocar la pantalla.
enum SheetDemo {
    static var requested: String? { ProcessInfo.processInfo.environment["ORBITA_SHEET"] }
}
#endif
