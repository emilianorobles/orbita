#if DEBUG
import OrbitaDesign
import OrbitaSurface
import SwiftUI

/// Pantalla del spike S7 (#11): corre las pruebas del límite de notificaciones
/// pendientes y muestra la bitácora.
/// Herramienta de desarrollo: textos con `verbatim`, sin traducir.
struct NotificationSpikeView: View {
    /// En el simulador, `ORBITA_SPIKE_S7_AUTORUN` pide permiso provisional y
    /// corre A, B, C, D y la revisión al abrir, sin tocar nada.
    static let autorunKey = "ORBITA_SPIKE_S7_AUTORUN"

    @Environment(\.scenePhase) private var scenePhase
    @State private var entries: [SpikeLogEntry] = []
    @State private var status = "?"
    @State private var running = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    LabeledContent { Text(verbatim: status) } label: { Text(verbatim: "Permiso") }
                } header: {
                    Text(verbatim: "Estado")
                } footer: {
                    Text(verbatim: "Cada prueba borra antes lo que dejó la anterior.")
                }

                Section {
                    action("Pedir permiso") { await NotificationSpike.requestAuthorization() }
                    action("Prueba A · 100 sueltos") { await NotificationSpike.runA() }
                    action("Prueba B · 70 sueltos y 1 diario") { await NotificationSpike.runB() }
                    action("Prueba C · 100 sueltos al revés") { await NotificationSpike.runC() }
                    action("Prueba D · borrar y reprogramar") { await NotificationSpike.runD() }
                    action("Revisar pendientes y entregadas") { await NotificationSpike.check() }
                    action("Borrar las del spike") { await NotificationSpike.clearAll() }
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
                        if let container = AppGroup.containerURL() { try? SpikeLog.notifications.clear(in: container) }
                        Task { await reload() }
                    } label: {
                        Text(verbatim: "Borrar bitácora")
                    }
                } header: {
                    Text(verbatim: "Bitácora (la más nueva arriba)")
                }
            }
            .navigationTitle(Text(verbatim: "Spike S7"))
            .refreshable { await reload() }
        }
        .task {
            if ProcessInfo.processInfo.environment[Self.autorunKey] != nil {
                await NotificationSpike.requestProvisional()
                await NotificationSpike.runA()
                await NotificationSpike.runB()
                await NotificationSpike.runC()
                await NotificationSpike.runD()
                await NotificationSpike.check()
            }
            await reload()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { Task { await reload() } }
        }
    }

    /// Un botón que se apaga mientras corre su prueba y al final recarga.
    private func action(_ title: String, _ work: @escaping () async -> Void) -> some View {
        Button {
            running = true
            Task {
                await work()
                await reload()
                running = false
            }
        } label: {
            Text(verbatim: title)
        }
        .disabled(running)
    }

    private func reload() async {
        entries = SpikeLog.notifications.read(in: AppGroup.containerURL())
        status = await NotificationSpike.authorizationStatus()
    }

    private static func label(_ kind: SpikeLogEntry.Kind) -> String {
        switch kind {
        case .scheduled: "Pedido"
        case .ran: "Resultado"
        case .failed: "Con errores"
        case .note: "Nota"
        }
    }
}
#endif
