#if DEBUG
import SwiftUI
import WidgetKit
import OrbitaDesign
import OrbitaSurface

/// Spike S2 (#6): la app del watch escribe un contador en el App Group y le
/// pide a WidgetKit que recargue la complicación del spike, que lo lee y lo
/// muestra en la carátula. Si el número de la carátula sigue al de aquí, la
/// cuenta gratuita sí firma el App Group en los dos targets del watch.
/// Herramienta de desarrollo: textos con `verbatim`, sin traducir.
struct WatchAppGroupSpikeView: View {
    @State private var reading: AppGroupProbeReading = .noFile
    @State private var lastReload: Date?
    @State private var writeError: String?

    private let container = AppGroup.containerURL()

    var body: some View {
        List {
            Section {
                Button(action: write) {
                    Text(verbatim: "Escribir")
                        .orbitaText(.bodyEmphasized)
                }
                .disabled(container == nil)
            } footer: {
                if let lastReload {
                    Text(verbatim: "Recarga pedida a las \(lastReload.formatted(date: .omitted, time: .standard))")
                }
            }

            Section {
                row("Contenedor", container == nil ? "nil" : "OK")
                row("Archivo", Self.describe(reading))
                if let writeError {
                    row("Error al escribir", writeError)
                }
            }
        }
        .navigationTitle(Text(verbatim: "Spike S2"))
        .onAppear(perform: refresh)
    }

    private func row(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: OrbitaSpace.xxs) {
            Text(verbatim: title)
                .orbitaText(.footnote)
                .foregroundStyle(.orbita(.inkSecondary))
            Text(verbatim: value)
                .orbitaText(.body)
        }
    }

    private func refresh() {
        reading = AppGroupProbeStore.read(in: container)
    }

    private func write() {
        guard let container else { return }
        var count = 0
        if case .found(let probe) = reading { count = probe.count }
        do {
            try AppGroupProbeStore.write(AppGroupProbe(count: count + 1, writtenAt: .now), in: container)
            writeError = nil
        } catch {
            writeError = String(describing: error)
        }
        refresh()
        // Con la app en primer plano, esta recarga no gasta el presupuesto
        // diario de la complicación [Docs Apple: Keeping a widget up to date].
        WidgetCenter.shared.reloadTimelines(ofKind: AppGroupProbeStore.widgetKind)
        lastReload = .now
    }

    static func describe(_ reading: AppGroupProbeReading) -> String {
        switch reading {
        case .noContainer: "sin contenedor"
        case .noFile: "no existe todavía"
        case .unreadable(let error): "no se pudo leer: \(error)"
        case .found(let probe):
            "\(probe.count) · \(probe.writtenAt.formatted(date: .omitted, time: .standard))"
        }
    }
}

#Preview {
    NavigationStack { WatchAppGroupSpikeView() }
}
#endif
