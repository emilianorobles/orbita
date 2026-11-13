#if DEBUG
import HealthKit
import OrbitaDesign
import OrbitaSurface
import SwiftUI

/// Pantalla del spike S5 (#9): pide el permiso de Salud, activa la entrega en
/// segundo plano y muestra la bitácora que deja cada aviso.
/// Herramienta de desarrollo: textos con `verbatim`, sin traducir.
struct HealthSpikeView: View {
    @Environment(\.scenePhase) private var scenePhase
    @State private var entries: [SpikeLogEntry] = []
    @State private var requestStatus = "?"

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    LabeledContent { Text(verbatim: HKHealthStore.isHealthDataAvailable() ? "sí" : "no") } label: {
                        Text(verbatim: "Salud disponible")
                    }
                    LabeledContent { Text(verbatim: requestStatus) } label: { Text(verbatim: "Permiso de agua") }
                } header: {
                    Text(verbatim: "Estado")
                } footer: {
                    Text(verbatim: "iOS no le dice a la app si le diste permiso de leer; solo si ya se lo pidió.")
                }

                Section {
                    Button {
                        Task {
                            await HealthSpike.requestAuthorization()
                            await reload()
                        }
                    } label: {
                        Text(verbatim: "Pedir permiso")
                    }
                    Button {
                        Task {
                            await HealthSpike.enableBackgroundDelivery(reason: "botón")
                            await reload()
                        }
                    } label: {
                        Text(verbatim: "Activar entrega en segundo plano")
                    }
                } header: {
                    Text(verbatim: "Acciones")
                }

                Section {
                    if entries.isEmpty {
                        Text(verbatim: "Vacía").foregroundStyle(.orbita(.inkSecondary))
                    }
                    ForEach(Array(entries.reversed().enumerated()), id: \.offset) { _, entry in
                        VStack(alignment: .leading, spacing: OrbitaSpace.xxs) {
                            Text(verbatim: "\(Self.label(entry.kind)) · \(RefreshSpikeView.dayTime(entry.date))")
                                .orbitaText(.bodyEmphasized)
                            Text(verbatim: entry.detail)
                                .orbitaText(.footnote)
                                .foregroundStyle(.orbita(.inkSecondary))
                        }
                    }
                    ShareLink(item: entries.map { "\(RefreshSpikeView.dayTime($0.date)) \($0.kind.rawValue) \($0.detail)" }.joined(separator: "\n")) {
                        Text(verbatim: "Compartir bitácora")
                    }
                    Button(role: .destructive) {
                        if let container = AppGroup.containerURL() { try? SpikeLog.health.clear(in: container) }
                        Task { await reload() }
                    } label: {
                        Text(verbatim: "Borrar bitácora")
                    }
                } header: {
                    Text(verbatim: "Bitácora (la más nueva arriba)")
                }
            }
            .navigationTitle(Text(verbatim: "Spike S5"))
            .refreshable { await reload() }
        }
        .task { await reload() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { Task { await reload() } }
        }
    }

    private func reload() async {
        entries = SpikeLog.health.read(in: AppGroup.containerURL())
        requestStatus = await HealthSpike.requestStatus()
    }

    private static func label(_ kind: SpikeLogEntry.Kind) -> String {
        switch kind {
        case .scheduled: "Pedido"
        case .ran: "Salud avisó"
        case .failed: "Falló"
        case .note: "Nota"
        }
    }
}
#endif
