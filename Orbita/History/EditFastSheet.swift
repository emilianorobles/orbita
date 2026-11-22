import OrbitaCore
import OrbitaDesign
import SwiftUI

/// Lo que necesita la hoja para corregir un ayuno pasado.
struct EditFastRequest: Identifiable {
    let slotKey: String
    let limits: PastFastEdit.Limits
    let start: Date
    let end: Date
    /// Se muestra en la zona donde pasó (D-059).
    let timeZone: TimeZone

    var id: String { slotKey }
}

/// "Editar horas" (#20): el inicio y el fin de un ayuno pasado, con las
/// reglas de `PastFastEdit`. La hoja dice en vivo cómo queda: cumplido,
/// terminado antes o con horas extra.
struct EditFastSheet: View {
    let request: EditFastRequest
    let onSave: (Date, Date) -> Void

    @State private var start: Date
    @State private var end: Date
    @Environment(\.dismiss) private var dismiss

    init(request: EditFastRequest, onSave: @escaping (Date, Date) -> Void) {
        self.request = request
        self.onSave = onSave
        _start = State(initialValue: request.start)
        _end = State(initialValue: request.end)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: OrbitaSpace.l) {
                VStack(alignment: .leading, spacing: OrbitaSpace.s) {
                    Text("Editar horas")
                        .orbitaText(.title)
                        .foregroundStyle(.orbita(.ink))
                        .accessibilityAddTraits(.isHeader)
                    Text("Puedes haber empezado más tarde que tu horario, nunca antes. Si terminaste después de tu meta, las horas extra cuentan.")
                        .orbitaText(.body)
                        .foregroundStyle(.orbita(.inkSecondary))
                }

                VStack(spacing: 0) {
                    DatePicker(selection: $start, in: request.limits.start, displayedComponents: [.date, .hourAndMinute]) {
                        Text("Inicio")
                            .orbitaText(.bodyEmphasized)
                            .foregroundStyle(.orbita(.ink))
                    }
                    .frame(minHeight: OrbitaSpace.minControl)
                    CardDivider()
                        .padding(.vertical, OrbitaSpace.s)
                    DatePicker(selection: $end, in: endRange, displayedComponents: [.date, .hourAndMinute]) {
                        Text("Fin")
                            .orbitaText(.bodyEmphasized)
                            .foregroundStyle(.orbita(.ink))
                    }
                    .frame(minHeight: OrbitaSpace.minControl)
                }
                .padding(OrbitaSpace.cardPadding)
                .surfaceFlat()
                // Las horas se eligen en la zona donde pasó el ayuno.
                .environment(\.timeZone, request.timeZone)

                result
            }
            .padding(OrbitaSpace.marginWide)
        }
        .scrollBounceBehavior(.basedOnSize)
        .background(.orbita(.background))
        .safeAreaBar(edge: .bottom) {
            VStack(spacing: OrbitaSpace.s) {
                PrimaryButton(Text("Guardar")) {
                    onSave(start, clampedEnd)
                    dismiss()
                }
                Button {
                    dismiss()
                } label: {
                    Text("Cancelar")
                        .orbitaText(.bodyEmphasized)
                        .foregroundStyle(.orbita(.ink))
                        .frame(maxWidth: .infinity, minHeight: OrbitaSpace.minControl)
                }
                .glassControl(in: RoundedRectangle(cornerRadius: OrbitaSpace.controlRadius, style: .continuous))
                .buttonStyle(.orbitaPress)
            }
            .padding(.horizontal, OrbitaSpace.marginWide)
            .padding(.vertical, OrbitaSpace.m)
        }
        // Al mover el inicio, el fin se queda donde estaba si todavía cabe.
        .onChange(of: start) { _, _ in end = clampedEnd }
        .presentationDetents([.large])
    }

    private var endRange: ClosedRange<Date> {
        request.limits.end(forStart: start)
    }

    private var clampedEnd: Date {
        min(max(end, endRange.lowerBound), endRange.upperBound)
    }

    /// Cómo queda con las horas elegidas.
    private var result: some View {
        let natural = request.limits.naturalEnd(forStart: start)
        let duration = clampedEnd.timeIntervalSince(start)
        let planned = request.limits.plannedDuration
        let text: Text
        if abs(clampedEnd.timeIntervalSince(natural)) < PastFastEdit.tolerance {
            text = Text("Cumplido: \(HistoryFormat.duration(planned)).")
        } else if clampedEnd < natural {
            text = Text("Terminado antes: \(HistoryFormat.duration(duration)), el \(HistoryFormat.percent(duration / planned)) de tu meta.")
        } else {
            text = Text("Cumplido con \(HistoryFormat.duration(duration - planned)) extra.")
        }
        return VStack(alignment: .leading, spacing: OrbitaSpace.xs) {
            text
                .orbitaText(.bodyEmphasized)
                .foregroundStyle(.orbita(.ink))
            Text("Tu meta termina a las \(HistoryFormat.time(natural, in: request.timeZone)).")
                .orbitaText(.footnote)
                .foregroundStyle(.orbita(.inkSecondary))
        }
        .accessibilityElement(children: .combine)
    }
}
